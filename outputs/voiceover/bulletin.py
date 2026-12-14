"""Bake from the repository root with render.py dependencies.
python outputs/voiceover/bulletin.py MODEL --ffmpeg ffmpeg
"""
import sys,tempfile,argparse
from pathlib import Path
import re,json,math
import numpy as np,subprocess
args=argparse.ArgumentParser()
args.add_argument("model")
args.add_argument("--ffmpeg",default="ffmpeg")
options=args.parse_args()
ff=options.ffmpeg
home=Path(__file__).resolve().parent
scratch=tempfile.TemporaryDirectory()
out=Path(scratch.name)
subprocess.run([sys.executable,str(home/"render.py"),options.model,"--ffmpeg",ff,"--lines",str(home/"broadcast.txt"),"--out",str(out)],check=True)
hz=24000
r=np.random.default_rng(413)

s=np.sin;pi=np.pi
def env(x,a,b):return np.clip((x-a)/(b-a),0,1)
def mix(at,x):
 i=int(at*hz);n=min(len(x),len(t)-i)
 y[i:i+n]+=x[:n]
def clip(path,fx):
 return np.frombuffer(subprocess.check_output([ff,'-loglevel','error','-i',path,'-af',fx,'-ac','1','-ar',str(hz),'-f','f32le','-']),'<f4')
p=Path("outputs/Baikal3D")
rows=[l.split('|') for l in home.joinpath('shots.txt').read_text(encoding='utf-8-sig').splitlines()]
cuts=[0];shots=[7];titles=[''];subs=[];start=2.5
clips=[]
for i,(shot,role,title,line) in enumerate(rows):
 a=clip(str(out/'audio'/('n%d.ogg'%i)),'highpass=f=140,lowpass=f=%d'%(3550 if i in (2,7,8,10,11,18,19,21,22,23,33,34) else 7600))
 cuts.append(start);shots.append(int(shot));titles.append(title)
 parts=re.split(r' /\d+/ ',line.replace('+',''))
 pos=start+.18
 for part in parts:
  subs.append([round(pos,2),part])
  pos+=len(a)/hz*len(part)/sum(map(len,parts))
 clips.append(a)
 start=round(start+len(a)/hz+(.84 if i in (8,11,14,23,27,30,32,33) else .38),2)
 subs.append([start-.16,''])
end=math.ceil(start+1.6)
print(end,cuts)
t=np.arange(hz*end)/hz
def gate(i,j):
 return env(t,cuts[i],cuts[i]+1)*env(t,cuts[j],cuts[j]-1)
y=.001*r.normal(size=len(t))
y+=.028*(s(t*2*pi*43.65)+.39*s(t*2*pi*87.7))*gate(0,25)
y+=.018*s(t*2*pi*58.27)*gate(7,15)
for i,a in enumerate(clips,1):
 at=cuts[i];tt=t[:hz*2]
 mix(at+.18,a*.91)
 if i in (3,8,11,12,19,20,22,23,24,32,33,34,35):mix(at+.29,a*.12)
 if i in (1,3,4,6,8,10,11,13,16,19,21,22,24,25,32,34,35):
  mix(at-.12,.105*s(2*pi*(39*tt+5*(1-np.exp(-21*tt))))*np.exp(-3.2*tt))
  mix(at-.10,r.normal(0,.067,len(tt))*np.exp(-20*tt))
 if 25<=i<=31 or i==35:
  f=[220,329.63,293.66,164.81][i%4]
  u=t[:hz*5];mix(at,.026*(s(2*pi*f*u)+.37*s(2*pi*f*2.003*u))*np.exp(-.91*u)*env(u,0,.03))
for at in np.arange(cuts[16],cuts[25],.76):
 for delay in [0,.126]:
  u=t[:hz];mix(at+delay,.039*s(2*pi*(51*u+1.6*s(u*16)))*np.exp(-13*u))
for i,n,v in [(1,'gatewind',.21),(3,'phone_line',.14),(6,'hiss',.17),(8,'relay',.28),(9,'growl',.28),(11,'gatewind',.23),(12,'slam',.32),(13,'platform',.14),(16,'depart',.19),(17,'slam',.21),(18,'vent',.22),(19,'relay',.23),(21,'step',.31),(22,'growl',.22),(23,'slam',.37),(24,'relay',.25),(26,'teapot',.12),(29,'depart',.16),(32,'platform',.27),(33,'growl',.34),(34,'slam',.4),(35,'relay',.21)]:
 a=clip(str(p/'audio'/(n+'.ogg')),'anull')[:hz*5]
 mix(cuts[i],v*a*env(t[:len(a)],len(a)/hz,len(a)/hz-.4))
u=t[:int(hz*(cuts[34]-cuts[32]))]
mix(cuts[32],.027*s(2*pi*510*u+110*s(4*u))*env(u,0,.5)*env(u,u[-1],u[-1]-1))
subprocess.run([ff,'-y','-loglevel','error','-f','f32le','-ar',str(hz),'-ac','1','-i','-','-c:a','libvorbis','-q:a','1','outputs/Baikal3D/audio/bulletin.ogg'],input=np.tanh(y*1.17).astype('<f4').tobytes(),check=True)

file=p/"Bulletin.gd"
d=file.read_text(encoding="utf8")
js=lambda v:json.dumps(v,ensure_ascii=False)
d=d[:d.index('const CUTS')]+f'const END={end}.\nconst CUTS={js(cuts)}\nconst SHOT={js(shots)}\nconst TITLES={js(titles)}\nconst SUB={js(subs)}\n'+d[d.index('var host'):]
file.write_text(d,encoding="utf8",newline="\n")
scratch.cleanup()
