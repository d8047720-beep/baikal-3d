from pathlib import Path
import csv,zipfile,xml.etree.ElementTree as ET,subprocess,os,re
root=Path(__file__).resolve().parent.parent
out=root/'outputs'
pages=[[]]
for p in ET.fromstring(zipfile.ZipFile(out/'Death-Train-01.docx').read('word/document.xml')).findall('.//{*}body/{*}p'):
    if any('page' in br.attrib.values() for br in p.findall('.//{*}br')):
        pages.append([])
    txt=''.join(t.text or '' for t in p.findall('.//{*}t')).strip()
    if txt:pages[-1].append(txt)
assert len(pages)==77
rows=list(csv.reader((out/'Death-Train-01.csv').open(encoding='utf-8-sig'),delimiter=';'))[1:]
assert len(rows)==len(set(r[1] for r in rows))==545
tsv=root/'work/cues.tsv'
tsv.parent.mkdir(exist_ok=True)
with tsv.open('w',encoding='utf8') as f:
    for i,(name,code,num,direction,line,*_) in enumerate(rows):
        assert re.fullmatch('[a-zA-Z0-9_]+',code)
        pg=pages[int(num)-1]
        title=pg[1]
        before=''
        if code.startswith('S'):
            idx=next(j for j,x in enumerate(pg) if x.startswith(code+' '))
            section=next((x for x in reversed(pg[3:idx]) if not re.match(r'S\d\d_',x)),'')
            before=pg[2]+' '+section
        elif code.startswith('P'):before=next(x for x in pg if x.startswith(name+','))
        elif code.startswith('R'):before=pg[next(j for j,x in enumerate(pg) if x.startswith(code+' '))-2]
        else:before=pg[2]
        f.write('\t'.join([name,code,num,direction,line,title,before])+'\n')
if not (root/'work/film.zip').exists():exec((root/'VoiceStudio/film.py').read_text(encoding='utf-8-sig'))
if not (root/'work/originals.zip').exists():exec((root/'VoiceStudio/originals.py').read_text(encoding='utf-8-sig'))
exe=out/'DeathTrain-Voice.exe'
subprocess.run([str(Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'),'/nologo','/target:winexe','/optimize+','/out:'+str(exe),'/resource:'+str(tsv)+',cues', '/resource:'+str(root/'work/film.zip')+',film','/resource:'+str(root/'work/originals.zip')+',originals','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll',str(root/'VoiceStudio/Studio.cs')],check=True)
