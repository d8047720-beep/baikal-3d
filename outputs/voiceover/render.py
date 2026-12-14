"""Offline dialogue bake. Supply a local vosk-model-tts-ru-0.9-multi directory.
Python 3.13, vosk-tts 0.3.61, numpy, FFmpeg with libvorbis. Never needed by the player.
"""
from pathlib import Path
from types import SimpleNamespace
import argparse
import hashlib
import json
import re
import subprocess
import numpy as np
import onnxruntime as rt
from tokenizers.implementations import BertWordPieceTokenizer
from vosk_tts import Synth

HOME = Path(__file__).resolve().parent
HZ = 22050
FPS = 30
# Network speaker, slight timbre change and presence EQ in dB.
CAST = {
    "sanka": (4, 1.068, 1.9), "dima": (3, 1.023, .2),
    "kristina": (1, 1., 1.), "anna": (2, .983, -.2),
    "orlov": (3, .944, 2.), "driver": (4, .976, -.7),
    "kolya": (3, 1.064, 2.2), "semen": (4, 1.011, -.3),
    "attendant": (3, .985, .6), "woman": (2, 1.061, 1.4),
    "booth": (0, 1.015, 1.), "viktor": (3, .977, 1.8),
    "mark": (4, .961, .5), "pavel": (3, 1.045, -.6),
}
RADIO = {"station21", "air0", "air1", "air2", "go", "platform30", "arrive0", "arrive1", "berth", "gate", "alert"}
EXTERIOR = {"hurry", "last", "run"}
LIMIT = {"run": 2.98, "alert": 4.42, "last": 2.27, "go": 2.9, "roof": 3.72, "gate": 3.72}
HASH = {
    "model.onnx": "0fa5a36b22a8bf7fe7179a3882c6371d2c01e5317019e717516f892d329c24b9",
    "bert/model.onnx": "2e2f1740eaae5e29c2b4844625cbb01ff644b2b5fb0560bd34374c35d8a092c1",
}

def load_model(folder, lines):
    for name, sha in HASH.items():
        with (folder / name).open("rb") as f:
            if hashlib.file_digest(f, "sha256").hexdigest() != sha:
                raise ValueError(f"Check file {name}")
    opts = rt.SessionOptions()
    opts.intra_op_num_threads = 3
    opts.inter_op_num_threads = 1
    def open_session(path):
        return rt.InferenceSession(str(folder / path), sess_options=opts, providers=["CPUExecutionProvider"])
    # The scene only uses a few hundred words in the full dictionary.
    words = set(re.findall(r"[а-яё-]+", lines.lower()))
    dic, best = {}, {}
    with (folder / "dictionary").open(encoding="utf-8") as f:
        for entry in f:
            word, score, phones = entry.split(maxsplit=2)
            if word in words and float(score) > best.get(word, 0):
                best[word], dic[word] = float(score), phones
    model = SimpleNamespace(onnx=open_session("model.onnx"), bert_onnx=open_session("bert/model.onnx"),
        tokenizer=BertWordPieceTokenizer(vocab=str(folder / "bert/vocab.txt"), unk_token="[UNK]", lowercase=False),
        dic=dic, config=json.loads((folder / "config.json").read_text(encoding="utf-8")))
    return Synth(model)

