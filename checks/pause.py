"""Run the in-game pause smoke test in a disposable, isolated game copy."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import re
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "checks" / "pause.gd"
PROJECT = ROOT / "outputs" / "Baikal3D"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot 4.5.1 executable or command")
    options = parser.parse_args()
    command = shutil.which(options.godot)
    if command is None:
        parser.error("Godot executable not found")
    if not (PROJECT / "project.godot").is_file() or not SCRIPT.is_file():
        parser.error("The game source and pause test must be present in the checkout")

    with tempfile.TemporaryDirectory(prefix="death-train-pause-check-") as work:
        root = Path(work).resolve()
        target, profile, cache = root / "game", root / "profile", root / "cache"
        profile.mkdir()
        cache.mkdir()
        shutil.copytree(
            PROJECT, target,
            ignore=shutil.ignore_patterns(
                ".git", ".godot", "__pycache__", "rail*.bin", "rail*.bin.*",
                "Godot.exe", "*.tmp", "*.log"
            ),
        )
        (target / ".pause-check-copy").write_text("disposable\n", encoding="ascii")
        env = os.environ.copy()
        env.update({
            "APPDATA": str(profile),
            "LOCALAPPDATA": str(cache),
            "XDG_DATA_HOME": str(profile),
            "XDG_CACHE_HOME": str(cache),
            "DT_PAUSE_CHECK_COPY": str(target),
            "DT_PAUSE_CHECK_PROFILE": str(profile),
        })
        for phase, minimum in (("initial", 32), ("rail", 13), ("platform", 16), ("fallback", 17)):
            print("PAUSE CHECK phase", phase, flush=True)
            env["DT_PAUSE_PHASE"] = phase
            if phase == "fallback":
                # A failed newer write must not give an old backup priority over Chita.
                train = target / "rail-test.bin"
                train.replace(target / "rail-test.bin.bak")
                train.write_bytes(b"truncated")
            log = root / f'{phase}.log'
            try:
                result = subprocess.run(
                    [command, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60",
                     "--path", str(target), "--log-file", str(log), "--script", str(SCRIPT), "--", "--menu", "--resume-test"],
                    cwd=target, env=env, timeout=100,
                    creationflags=subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0,
                )
            except subprocess.TimeoutExpired:
                print("PAUSE CHECK timeout", flush=True)
                return 124
            notes = log.read_text(encoding='utf-8', errors='replace') if log.is_file() else ''
            for line in notes.splitlines():
                if line.startswith("Audio files:"):
                    print(line, flush=True)
            markers = re.findall(r'PAUSE CHECK (\d+)/(\d+)', notes)
            if result.returncode or not markers or markers[-1][0] != markers[-1][1] or int(markers[-1][1]) < minimum or "SCRIPT ERROR:" in notes:
                print(notes[-3000:], flush=True)
                print('PAUSE CHECK missing a complete success marker', flush=True)
                return result.returncode or 2
            print('PAUSE CHECK '+ '/'.join(markers[-1]), flush=True)
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
