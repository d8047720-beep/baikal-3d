"""Run with Blender 5.1 Python. Coordinates are X right, Y up, Z forward."""
from pathlib import Path
import bpy, json, math, random
from math import sin,cos,pi,tau
from mathutils import Vector as V, Matrix
folder=Path(__file__).resolve().parent
game=folder.parent/'Baikal3D'
anatomy=json.loads((game/'anatomy.json').read_text())
def xyz(p):return (p[0],-p[2],p[1])
X,Y,Z=[V(p) for p in [(1,0,0),(0,1,0),(0,0,1)]]
def mat(name,hexcol,rough=.84,light=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    rgba=[(i/255)**2.2 for i in bytes.fromhex(hexcol)]+[1.]
    m.diffuse_color=rgba
    for key,val in [('Base Color',rgba),('Roughness',rough),('Specular IOR Level',.19)]:
        shader.inputs[key].default_value=val
    if light:
        shader.inputs['Emission Color'].default_value=rgba
        shader.inputs['Emission Strength'].default_value=light
    return m

def mesh(name,verts,faces,material,joint,uv=None):
    data=bpy.data.meshes.new(name)
    data.from_pydata([xyz(v) for v in verts],[],faces)
    data.update()
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    data.materials.append(material)
    if uv:
        layer=data.uv_layers.new()
        for loop in data.loops:layer.data[loop.index].uv=uv[loop.vertex_index]
    for poly in data.polygons:poly.use_smooth=True
    obj.parent=rig
    groups={}
    for i in range(len(verts)):
        for bone,weight in (joint[i] if isinstance(joint,list) else [(joint,1.)]):
            if weight<=0:continue
            if bone not in groups:groups[bone]=obj.vertex_groups.new(name=bone)
            groups[bone].add([i],weight,'REPLACE')
    obj.modifiers.new('Skin','ARMATURE').object=rig
    return obj

def grids(name,rings,material,bone):
    # Circular sections. The tangent cross vertical points outwards.
    n=len(rings[0])
    faces=[]
    for j in range(len(rings)-1):
        for i in range(n):
            l=j*n+i
            r=j*n+(i+1)%n
            faces.append((l,r,r+n,l+n))
    return mesh(name,[v for row in rings for v in row],faces,material,bone)

def oval(name,c,r,m,bone,n=20):
    rings=[]
    for j in range(13):
        b=-pi/2+.001+(pi-.002)*j/12
        rings.append([V(c)+V((r[0]*cos(b)*sin(a),r[1]*sin(b),r[2]*cos(b)*cos(a))) for a in angles(n)])
    return grids(name,rings,m,bone)
def angles(n):return [tau*i/n for i in range(n)]
def tube(name,pts,rs,m,bone,n=10,rib=0):
    rings=[]
    right=None
    for j,p in enumerate(pts):
        d=(V(pts[min(j+1,len(pts)-1)])-V(pts[max(j-1,0)])).normalized()
        if right is None:right=X if abs(d.x)<.88 else Z
        normal=right.cross(d).normalized()
        right=d.cross(normal).normalized()
        r=rs[j] if isinstance(rs,list) else rs
        rings.append([V(p)+(right*sin(a)+normal*cos(a))*r*(1+rib*cos(24*a)) for a in angles(n)])
    return grids(name,rings,m,bone)

def armature():
    global rig
    arm=bpy.data.armatures.new('Baikal')
    rig=bpy.data.objects.new(label,arm)
    scene.collection.objects.link(rig)
    rig.show_in_front=True
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    def joint(name,p,t,parent=None):
        b=arm.edit_bones.new(name)
        b.head=xyz(p)
        b.tail=xyz(t)
        if parent:b.parent=arm.edit_bones[parent]
    joint('Pelvis',hip,hip+Y*.1)
    joint('Spine',hip+Y*.1,neck,'Pelvis')
    joint('Neck',neck,H-Y*.06,'Spine')
    joint('Head',H-Y*.06,H+Y*.12,'Neck')
    joint('Jaw',H+V((0,-.038,.017)),H+V((0,-.113,.116)),'Head')
    for k,suffix in sides:
        a,e,w,h=arms[k]
        joint('UpperArm'+suffix,a,e,'Spine')
        joint('Forearm'+suffix,e,w,'UpperArm'+suffix)
        joint('Hand'+suffix,w,h,'Forearm'+suffix)
        a,b,c=legs[k]
        joint('Thigh'+suffix,a,b,'Pelvis')
        joint('Shin'+suffix,b,c,'Thigh'+suffix)
        joint('Boot'+suffix,c,c+Z*.16,'Shin'+suffix)
        eye=H+V((.035*k,-.002,.093))
        joint('Eye'+suffix,eye,eye+Z*.025,'Head')
        joint('Lid'+suffix,eye+Y*.01,eye+Y*.01+Z*.018,'Head')
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.display_type='STICK'

def section(src,include):
    # The source scans use a single indexed triangle primitive. Retain the UV seams.
    import struct
    buf=(folder/(src+'.glb')).read_bytes()
    length=struct.unpack_from('<I',buf,12)[0]
    meta=json.loads(buf[20:20+length])
    def read(attr,fmt):
        ac=meta['accessors'][attr]
        block=meta['bufferViews'][ac['bufferView']]
        return list(struct.iter_unpack(fmt,buf[28+length+block['byteOffset']:28+length+block['byteOffset']+block['byteLength']]))
    points=read(0,'<fff')
    uv=read(2,'<ff')
    ids=[i for i, in read(3,'<I')]
    faces=[];mapping={}
    for i in range(0,len(ids),3):
        corners=ids[i:i+3]
        if all(include(*points[j]) for j in corners):
            faces.append(tuple(mapping.setdefault(j,len(mapping)) for j in corners))
    return [points[i] for i in mapping],faces,[(uv[i][0],1-uv[i][1]) for i in mapping]

def clothing():
    # Keep Mint's normal map, stitch layout and original surface UVs.
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.import_scene.gltf(filepath=str(folder/'Denim.glb'))
    garment=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    material=garment.data.materials[0]
    material.name='Depot jacket'
    for node in material.node_tree.nodes:
        if node.type=='TEX_IMAGE':
            if not node.image.packed_file:node.image.pack()
            node.image.filepath='//'+node.image.name+'.jpg'
    bpy.data.objects.remove(garment,do_unlink=True)
    raw,faces,uv=section('Denim',lambda x,y,z:.013<y<.65)
    verts=[];weights=[]
    def smooth(t):
        t=max(0,min(1,t))
        return t*t*(3-2*t)
    for x,y,z in raw:
        k=1 if x>0 else -1
        suffix='.L' if x>0 else '.R'
        a,e,w,h=arms[k]
        part=smooth((abs(x)-.19)/.024)*(1-smooth((y-.34)/.25))
        if y>.22:part*=smooth((abs(x)-.154)/.082)
        center=hip.lerp(neck,(y-.023)/.635)
        torso=center+V((x*1.12,0,(z+.023)*1.1))
        t=(.566-y)/.555
        m=smooth((t-.36)/.3)
        axis=(e-a).lerp(w-e,m).normalized()
        right=X-axis*X.dot(axis)
        right.normalize()
        cross=axis.cross(right)
        line=a.lerp(e,2*t) if t<.5 else e.lerp(w,2*t-1)
        if .36<t<.64:
            u=(t-.36)/.28
            line=a.lerp(e,.72).lerp(e,u).lerp(e.lerp(e.lerp(w,.28),u),u)
        adjust=z+.062-.106*max(0,t-.51)*1.8
        delta=right*(x-k*(.211+.063*min(1,max(0,t*2))))+cross*adjust
        arm=line+delta*(1.15+.065*sin(48*t+8*z))
        if infected and t>.55:arm=line+delta*.62
        if t>.79 and not infected:arm=line+delta*(1.12-.13*smooth((t-.79)/.2))
        verts.append(torso.lerp(arm,part))
        weights.append([('Spine',1-part),('UpperArm'+suffix,part*(1-m)),('Forearm'+suffix,part*m)])
    mesh('Depot jacket',verts,faces,material,weights,uv)

def driver_details():
    tweed=mat('Tweed','39332e')
    seam=mat('Cap seam','584f42')
    peak=mat('Peak','251e1a')
    # Sloped eight-panel railway cap and stitched visor.
    sections=[(.035,.96,0),(.05,1.,0),(.054,1.1,.008),(.076,1.13,.006),(.102,1.07,-.009),(.134,.83,-.022),(.155,.51,-.029),(.165,.01,-.03)]
    rings=[]
    for y,r,z in sections:
        rings.append([H+V((sin(a)*.101*r,y-.016*cos(a)*r+.004*sin(a),cos(a)*.128*r+z)) for a in angles(96)])
    grids('Tweed',rings,tweed,'Head')
    for j in range(0,96,12):tube('Gore',[row[j] for row in rings[2:]],.0015,seam,'Head',5)
    for j in [0,2]:tube('Piping',rings[j]+[rings[j][0]],.0018,seam,'Head',6)
    oval('Peak',H+V((0,.026,.097)),(.096,.006,.071),peak,'Head',48)
    greys=[mat('Whiskers'+str(i),c) for i,c in enumerate(['857463','53493d','b19d84','73685b'])]
    for s in [-1,1]:
        for j in range(72):
            t=j/72
            h=random.uniform(-.003,.003)
            pts=[]
            for l in range(8):
                u=l/7
                pts.append(H+V((s*(.002+.021*t+.024*u),-.053-.013*t-.023*u*u+h,.116-.013*t+.006*sin(pi*u)-.015*u*u)))
            tube('Whisker',pts,[.0026*(1-.91*(i/7)**3) for i in range(8)],random.choice(greys),'Head',5)
        for i in range(16):
            p=H+V((s*(.076+.008*random.random()),.036,.044+.022*random.random()))
            tube('Sideburn',[p,p-Y*.03,p-Y*(.052+.02*random.random())+Z*.009],[.005,.004,.001],random.choice(greys),'Head',5)

def head():
    # Bake identity while retaining animated eyelids, lashes and gaze.
    for source in ('base_body','hair_short04' if infected else 'hair_short02'):
        before=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(folder/(source+'.glb')))
        imported=set(bpy.data.objects)-before
        for o in sorted(imported,key=lambda ob:ob.name):
            if o.type!='MESH' or not o.data.shape_keys:continue
            base=o.name=='Body'
            keys=o.data.shape_keys.key_blocks
            preset={'gender_male':1.}
            if base:
                preset.update({'face_jaw_width_incr':.42,'face_cheekbones_incr':.53,'face_nose_width_incr':.32} if infected else {'face_chin_decr':.22,'face_nose_width_decr':.17})
            if driver and base:
                preset.update(face_jaw_width_incr=.68,face_cheekbones_incr=.41,face_nose_width_incr=.67,face_nose_height_incr=.28,face_chin_incr=.34)
            for name,val in preset.items():
                if name in keys:keys[name].value=val
            baked=o.shape_key_add(name='Identity',from_mix=True)
            coords=[o.matrix_world@v.co for v in baked.data]
            remap={};faces=[];slots=[]
            uv={}
            for poly in o.data.polygons:
                if base and any(coords[i].z<1.414 or (coords[i].z<1.463 and coords[i].y>-.081 and abs(coords[i].x)>.052) or (coords[i].y>.002 and coords[i].z<1.485) or abs(coords[i].x)>.098 for i in poly.vertices):continue
                faces.append(tuple(remap.setdefault(i,len(remap)) for i in poly.vertices))
                slots.append(poly.material_index)
                for l in poly.loop_indices:
                    uv[o.data.loops[l].vertex_index]=o.data.uv_layers.active.data[l].uv[:]
            points=[];weights=[]
            for idx in remap:
                x,y,z=coords[idx]
                if o.name=='Eyes':
                    y-=.0101
                    z-=.0071
                p=V((x,z-1.525,-y-.063))*1.065
                if driver:
                    p.x*=1.08
                    if o.name.startswith("Hair") and p.y>.008:
                        p.y=.008+(p.y-.008)*.63
                        p.z*=.88
                    if base and p.y>.038:p.y=.038+(p.y-.038)*.82
                    if base and p.z>.055 and -.095<p.y<-.01:
                        p.y-=.006*sin(pi*(p.y+.095)/.085)*min(1,abs(p.x)*25)
                points.append(H+p)
                jaw=min(1.,max(0.,(-p.y-.066)*80))*min(1.,max(0.,(p.z-.018)*23))
                weights.append([('Head',1-jaw),('Jaw',jaw)])
            mats=list(o.data.materials)
            for m in mats:m.name='Portrait '+('Skin' if base else m.name)
            obj=mesh('Portrait '+o.name,points,faces,mats[0],weights,[uv[i] for i in remap])
            for m in mats[1:]:obj.data.materials.append(m)
            for poly,slot in zip(obj.data.polygons,slots):poly.material_index=slot
            if base:verts,triangles=points,faces
            if base or o.name in ('Eyelashes','Eyes'):
                basis=obj.shape_key_add(name='Basis')
                for k in keys:
                    if not k.name.startswith(('blink_','look_')):continue
                    delta=[(k.data[i].co-keys[0].data[i].co)*1.065 for i in remap]
                    if max(d.length for d in delta)<.00001:continue
                    key=obj.shape_key_add(name=k.name,from_mix=False)
                    for n,d in enumerate(delta):key.data[n].co=basis.data[n].co+d
        for o in imported:bpy.data.objects.remove(o,do_unlink=True)
    for img in bpy.data.images:
        if not img.packed_file:img.pack()
        img.filepath='//'+img.name+'.png'
    if infected:
        # Project a branched fissure onto the actual cheek and jaw surface.
        from mathutils.bvhtree import BVHTree
        surface=BVHTree.FromPolygons(verts,triangles,all_triangles=False)
        crust=mat('Cinder','211916')
        fire=mat('Ember','d56223',.78,1.08)
        paths=[[(57,-12),(53,-29),(43,-34),(49,-47),(36,-57),(34,-70),(21,-79),(25,-97),(12,-109)],
               [(49,-47),(62,-48),(69,-58)],[(34,-70),(45,-72),(49,-83)],
               [(-59,-39),(-52,-52),(-39,-53),(-44,-62),(-31,-77)],
               [(-52,-52),(-58,-62),(-65,-65)]]
        for j,path in enumerate(paths):
            points=[]
            for a,b in zip(path,path[1:]):
                for i in range(5):
                    v=V(a).lerp(V(b),i/5)
                    v.x+=random.uniform(-1.3,1.3)
                    hit=surface.ray_cast(H+V((v.x*.001,v.y*.001,.21)),-Z,.2)[0]
                    if hit is not None:points.append(hit)
            if len(points)<2:continue
            radii=[(.0017 if j==0 else .00096)*(.28+.72*sin(pi*i/len(points)))*random.uniform(.63,1.22) for i in range(len(points))]
            tube('Crust',points,[r*1.65 for r in radii],crust,'Head',6)
            tube('Fissure',[q+Z*r*1.54 for q,r in zip(points,radii)],radii,fire,'Head',6)
    if driver:driver_details()
    elif not infected:
        knit=mat('Oxide red wool','522211')
        rings=[]
        for j in range(37):
            t=j/36
            r=(1.03 if t<.33 else .96)*math.sqrt(max(.0001,1-max(0,(t-.33)/.67)**2))
            rings.append([H+V((.109*r*sin(a)-.019*t,.049+.143*t+.01*cos(a),.134*r*cos(a)-.031*t))+V((sin(a),0,cos(a)))*.0025*cos(57*a)*(1-t) for a in angles(228)])
        grids('Rib knit cap',rings,knit,'Head')
        for j in (0,11):
            tube('Fold',rings[j]+[rings[j][0]],.004,knit,'Head',6)

