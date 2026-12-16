"""Run with numpy + soundfile. Listening status is intentionally independent from file QA."""
import csv, json, hashlib, math, re, html
from pathlib import Path
from collections import Counter
import soundfile as sf
import numpy as np
root=Path(__file__).resolve().parents[1]/'outputs'
game=root/'Baikal3D'
docs=root/'voiceover'
bank=json.loads((game/'spoons.json').read_text('utf8'))
curves=json.loads((game/'voice_motion.json').read_text('utf8'))
station=json.loads((game/'station.json').read_text('utf8'))
assert not set(station).intersection(bank)
bank.update(station)
curves.update(json.loads((game/'station_motion.json').read_text('utf8')))
cues={r[1]:r for r in csv.reader((root/'Death-Train-01.csv').read_text('utf-8-sig').splitlines(),delimiter=';') if len(r)>4}
heard=set('S13_13 S13_14 S12_05 S02_01 S02_02 S02_03 S03_05 S03_06 S04_11 S12_01 S12_02 S12_03 S12_04 S12_09 S12_10 S12_11 S12_12'.split())
personalized = {f'Rescue{kind}{i}' for kind in ('Hint', 'Lag') for i in range(6)}
names = json.loads(re.search(r'^const NAMES=(.*)', (game/'StationRescue.gd').read_text('utf8'), re.M)[1])
assert len(names) == 6 and personalized <= station.keys()
assert len({station[f'RescueHint{i}']['voice'] for i in range(6)}) == 6
for i, actor in enumerate(names):
 hint, lag = (station[f'Rescue{kind}{i}'] for kind in ('Hint', 'Lag'))
 assert hint['who'] == lag['who'] == actor and hint['voice'] == lag['voice'], actor
# New synthesized takes have not been listened to.
heard.update(station.keys() - personalized)
rows=[]
seen={}
cuts=json.loads(re.search('const CUTS=(.*)',(game/'Bulletin.gd').read_text('utf8'))[1])+[168.]
def inspect(id,clip,actor,text,spoken,voice,where,start=0,end=None):
 path=game/'audio'/(clip+'.ogg')
 sr=sf.info(path).samplerate
 x,_=sf.read(path,start=int(start*sr),stop=int(end*sr) if end else None)
 dur=len(x)/sr
 peak=float(abs(x).max())
 rms=float(np.mean(x*x)**.5)
 assert dur>.15 and peak>.01 and np.isfinite(x).all(),id
 tag=hashlib.sha256(x.tobytes()).hexdigest()
 warn=[]
 if peak>=1:warn.append('Пик')
 if rms<.012:warn.append('Тихо')
 if tag in seen:warn.append('Совпадение '+seen[tag])
 seen[tag]=id
 if id in bank:
  assert abs(dur-bank[id]['duration'])<.04 and abs(len(curves[id])/30-dur)<.04,id
  assert max(curves[id])>50,id
 if re.search('Карым|Кайдал|Уруль|Чит[ыеуа]',text):warn.append('Топоним')
 url='../Baikal3D/audio/'+path.name+(f'#t={start},{end}' if end else '')
 rows.append([id,actor,where,text,spoken,voice,url,round(dur,3),round(20*math.log10(peak),2),round(20*math.log10(rms),2),' / '.join(warn) or 'Файл проверен','Выборочно прослушано' if id in heard else 'Не прослушано'])
for id,d in sorted(bank.items()):
 condition=cues[id][3] if id in cues else 'Дополнительная запись'
 if id.startswith('P'):condition='Перекличка, живое место • '+condition
 if id in station:condition='Эвакуация на Карымской'
 elif id.startswith('S'):condition=id[:3]+' • '+condition
 inspect(id,id,d['who'],d['text'],d['spoken'],d['voice'],condition)
for i in range(35):
 id='n'+str(i)
 r=cues[id]
 inspect(id,'bulletin',r[0],r[4],re.sub(r'\[.*?\]','',r[4]),'xenia' if i==34 else 'Оригинал хроники','Чёрная жила',cuts[i+1],cuts[i+2])
for id in ['alert','last','plate0','drawing0']:
 r=cues['L'+id]
 inspect('L'+id,id,r[0],r[4],re.sub(r'\[.*?\]','',r[4]),'Исходный банк','Чита / кабина')
with (docs/'chapter-bank.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f,delimiter=';')
 w.writerow(['ID','Роль','Контекст','Субтитр','Текст записи','Голос','Файл','Секунды','Пик dBFS','RMS dBFS','Проверка','Прослушивание'])
 w.writerows(rows)
counts=Counter(r[1] for r in rows)
checked=Counter(r[1] for r in rows if r[0] in heard)
(docs/'chapter-cast.md').write_text('# Банк по ролям\n\nВключены резервные варианты, фрагменты хроники и отдельные исходники монтажа. Прослушивание отдельных клипов не означает приёмку в сцене.\n\n|Роль|Записей|Прослушано отдельно|\n|---|---:|---:|\n'+''.join(f'|{k}|{counts[k]}|{checked[k]}|\n' for k in sorted(counts)),encoding='utf8')
page="""<!doctype html><meta charset=utf-8><title>Две ложки · Прослушивание</title>
<style>body{background:#101b20;color:#efdfc3;font:17px system-ui;margin:auto;max-width:950px}header{position:sticky;top:0;background:#101b20;padding:14px}input,audio{width:98%;padding:8px}button{background:#1b3037;color:#efdfc3;border:none;border-bottom:1px solid #53666a;text-align:left;width:100%;padding:15px;font:inherit;cursor:pointer}button:hover,button:focus{background:#39525b}b{color:#eab562}small{color:#8ed6bc}</style>
<header><h2>Две ложки　/　Проверка озвучки</h2><input placeholder="Код, роль, фраза, топоним" oninput="for(let b of document.querySelectorAll('button'))b.hidden=!b.innerText.toLowerCase().includes(this.value.toLowerCase())"><audio controls id="player"></audio></header>"""
for id,actor,where,text,spoken,voice,url,dur,peak,rms,warn,status in rows:
 page+=f'<button onclick="player.src=this.dataset.url;player.play()" data-url="{url}"><b>{id}　/　{actor}</b>　{dur} с　<small>{status} · {warn}</small><br>{html.escape(text)}</button>'
(docs/'chapter-listen.html').write_text(page,encoding='utf8')
print('VOICE PASS',len(bank),len(rows),len(heard),[r[0] for r in rows if re.search('Пик|Совпадение|Тихо',r[-2])])
