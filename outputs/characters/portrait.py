"""Postprocess build.py exports using only the project's source meshes.
Run from any directory after exporting the three rigs from Blender.
"""
from pathlib import Path
import math
import struct
import json

root = Path(__file__).resolve().parent
game = root.parent / 'Baikal3D'

def load(path):
    raw = path.read_bytes()
    length = struct.unpack_from('<I', raw, 12)[0]
    return json.loads(raw[20:20+length]), bytearray(raw[28+length:])

def read(pair, idx):
    doc, data = pair
    acc = doc['accessors'][idx]
    count = acc['count']
    size = int(acc['type'][-1]) if acc['type'] != 'SCALAR' else 1
    def unpack(a, ct, n, width):
        view = doc['bufferViews'][a['bufferView']]
        fmt = struct.Struct('<'+str(width)+{5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}[ct])
        offset = view.get('byteOffset',0)+a.get('byteOffset',0)
        step = view.get('byteStride',fmt.size)
        return [fmt.unpack_from(data,offset+k*step) for k in range(n)]
    ct = acc['componentType']
    out = unpack(acc,ct,count,size) if 'bufferView' in acc else [(0,)*size]*count
    if 'sparse' in acc:
        q = acc['sparse']
        ids = unpack(q['indices'],q['indices']['componentType'],q['count'],1)
        for (i,),v in zip(ids,unpack(q['values'],ct,q['count'],size)):
            out[i]=v
    if acc.get('normalized'):
        assert ct in (5120,5122)
        out=[tuple(x/(32767 if ct==5122 else 127) for x in v) for v in out]
    return out

def append(pair, rows, ct=5126):
    doc,data=pair
    data.extend(bytes(-len(data)%4))
    first=len(data)
    n=len(rows[0])
    fmt=struct.Struct('<'+str(n)+{5126:'f',5121:'B',5123:'H'}[ct])
    for row in rows:
        data.extend(fmt.pack(*row))
    view={'buffer':0,'byteOffset':first,'byteLength':len(data)-first}
    entry={'bufferView':len(doc['bufferViews']),'componentType':ct,'count':len(rows),
           'type':'VEC'+str(n) if n>1 else 'SCALAR'}
    if n==3:
        entry.update(min=list(map(min,zip(*rows))),max=list(map(max,zip(*rows))))
    doc['bufferViews'].append(view)
    doc['accessors'].append(entry)
    return len(doc['accessors'])-1

def smooth(a,b,x):
    t=min(1,max(0,(x-a)/(b-a)))
    return t*t*(3-2*t)

def face(pair, role):
    doc,_=pair
    mesh=doc['meshes'][2]
    assert mesh['name']=='Portrait Body'
    obj=mesh['primitives'][0]
    base=source[0]['meshes'][0]
    raw=base['primitives'][0]
    def uvs(asset, primitive):
        return [tuple(round(x,5) for x in v) for v in read(asset,primitive['attributes']['TEXCOORD_0'])]
    lookup={uv:i for i,uv in enumerate(uvs(source,raw))}
    ids=[lookup[uv] for uv in uvs(pair,obj)]
    def shape(name,pos,norm):
        mesh['extras']['targetNames'].append(name)
        mesh['weights'].append(0)
        obj['targets'].append({'POSITION':append(pair,pos),'NORMAL':append(pair,norm)})
    for name in ['nose_width','nose_length','jaw_width','chin','cheekbones','lips','mouth_width','ear_size']:
        # Use the signed half-difference to keep the runtime blend count low.
        result=[]
        for channel in ['POSITION','NORMAL']:
            maps=[]
            for suffix in ['incr','decr']:
                i=base['extras']['targetNames'].index('face_'+name+'_'+suffix)
                maps.append(read(source,raw['targets'][i][channel]))
            factor=.5325 if channel=='POSITION' else .5
            result.append([tuple((a-b)*factor for a,b in zip(maps[0][i],maps[1][i])) for i in ids])
        shape(name,*result)
    # Corrective expression targets in head space, also moving the brow cards.
    anchor=(0,0,0) if role=='Burned' else (-.028,1.278,.324)
    for index in (2,3):
        mesh=doc['meshes'][index]
        obj=mesh['primitives'][0]
        mesh.setdefault('extras',{}).setdefault('targetNames',[])
        mesh.setdefault('weights',[])
        obj.setdefault('targets',[])
        points=read(pair,obj['attributes']['POSITION'])
        tension=[]
        speech=[]
        for px,py,pz in points:
            x,y,z=px-anchor[0],py-anchor[1],pz-anchor[2]
            brow=math.exp(-((abs(x)-.024)/.023)**2-((y-.017)/.012)**2)*smooth(.064,.094,z)
            if index==3:brow=math.exp(-((abs(x)-.024)/.023)**2)
            tension.append((-.0017*brow*(1 if x>0 else -1),.005*brow*(1. if x>0 else .84),.001*brow))
            mouth=math.exp(-((y+.064)/.014)**2-(x/.034)**4)*smooth(.078,.102,z)
            speech.append((-.13*x*mouth,.001*mouth,.004*mouth))
        shape('concern',tension,[(0,0,0)]*len(points))
        if index==2:shape('round_lips',speech,[(0,0,0)]*len(points))