def body():
    coat=mat('Weathered canvas','433629' if infected else '212726')
    trim=mat('Worn seams','72624b')
    dark=mat('Wool','372e28')
    brass=mat('Old brass','a78755',.39)
    ochre=mat('Old scarf','ae7934')
    black=mat('Boot leather','231e19',.52)
    ember=mat('Ember','c05422',.52,.9)
    tube('Neck',[neck-Y*.041,H-Y*.052],[.079,.07],skin,'Neck',32)
    tube('Pullover',[neck-Y*.184-Z*.086,neck-Y*.07,neck+Y*.026],[.086,.118,.097],dark,'Spine',96,.022)
    tube('Knit collar',[neck-Y*.112,neck-Y*.052,neck+Y*.013],[.126,.129,.124],dark,'Neck',120,.042)
    clothing()
    for k,suffix in sides:
        # Faced lapel over the work jacket and double topstitching.
        collar=[neck+V((k*x,y,z)) for x,y,z in [(.109,.041,.046),(.173,-.032,.087),(.136,-.078,.123),(.144,-.088,.123),(.011,-.214,.097),(.079,-.078,.146)]]
        fac=[(0,1,2),(0,2,5),(5,2,3),(5,3,4)]
        mesh('Folded collar',collar,[f[::(-k)] for f in fac],coat,'Spine')
        tube('Trim',collar[:5],.0032,dark,'Spine',6)
        for j in range(10):
            a=collar[3].lerp(collar[4],j/10)
            b=collar[3].lerp(collar[4],(j+.55)/10)
            tube('Thread',[a+Z*.003,b+Z*.003],.0009,trim,'Spine',5)
        oval('Snap',collar[2]+Z*.005,(.007,.007,.003),brass,'Spine')
        a,e,w,h=arms[k]
        pts=[];radii=[];weights=[]
        count=72
        for j in range(57):
            t=j/56
            c=a.lerp(e,min(1,2*t)) if t<=.5 else e.lerp(w,2*t-1)
            if .32<t<.68:
                f=(t-.32)/.36
                c=a.lerp(e,.64).lerp(e,f).lerp(e.lerp(e.lerp(w,.36),f),f)
            r=(.11-.046*t+.005*sin(45*t)+.003*cos(26*t))
            if t<.14:r*=math.sqrt(max(.01,1-((t-.14)/.14)**2))
            if infected and t>.53:r=.046-.015*(t-.53)
            pts.append(c);radii.append(r)
            mix=max(0,min(1,(t-.36)/.27))
            weights.extend([[('UpperArm'+suffix,1-mix),('Forearm'+suffix,mix)]]*count)
        end=31 if infected else 55

        if not infected:
            tube('Inner sleeve',pts[3:54],[r*.974 for r in radii[3:54]],coat,weights[216:54*72],count,.012)
        if infected:
            tube('Charred arm',pts[end-1:],radii[end-1:],black,'Forearm'+suffix,32)
            tube('Vein',[v+Z*.042+X*.005*sin(i*2.) for i,v in enumerate(pts[end:])],.0017,ember,'Forearm'+suffix,5)
        tube('Cuff',pts[end-4:end]+[pts[end]],[(.077 if infected else .078)-.006*i for i in range(5)],dark,'Forearm'+suffix,96,.046)
        fore=(w-e).normalized()
        end_pt=pts[end]
        tube('Wrist binding',[end_pt-fore*.004,end_pt+fore*.013,end_pt+fore*.015],[.051,.039,.001],dark,'Forearm'+suffix,64,.04)
        if not infected:
            tube('Wrist',[w-fore*.101,w-fore*.034,w,w+(h-w)*.16],[.041,.039,.034,.029],hands,'Hand'+suffix,30)
        raw,idx=anatomy[1]
        verts=[]
        axis=(h-w).normalized()
        up=-Z if infected else Y
        right=up.cross(axis).normalized()
        up=axis.cross(right)
        for x,y,z in raw:
            x*=1-.37*max(0,(z-.07)/.12)
            y+=.013*max(0,(z-.075)/.12)
            verts.append(w+axis*z+up*y-right*x*k)
        faces=[idx[i:i+3][::k] for i in range(0,len(idx),3)]
        mesh('Fingers',verts,faces,black if infected else hands,'Hand'+suffix)
        if infected:
            line=[w+axis*(.017+j*.007)+Z*.023+X*(.009*sin(j*.8)+.002*sin(j*3)) for j in range(16)]
            tube('Fracture',line,.0011,ember,'Hand'+suffix,5)
            tube('Branch',[line[8],line[8]+V((.011,.003,0)),line[8]+V((.018,.017,-.004))],.00081,ember,'Hand'+suffix,5)
        q,r,b=legs[k]
        tube('Thigh',[q,r],[.115,.097],dark,'Thigh'+suffix,28)
        oval('Knee',r,(.098,.1,.104),dark,'Shin'+suffix)
        tube('Trousers',[r,b],[.093,.073],dark,'Shin'+suffix,36)
        oval('Shoe',b+Z*.044,(.087,.101,.17),black,'Boot'+suffix)
    for i in range(4):
        pts=[neck+V((.117*sin(a),.017*i-.027+.023*sin(a+i*.27)-.017*cos(a),.131*cos(a)+.017)) for a in angles(60)]
        tube('Scarf',pts+[pts[0]],.023,ochre if infected else dark,'Neck',12)
    if infected:
        for k in (-1,1):
            tube('Silk',[neck+V((.045*k,-.02,.16)),neck+V((0,-.088,.19)),neck+V((.057*k,-.231,.142))],[.021,.028,.017],ochre,'Spine',10)

