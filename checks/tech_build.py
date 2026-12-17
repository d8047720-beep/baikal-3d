"""Build from a clean Git checkout without including local saves, caches or overrides."""
from pathlib import Path
import hashlib
import shutil
import subprocess
import zipfile

root = Path(__file__).resolve().parents[1]
def git(*args):
    return subprocess.check_output(['git', *args], cwd=root)

game = 'outputs/Baikal3D'
runtime = 'outputs/WindowsRuntime.zip'
if git('status', '--porcelain', '--', game, runtime):
    raise SystemExit('Commit game and runtime changes before packaging')
files = git('ls-files', '-z', game).decode('utf8').rstrip('\0').split('\0')
rev = git('rev-parse', '--short=12', 'HEAD').decode().strip()
dest = root / 'outputs' / ('DeathTrain-Windows-' + rev + '.zip')
with zipfile.ZipFile(root / runtime) as z:
    assert z.namelist() == ['Baikal3D/Godot.exe']
    assert hashlib.sha256(z.read(z.namelist()[0])).hexdigest() == 'a829242096d640007de9fa93ea923d0f666d13d6a3b472a0231c820be6dc7627'
with dest.open('xb') as out, (root / runtime).open('rb') as src:
    shutil.copyfileobj(src, out)
with zipfile.ZipFile(dest, 'a', zipfile.ZIP_DEFLATED) as z:
    for name in files:
        z.write(root / name, name[len('outputs/'):])
with zipfile.ZipFile(dest) as z:
    assert z.testzip() is None and len(z.namelist()) == len(files) + 1
print(dest, len(files), dest.stat().st_size)