def trousers(pair, role):
    doc,_=pair
    skin=doc['meshes'][0]['primitives']
    # Drop the old rigid thigh, knee and shoe faces but retain cuffs and gloves.
    for obj in skin[:]:
        joints=read(pair,obj['attributes']['JOINTS_0'])
        indices=[i for i in read(pair,obj['indices']) if joints[i[0]][0]<15]
        if not indices:
            skin.remove(obj)
        elif len(indices)!=doc['accessors'][obj['indices']]['count']:
            assert len(indices)%3==0
            obj['indices']=append(pair,indices,5123)
    raw=denim[0]['meshes'][0]['primitives'][0]
    pts=read(denim,raw['attributes']['POSITION'])
    tex=read(denim,raw['attributes']['TEXCOORD_0'])
    normals=read(denim,raw['attributes']['NORMAL'])
    tri=read(denim,raw['indices'])
    remap={}
    faces=[]
    for i in range(0,len(tri),3):
        corners=[v[0] for v in tri[i:i+3]]
        if all(pts[k][1]<.081 and abs(pts[k][0])<.196 for k in corners):
            faces.extend((remap.setdefault(k,len(remap)),) for k in corners)
    pos,normal,uv,bones,weights=[],[],[],[],[]
    for k in remap:
        x,y,z=pts[k]
        nx,ny,nz=normals[k]
        side=1 if x>0 else -1
        thigh=18 if x>0 else 15
        # The two exported rigs use different bind poses (seated and hunched).
        if role=='Burned':
            a,b,c=(-.745,-.18),(-1.174,-.044),(-1.551,-.19)
        else:
            a,b,c=(.54,0),(.538,.465),(.099,.351)
        t=-y
        def segment(i,j):
            return math.atan2(j[1]-i[1],i[0]-j[0])
        u=smooth(.335,.543,t)
        v=smooth(.76,.868,t)
        seat=smooth(-.04,.18,t)
        angle=(segment(a,b)*(1-u)+segment(b,c)*u)*(1-v)*seat
        ay=a[0]+(b[0]-a[0])*t/.439
        az=a[1]+(b[1]-a[1])*t/.439
        by=b[0]+(c[0]-b[0])*(t-.439)/.416
        bz=b[1]+(c[1]-b[1])*(t-.439)/.416
        cy=(1-v)*((1-u)*ay+u*by)+v*(c[0]+.855-t)
        cz=(1-v)*((1-u)*az+u*bz)+v*c[1]
        depth=z+.044*smooth(.42,.79,t)
        lateral=side*seat*(.039+.01*u)
        si,co=math.sin(angle),math.cos(angle)
        pos.append((x*1.03+lateral,cy+si*depth+.047*(1-seat),cz+co*depth))
        normal.append((nx,ny*co+nz*si,nz*co-ny*si))
        uv.append(tex[k])
        bones.append((0,thigh,thigh+1,thigh+2))
        weights.append((1-seat,seat*(1-u),u*(1-v),v))
    jacket=doc['meshes'][1]['primitives'][0]
    mat=dict(doc['materials'][jacket['material']],name='Rail denim')
    doc['materials'].append(mat)
    attributes={'POSITION':append(pair,pos),'NORMAL':append(pair,normal),'TEXCOORD_0':append(pair,uv),
                'JOINTS_0':append(pair,bones,5121),'WEIGHTS_0':append(pair,weights)}
    skin.append({'attributes':attributes,'indices':append(pair,faces,5123),'material':len(doc['materials'])-1})