def envelope(x, rate):
    # RMS at 30 Hz, with two frames of smoothing for jaw motion.
    frames = []
    for i in range(0, len(x), rate // FPS):
        frames.append(np.sqrt(np.mean(np.square(x[i:i + rate // FPS]))))
    norm = max(.01, np.percentile(frames, 93))
    a = np.clip((np.array(frames) / norm - .055) * 1.14, 0., 1.) ** .72
    return np.round(np.convolve(a, [.18, .63, .19], "same") * 100).astype(int).tolist()

def gen(synth, cue, role, pace, words):
    speaker, pitch, presence = CAST[role]
    speech = [np.zeros(520)]
    for j, part in enumerate(re.split(r"/([0-9]+)/", words)):
        if j % 2:
            speech.append(np.zeros(round(int(part) * HZ / 1000)))
            continue
        urgent = cue in "run hurry last alert gate roof arrive0 go ask1 n31 n32 n33 n21".split()
        soft = role in ("kristina","dima") or cue in ("safe","tea4","ask2","n8","n7")
        k = j // 2
        rate = pace * ([1.04,1.10,.99][k%3] if urgent else [1.,.945,.97][k%3] if soft else [1.,.975,1.04][k%3])
        x = synth.synth_audio(part.strip(), speaker_id=speaker, noise_level=.79 if urgent else .61 if soft else .71, speech_rate=rate,
                              duration_noise_level=.78 if urgent else .57).astype(float) / 32768.
        voiced = np.where(np.abs(x) > .009)[0]
        if len(voiced) < 70:
            raise ValueError((cue, part))
        x = x[max(0, voiced[0]-450):voiced[-1]+940]
        x[:128] *= np.linspace(0., 1., 128)
        x[-360:] *= np.linspace(1., 0., 360)
        # Phrase stress and pitch fall, separate takes for panic and private speech.
        u = np.linspace(0.,1.,len(x))
        rise = part.strip().endswith("?")
        contour = (0.055 if urgent else -0.022 if soft else 0.) + (.067 if rise else -.045)*u**3 + .024*np.sin(u*np.pi)
        pos = np.cumsum(1/(1+contour))
        x = np.interp(np.arange(int(pos[-1])),pos,x)
        x[-320:] *= np.linspace(1.,0.,320)
        speech.append(x * ([1.,1.16,.94][k%3] if urgent else [1.,.89,.8][k%3] if soft else 1.))
    speech.append(np.zeros(1400))
    x = np.concatenate(speech)
    # Early reflections. The PA and the radio use distinct bandwidths.
    y = x.copy()
    if cue in RADIO:
        reflections = [(.046, .088), (.101, .061)]
    elif cue in EXTERIOR:
        reflections = [(.058, .151), (.137, .074), (.233, .037)]
    else:
        reflections = [(.011, .088), (.029, .061), (.041, .037), (.064, .022)]
    for delay, gain in reflections:
        n = round(HZ * delay)
        y[n:] += x[:-n] * gain
    y /= max(.012, np.sqrt(np.mean(y*y))) / .148
    if cue in RADIO:
        rng = np.random.default_rng(sum(cue.encode("ascii")))
        y = np.tanh(y*1.22) + rng.normal(0., .0035, len(y))
    filters = [f"asetrate={round(HZ*pitch)}", "aresample=24000",
               "highpass=f=82", f"equalizer=f=2400:t=q:w=1:g={presence}"]
    if cue in RADIO:
        filters += ["highpass=f=220", "lowpass=f=4960" if cue=="air1" else "lowpass=f=4120"]
    if cue in LIMIT and len(y)/HZ > LIMIT[cue]*pitch:
        filters.append(f"atempo={len(y)/HZ/LIMIT[cue]/pitch:.4f}")
    filters += ["acompressor=threshold=0.135:ratio=2.6:attack=7:release=90:makeup=1.5",
                "alimiter=limit=0.90:attack=4:release=65:level=false:latency=true"]
    return y, ",".join(filters)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--out", type=Path, default=HOME.parent / "Baikal3D")
    parser.add_argument("--lines",type=Path,default=HOME / "lines.txt")
    parser.add_argument("--only", nargs="+")
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True, parents=True)
    (args.out / "audio").mkdir(exist_ok=True)
    text = args.lines.read_text(encoding="utf-8-sig")
    rt.set_seed(1701)
    synth = load_model(args.model, text)
    data = args.out / "voice_motion.json"
    motion = json.loads(data.read_text()) if data.exists() and args.only else {}
    for line in text.splitlines():
        if not line or line.startswith("#"):
            continue
        cue, role, tempo, words = line.split("|")
        if args.only and cue not in args.only:
            continue
        y, filters = gen(synth, cue, role, float(tempo), words)
        cmd = [args.ffmpeg, "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(HZ), "-ac", "1",
               "-i", "-", "-map_metadata", "-1", "-af", filters, "-ar", "24000", "-c:a", "libvorbis",
               "-q:a", "4", str(args.out / "audio" / (cue+".ogg")),
               "-af", filters, "-f", "f32le", "-ar", "24000", "pipe:1"]
        pcm = subprocess.run(cmd, input=y.astype("<f4").tobytes(), capture_output=True, check=True).stdout
        samples = np.frombuffer(pcm, "<f4")
        motion[cue] = envelope(samples, 24000)
        print(cue, round(len(samples)/24000, 2), round(10.*np.log10(np.mean(samples**2)), 1), flush=True)
    data.write_text(json.dumps(motion, sort_keys=True, indent=None, separators=(",",":"))+"\n", encoding="utf-8", newline="\n")

if __name__ == "__main__":
    main()
