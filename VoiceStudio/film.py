from pathlib import Path
import subprocess,shutil,zipfile
root=Path(__file__).resolve().parent.parent
work=root/'work'
ff=shutil.which("ffmpeg") or str(next(work.glob("video-tools/imageio_ffmpeg/binaries/*.exe")))
tmp=work/'voiceFrames'
tmp.mkdir(exist_ok=True)
clips=[("tea","Car15-characters",12,4),("platform","Chita18",6,4),("radio","Chapter20",11,3),("cards","Crew11",1,4),("captain","Crew11",12,4),("engine","Crew11",25,4),("walk","Shift22",6,5),("station","Shift22",17,5),("dark","Car15-characters",19,4),("train","Ride17",1,4),("air","BlackVein",0,168)]
with zipfile.ZipFile(work/'film.zip','w') as z:
 for name,video,start,duration in clips:
    fps=5 if name=="air" else 10
    subprocess.run([ff,'-v','error','-y','-ss',str(start),'-i',str(root/'outputs'/(video+'.mp4')),'-t',str(duration),'-vf',f'fps={fps},scale=640:360','-q:v','5','-threads','3',str(tmp/'%04d.jpg')],check=True)
    for i in range(duration*fps):z.write(tmp/f'{i+1:04d}.jpg',name+str(i))