def low_hat(pair,cap):
    # Collapse knit ridges for medium distances. The hat follows one bone.
    fields=cap["attributes"]
    pos=read(pair,fields["POSITION"])
    normal=read(pair,fields["NORMAL"])
    skin=read(pair,fields["JOINTS_0"])
    w=read(pair,fields["WEIGHTS_0"])
    assert len(set(skin))==1 and len(set(w))==1
    clusters={}
    lut=[]
    for i,p in enumerate(pos):
        key=tuple(round(x/.011) for x in p)
        bucket=clusters.setdefault(key,(len(clusters),[]))
        bucket[1].append(i)
        lut.append(bucket[0])
    points=[]
    axes=[]
    for _,group in clusters.values():
        points.append(tuple(sum(axis)/len(group) for axis in zip(*(pos[i] for i in group))))
        n=tuple(sum(axis) for axis in zip(*(normal[i] for i in group)))
        length=math.sqrt(sum(v*v for v in n))
        axes.append(tuple(x/length for x in n) if length>.0001 else normal[group[0]])
    indices=read(pair,cap["indices"])
    unique=set()
    out=[]
    for i in range(0,len(indices),3):
        triangle=tuple(lut[j] for j, in indices[i:i+3])
        key=tuple(sorted(triangle))
        if len(set(key))<3 or key in unique:continue
        unique.add(key)
        out.extend((i,) for i in triangle)
    attrs={"POSITION":append(pair,points),"NORMAL":append(pair,axes),
           "JOINTS_0":append(pair,[skin[0]]*len(points),5121),"WEIGHTS_0":append(pair,[w[0]]*len(points))}
    return {"attributes":attrs,"material":cap["material"],"indices":append(pair,out,5123)}

def export(role):
    path=game/(role+'.glb')
    pair=load(path)
    doc,data=pair
    if 'concern' in doc['meshes'][2]['extras']['targetNames']:return
    # Seat all three eye surfaces together inside the socket.
    for obj in doc['meshes'][5]['primitives']:
        attrs=obj['attributes']
        points=read(pair,attrs['POSITION'])
        attrs['POSITION']=append(pair,[(x,y+.0035,z-.0042) for x,y,z in points])
    # The source export has shut lids at rest. Open along its own blink
    # vectors, then rebuild the closing keys against the new neutral pose.
    for index in (2,4):
        obj=doc['meshes'][index]['primitives'][0]
        attrs=obj['attributes']
        for field in ['POSITION','NORMAL']:
            basis=read(pair,attrs[field])
            deltas=[read(pair,key[field]) for key in obj['targets']]
            original=read(pair,attrs['POSITION'])
            opened=[]
            for i,v in enumerate(basis):
                x,y,z=original[i]
                if role!='Burned':x,y,z=x+.028,y-1.278,z-.324
                falloff=math.exp(-((abs(x)-.033)/.013)**2-((y+.001)/.008)**2)
                lower=.0027*falloff*smooth(.074,.093,z) if index==2 and field=='POSITION' else 0
                opened.append(tuple(c-.83*(deltas[0][i][k]+deltas[1][i][k])-(lower if k==1 else 0) for k,c in enumerate(v)))
            attrs[field]=append(pair,opened)
            for key,delta in zip(obj['targets'],deltas):
                key[field]=append(pair,[tuple(.91*x for x in v) for v in delta])
    # Separate the knitted hat so passengers can also use the full hair cards.
    if role=='Sanka':
        parts=doc['meshes'][0]['primitives']
        cap=next(a for a in parts if doc['materials'][a['material']]['name']=='Oxide red wool')
        parts.remove(cap)
        new_node={'name':'KnitCap','mesh':len(doc['meshes']),'skin':0}
        doc['meshes'].append({'name':'KnitCap','primitives':[cap]})
        owner=next(i for i,n in enumerate(doc['nodes']) if n.get('mesh')==0)
        parent=next((n['children'] for n in doc['nodes'] if owner in n.get('children',[])),doc['scenes'][0]['nodes'])
        parent.append(len(doc['nodes']))
        doc['nodes'].append(new_node)
        parent.append(len(doc['nodes']))
        doc['nodes'].append({'name':'CapDistance','mesh':len(doc['meshes']),'skin':0})
        doc['meshes'].append({'name':'CapDistance','primitives':[low_hat(pair,cap)]})
    # A small bend field on the actual hair cards. Bases stay attached.
    hair=doc['meshes'][6]
    obj=hair['primitives'][0]
    points=read(pair,obj['attributes']['POSITION'])
    shift=[]
    for x,y,z in points:
        if role!='Burned':x,y,z=x+.028,y-1.278,z-.324
        w=smooth(.04,.146,y)*(.53+.47*math.sin(66*x+28*z))
        shift.append((.006*w,.001*w,.003*w))
    hair.update(extras={'targetNames':['hair_lag']},weights=[0])
    obj['targets']=[{'POSITION':append(pair,shift),'NORMAL':append(pair,[(0,0,0)]*len(points))}]
    face(pair,role)
    trousers(pair,role)
    data.extend(bytes(-len(data)%4))
    doc['buffers'][0]['byteLength']=len(data)
    meta=json.dumps(doc,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    blob=struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(data),len(meta),b'JSON')+meta
    path.write_bytes(blob+struct.pack('<I4s',len(data),b'BIN\0')+data)
    print(role,len(data))

if __name__=='__main__':
    source=load(root/'base_body.glb')
    denim=load(root/'Denim.glb')
    for actor in ['Sanka','Driver','Burned']:export(actor)
