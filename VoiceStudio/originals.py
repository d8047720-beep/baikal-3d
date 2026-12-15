from pathlib import Path
import subprocess,shutil,zipfile,io,wave,re,json
base=Path(__file__).resolve().parent.parent
work=base/'work'
game=base/'outputs/Baikal3D'
ff=shutil.which("ffmpeg") or str(next(work.glob("video-tools/imageio_ffmpeg/binaries/*.exe")))
cuts=json.loads(re.search('const CUTS=(.*)',(game/'Bulletin.gd').read_text(encoding='utf8')).group(1))[1:]+[168]
with zipfile.ZipFile(work/'originals.zip','w',zipfile.ZIP_DEFLATED) as z:
 for code in [l.split('\t')[1] for l in (work/'cues.tsv').read_text(encoding='utf8').splitlines()]:
    if code.startswith('n'):
        i=int(code[1:])
        args=['-ss',str(cuts[i]),'-i',str(game/'audio/bulletin.ogg'),'-t',str(cuts[i+1]-cuts[i])]
    elif code.startswith('L'):args=['-i',str(game/'audio'/(code[1:]+'.ogg'))]
    else:continue
    pcm=subprocess.check_output([ff,'-v','error',*args,'-ar','24000','-ac','1','-f','s16le','-'])
    assert len(pcm)>1000
    data=io.BytesIO()
    with wave.open(data,'wb') as w:
        w.setparams((1,2,24000,0,'NONE','NONE'))
        w.writeframes(pcm)
    z.writestr(code,data.getvalue())
 print(len(z.namelist()))