def clips():
    # Keyframed channels for the Blender timeline and the game.
    scene.render.fps=24
    scene.frame_start=1;scene.frame_end=97
    for frame in range(1,98,2):
        t=tau*(frame-1)/96
        for name,axis,val in [('Spine',0,.009*sin(t)),('Neck',0,.012*cos(t)),('Head',2,.031*sin(t)),('Forearm.L',0,.016*sin(t)),('Hand.R',0,.037*cos(t)),('Eye.R',2,.027*sin(3*t)),('Eye.L',2,.027*sin(3*t))]:
            b=rig.pose.bones[name]
            b.rotation_mode='XYZ'
            b.rotation_euler[axis]=val
            b.keyframe_insert(data_path='rotation_euler',frame=frame)
    rig.animation_data.action.name='Breathing'
    scene.frame_set(1)

sides=[(-1,'.R'),(1,'.L')]
import sys
for label in (['Driver'] if '--driver' in sys.argv else ['Sanka','Burned','Driver']):
    infected=label=='Burned'
    driver=label=='Driver'
    random.seed(347)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.use_auto_save_temporary_files=False
    hair=mat('Hair','241911')
    highlights=mat('Chestnut','422c20')
    skin=mat('Skin','573324' if not infected else '50433c')
    hands=mat('Hands','54352a')
    oxide=mat('Oxide','783320')
    H=V((0,0,0)) if infected else V((-.028,1.278,.324))
    hip=V((0,-.745,-.18)) if infected else V((0,.54,0))
    neck=H+V((.013,-.148,-.105))
    legs={};arms={}
    for k in [-1,1]:
        legs[k]=[hip+X*k*.127,hip+V((k*.156,-.429,.136) if infected else (k*.156,-.002,.465)),hip+V((k*.17,-.806,-.01) if infected else (k*.172,-.441,.351))]
        if infected:
            w=V((.241*k,.201 if k<0 else -.105,.206))
            arms[k]=[V((.181*k,-.228,-.127)),V((.376*k,-.007 if k<0 else -.289,.013)),w,w+Y*.172]
        else:
            w=V((.135*k,.881,.833 if k<0 else .63))
            arms[k]=[V((.168*k,1.033,.095)),V((.287*k,.911,.418)),w,w+V((-.141*k,0,.137))]
    armature();head();body()
    bpy.ops.object.select_all(action='DESELECT')
    parts=[o for o in scene.objects if o.type=='MESH' and not o.name.startswith('Portrait ') and o.name!='Depot jacket']
    for o in parts:o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    parts[0].name='Clothing and body'
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    clips()
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/(label+'.blend')),compress=True,relative_remap=False)
    # Remove local machine paths stored by Blender in file-browser defaults and packed images.
    import zstandard, re
    saved=folder/(label+'.blend')
    with saved.open('rb') as src:
        data=zstandard.ZstdDecompressor().stream_reader(src).read()
    def portable(m):
        old=m.group(0)
        new=(b'//../concepts/'+art.encode()) if old.endswith(b'.png') else b'//'
        return new.ljust(len(old),bytes(1))
    art='06-stages.png' if infected else '17-tea.png'
    data=re.sub(rb'[A-Za-z]:[\\/]Users[\\/][^\x00]+',portable,data)
    data=re.sub(rb'(?<=\x00)[^\x00]{0,160}[\\/]outputs[\\/]concepts[\\/][^\x00]+\.png\x00',lambda m:bytes(len(m.group(0))),data)
    saved.write_bytes(zstandard.ZstdCompressor(level=5).compress(data))
    bpy.ops.export_scene.gltf(filepath=str(game/(label+'.glb')),export_format='GLB',export_animations=True,export_yup=True,export_skins=True,export_image_format='NONE' if driver else 'AUTO')
    print('EXPORTED',label,len(rig.data.bones))

# Apply the same portrait, garment and LOD pass to all three exports.
import runpy
runpy.run_path(str(folder/'portrait.py'),run_name='__main__')
