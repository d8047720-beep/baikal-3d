extends RefCounted
# Mesh batches are split into lighting zones, so distant lanterns do not compete
# for a single mesh's light budget in the compatibility renderer.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const H=PI*.5
const C="e1ceac"
const WALL="c6a575"
const BASE="685d53"
const GREEN="264338"
const WOOD="613b27"
const BROWN="3b2921"
const DARK="182328"
const FRAME="364147"
const RED="98372a"
const COPPER="b78a50"
const WHITE="b5c5d0"
const GLASS="273843"
const GLOW="ffe3a3"
const PAPER="efdcb3"
const FLOOR="6b635a"
var root
var g
var queue={}
var mats=[]
var shapes=[]
var shell
var rng=RandomNumberGenerator.new()
var blockers
var hands=[]
var moving=[]
var obstacles=[]
var heater

func build(platform):
 root=platform
 g=platform.game
 rng.seed=1703
 blockers=StaticBody3D.new()
 root.add_child(blockers)
 shapes=g.proto.duplicate()
 var cylinder=shapes[1].duplicate()
 cylinder.radial_segments=40
 shapes.append(cylinder)
 shell=Shader.new()
 shell.code=FileAccess.get_file_as_string("res://terminal.gdshader")
 for kind in ["plain","snow","wood","brass"]:
  var m=ShaderMaterial.new()
  m.shader=shell
  m.set_shader_parameter("pat",root.yard.pat)
  m.set_shader_parameter("station_from_world",root.global_transform.affine_inverse())
  if kind!="plain":m.set_shader_parameter(kind,true)
  mats.append(m)
 for data in [["ffcd83",1.33],["fba75d",.47],["ff4a21",1.55],["bae2eb",.78],["ffe2ac",1.63]]:
  mats.append(root.yard.glow(data[0],data[1]))
 grounds()
 balconies()
 station()
 hall()
 equipment()
 roofline()
 if root.rescue:
  for i in 6:
   b(-7.64,.18+i*.29,-9.41,2.6,.19,.16,WOOD,2,Z*(.24 if i%2 else -.17))
  bench(-7.6,-9.,1)
  for i in 8:
   b(-.53+i*.09,.044,-1.7+i*.37,.09,.015,1.78,"9bacc1",1,Y*.12)
   b(-1.6+i*.37,.044,-7.2+i*.23,.21,.012,.27,PAPER,0,Y*i)
  tag("−45 °C",1.94,1.87,.52,.153,"ffd083")
  for side in [-1,1]:
   for i in 12:b(side*.21-.155*i,.023,.82+i*.97,.082,.01,1.13,"686565",0,Y*(-.16))
  for i in 6:b(8.13+i*.2,.24+i*.065,-9.3,.19,.41,.42,BROWN,2,Z*.33)
  lamp(-5.96,2.15,-1.74,"f7bf77",1.55,4.)
 bake()

func piece(p,d,c,r=Vector3.ZERO,kind=0,mat=0):
 var k=mat*10+kind
 if not queue.has(k):queue[k]=[]
 queue[k].append([Transform3D(Basis.from_euler(r).scaled_local(d),p),Color(c).srgb_to_linear()])

func b(x,y,z,w,h,d,c,mat=0,rot=Vector3.ZERO):
 piece(Vector3(x,y,z),Vector3(w,h,d),c,rot,0,mat)

func beam(a,end,w,d,c,mat=0):
 var delta=end-a
 piece((a+end)*.5,Vector3(w,delta.length()+.017,d),c,Quaternion(Y,delta.normalized()).get_euler(),0,mat)

func pipe(a,end,r,c,mat=3):
 var delta=end-a
 piece((a+end)*.5,Vector3(r,delta.length(),r),c,Quaternion(Y,delta.normalized()).get_euler(),1,mat)

func roundel(p,diameter,depth,c,mat=0,rot=Vector3.ZERO):
 piece(p,Vector3(diameter,depth,diameter),c,rot,3,mat)

func bake():
 for k in queue:
  var items=queue[k]
  var mm=MultiMesh.new()
  mm.mesh=shapes[k%10]
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.instance_count=items.size()
  for i in items.size():
   mm.set_instance_transform(i,items[i][0])
   mm.set_instance_color(i,items[i][1])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  var index=floori(k/10.)
  obj.material_override=mats[index]
  if index>=4:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if index==8:root.lights.append(obj)
  root.add_child(obj)
 queue.clear()

func solid(x,y,z,w,h,d,id=""):
 var p=Vector3(x,y,z)
 var size=Vector3(w,h,d)
 if root.rescue and y+h*.5>.11 and y-h*.5<1.78:obstacles.append(Rect2(x-w*.5,z-d*.5,w,d))
 if id!="":
  g.solid(p,size,id,root)
  return
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=size
 shape.position=p
 blockers.add_child(shape)

func tag(text,x,y,z,size,c=PAPER,angle=0.):
 var o=root.label(text,Vector3(x,y,z),size,c)
 o.visibility_range_end=80.
 o.rotation.y=angle
 o.outline_size=3
 o.outline_modulate=Color("15191cc0")
 return o

func lamp(x,y,z,color,energy,r):
 return root.light(Vector3(x,y,z),color,energy,r)

func grounds():
 b(3.5,-.51,7.1,76.,.95,15.45,"484649")
 solid(3.55,-.49,7.,67.3,.98,15.6)
 for i in range(-4,6):
  for j in 8:
   var x=i*8.+j+.5
   for k in 15:b(x,-.025,k+.06,.984,.05,.996,"747575",1)
   b(x,.011,14.18,.989,.024,.107,"e1ac50")
   b(x,.026,14.625,.982,.073,.27,WHITE,1)
  bake()
 # Continuous walkable edge and a low fence where the train ends.
 if root.rescue:
  var x=root.ENTRY.x
  for side in [-1,1]:solid(x+side*21.,1.,14.958,40.5,2.,.32)
  solid(x,-.45,15.,1.6,.9,1.8)
  solid(x,1.,15.49,1.6,2.,.12)
 else:solid(3.,1.,14.958,69.,2.,.32)
 for z in [12.9,13.3]:
  for i in 23:b(i*3.-28,.021,z,1.46,.014,.033,"c1a87e")
 for x in [-30.,37.]:
  solid(x,1.1,7.45,.32,2.2,15.1,"barrier")
  for i in 11:
   var z=.57+1.4*i
   b(x,1.28,z,.18,2.6,.17,FRAME,3)
   for y in [.34,1.8,2.1]:
    b(x,y,z,.155,.191,1.45,WOOD,2)
   for j in 5:b(x,1.,z+j*.23-.49,.057,1.97,.047,DARK,3)
   b(x,2.31,z,.29,.118,1.47,WHITE,1)
   if i%2==0:
    b(x,1.417,z,.2,.26,1.4,RED)
    for k in 4:b(x,1.417,z-.55+.36*k,.203,.257,.16,C,0,X*.53)
  tag("ПРОХОД ЗАКРЫТ",x+(.17 if x<0 else -.17),1.81,7.6,.22,PAPER,H if x<0 else -H)
 for i in 10:
  var x=-30.6+1.57*i
  b(x,.56,14.55,.105,1.19,.103,FRAME,3)
  for y in [.33,.75,1.1]:b(x,y,14.55,1.627,.05,.058,"95734e",3)
  b(x,1.15,14.55,1.58,.058,.094,WHITE,1)
 # Tracks continue past the station in the other direction.
 for i in 2:
  var z=23.2+i*4.64
  for s in [-1,1]:
   b(0,-.939,z+s*.768,118.,.12,.148,FRAME,3)
  for j in 97:b(-48.+j,-1.,z,.22,.102,2.74,"53423b",2)
 bake()
 for x in [-25.,-14.,-6.25,6.25,16.,30.,35.]:
  lantern(x,4.05 if absf(x)<9. else 7.7)
 for x in [-23.,-9.4,12.,31.]:
  bench(x,4.48,-1)
  case_at(x+1.89,4.57,WOOD)
  case_at(x+2.55,4.55,"334645")
 for x in [-28.23,-15.,14.,33.]:
  shelter(x)
  bake()
 for i in 22:
  var x=-29.+i*3.
  if absf(x)<3.:continue
  for j in 4:
   piece(Vector3(x+.43*j,.005,.30+rng.randf()*.402),Vector3(1.7+rng.randf(),.38+.41*rng.randf(),.85+.53*rng.randf()),WHITE,Y*rng.randf()*.36,2,1)
 # Painted footprints, a path through the snow and scraps on the platform.
 for j in 76:
  var i=float(j%23)
  var p=Vector3(-.25*i+.2*sin(i*.27),.019,.65*i) if j<23 else Vector3(-21.+(j-23)*.8,.019,10.+.31*sin(j*.47))
  p.x+=.125 if j%2==1 else -.125
  piece(p,Vector3(.108,.013,.26),"595a5b",Y*(.29 if j<23 else 1.47)+Y*rng.randf_range(-.17,.17),2)
 for j in 38:
  var x=rng.randf_range(-24.,27.)
  var z=rng.randf_range(.8,13.1)
  b(x,.017,z,.166,.008,.214,"af9e87",0,Y*rng.randf()*3.)
 bake()
 landing()

func lantern(x,z):
 solid(x,1.43,z,.36,2.86,.36)
 roundel(Vector3(x,.08,z),.54,.18,BASE)
 pipe(Vector3(x,.14,z),Vector3(x,3.98,z),.113,DARK)
 for q in [[.29,.34,.33],[.82,.21,.79],[1.27,.261,.071],[1.36,.205,.048],[3.25,.192,.102],[3.34,.234,.054],[3.92,.17,.13]]:
  roundel(Vector3(x,q[0],z),q[1],q[2],FRAME,3)
 for s in [-1,1]:
  pipe(Vector3(x,3.67,z),Vector3(x+s*.46,3.67,z),.062,DARK)
  pipe(Vector3(x,3.33,z),Vector3(x+s*.44,3.67,z),.037,COPPER)
  roundel(Vector3(x+s*.43,3.74,z),.19,.114,DARK)
  piece(Vector3(x+s*.43,3.963,z),Vector3.ONE*.388,GLOW,Vector3.ZERO,2,4 if x!=16. else 0)
  roundel(Vector3(x+s*.43,4.137,z),.178,.054,DARK)
 if x!=16.:lamp(x,3.7,z,"ffbe76",2.18,7.2)

func shelter(x):
 for k in 3:
  var p=x+k*3.12
  b(p,3.985,11.67,3.19,.166,4.54,GREEN)
  b(p,4.107,11.67,3.21,.145,4.59,WHITE,1)
  b(p,1.95,12.2,.144,3.95,.166,FRAME,3)
  solid(p,1.95,12.2,.168,3.9,.168)
  b(p,3.71,11.67,.126,.22,4.45,FRAME,3)
  for s in [-1,1]:
   beam(Vector3(p,2.94,12.2),Vector3(p,3.77,12.2+s*1.17),.087,.079,DARK,3)
   b(p,3.85,11.67+2.25*s,3.19,.169,.117,FRAME)
  b(p,3.697,10.478,.93,.087,.17,C,4 if k!=1 else 0)
  if k==0:lamp(p,3.59,10.5,"ffd5a1",1.55,5.)
 if x<0:
  b(x+1.68,3.16,9.697,2.93,.621,.124,"203c41")
  tag("ВОСТОЧНЫЕ ВОРОТА",x+1.68,3.16,9.628,.183,C,PI)
  tag("ПУТЬ   1",x+1.68,3.16,9.77,.23,C)

func bench(x,z,sign_z):
 solid(x,.471,z,3.48,.93,.743)
 for i in 6:b(x,.492,z-.259+i*.101,3.544,.073,.086,WOOD if i%2 else "794b31",2)
 for i in 4:b(x,.698+i*.128,z-.35*sign_z,3.54,.117,.081,WOOD,2)
 for k in [-1,0,1]:
  var a=x+1.55*k
  b(a,.26,z,.077,.48,.48,DARK,3)
  b(a,.051,z,.215,.084,.71,FRAME,3)
  b(a,.8,z-.365*sign_z,.085,.72,.082,FRAME,3)
  if k:
   b(a,.756,z,.094,.084,.69,FRAME,3)
   b(a,.594,z+sign_z*.239,.059,.287,.06,DARK,3)

func case_at(x,z,c):
 solid(x,.28,z,.71,.56,.47,"cases")
 b(x,.28,z,.7,.526,.414,c,2)
 for k in [-1,1]:
  b(x+.201*k,.28,z,.059,.543,.427,BROWN)
  b(x+.086*k,.594,z,.021,.106,.019,COPPER,3)
 b(x,.645,z,.206,.03,.044,DARK)
 b(x-.069,.413,z+.216,.162,.125,.01,PAPER,0,Z*.19)

func landing():
 var x=root.ENTRY.x
 if root.rescue:
  var before=root.get_child_count()
  for side in [-1,1]:
   b(x+side*.77,1.22,14.97,.145,2.44,.68,"eba132",3)
   b(x+side*.77,1.22,14.61,.057,2.25,.04,GLOW,4)
  b(x,1.21,15.38,1.48,2.42,.09,"604531")
  for i in 12:b(x,.1+i*.192,15.32,1.5,.015,.04,"987349")
  b(x,2.48,14.92,1.72,.26,.74,DARK)
  tag("30",x,2.49,14.53,.22,"ffdf99",PI)
  lamp(x,1.91,14.77,"ffba57",3.1,5.4)
  for i in 3:b(x,.026+i*.046,14.23+i*.317,1.48,.06,.317,"dba441" if i==0 else FRAME)
  bake()
  for i in range(before,root.get_child_count()):moving.append(root.get_child(i))
  return
 solid(x,1.34,14.986,1.52,2.68,.54,"board")
 b(x,1.203,15.07,1.425,2.42,.12,DARK)
 for k in [-1,1]:
  b(x+.313*k,1.233,14.981,.579,2.185,.063,"96652e")
  b(x+.304*k,1.647,14.936,.45,.426,.053,GLASS)
  for i in 3:b(x+k*.31,1.511+.135*i,14.896,.47,.029,.045,FRAME)
  b(x+.642*k,1.217,14.906,.089,2.37,.157,"cba45b")
  b(x+.269*k,.781,14.936,.437,.523,.04,BASE)
  pipe(Vector3(x+.531*k,.832,14.83),Vector3(x+.531*k,1.318,14.83),.045,COPPER)
  for j in 9:b(x+.666*k,.28+j*.253,14.811,.09,.133,.036,DARK,0,Z*.47)
 b(x,2.573,14.802,1.99,.329,.367,DARK)
 for k in [-1,1]:
  b(x+k*.914,2.56,14.589,.038,.251,.07,COPPER,3)
 tag("БАЙКАЛ    /    30",x,2.566,14.556,.154,"ffdf99",PI)
 b(x,2.367,14.674,.846,.068,.084,GLOW,4)
 b(x,.063,14.499,1.48,.145,.633,FRAME,3)
 b(x,.133,14.193,1.493,.045,.086,"e4b243")
 lamp(x,2.31,14.19,"ffb65c",1.97,4.14)
 for k in [-1,1]:
  b(x+.75*k,1.417,14.802,.068,.453,.104,GLOW,4)
 for j in 3:
  for k in [-1,1]:
   b(x+k*.185,.035,11.86+j*.63,.459,.011,.077,"d7ba79",0,Y*(k*.616))
 bake()
func balconies():
 # The elevated footbridge is closed, with its platform staircase barricaded.
 for x in [23.,25.27]:
  b(x,6.45,17.4,.202,.366,27.,DARK,3)
  for z in [6.,12.,20.,28.,30.]:
   b(x,3.187,z,.294,6.378,.338,FRAME,3)
   b(x,.327,z,.79,.69,.79,BASE)
   if z<15.:solid(x,2.,z,.8,4.,.8)
   for s in [-1,1]:
    beam(Vector3(x,4.27,z),Vector3(x,6.44,z+1.88*s),.125,.134,DARK,3)
  for j in 17:
   var z=4.5+1.57*j
   b(x,7.36,z,.089,1.56,.078,FRAME,3)
   beam(Vector3(x,6.69,z),Vector3(x,8.059,z+1.57),.048,.053,"74665c",3)
  for y in [6.97,7.65,8.07]:b(x,y,17.3,.102,.069,26.83,FRAME,3)
  b(x,8.154,17.38,.13,.067,26.95,WHITE,1)
  for z in [4.57,15.7,28.]:
   b(x,8.22,z,.084,3.57,.087,FRAME,3)
   b(x,9.87,z,.44,.28,.521,GLOW,4)
 b(24.132,6.662,17.4,2.284,.158,27.,FRAME,3)
 for i in 33:
  var x=24.14+i*.34
  var h=6.548-i*.2
  b(x,h,5.08,.354,.21,2.19,BASE)
  for j in [-1,1]:
   if i%2==0:b(x,h+.624,5.08+j,.053,1.52,.059,FRAME,3)
 for k in [-1,1]:
  beam(Vector3(23.,8.,5.08+k),Vector3(35.1,1.49,5.08+k),.08,.08,FRAME,3)
  b(29.65,.85,5.1+k,11.7,1.7,.12,"493c33",2)
 solid(29.65,1.13,5.1,11.7,2.26,2.18,"barrier")
 for x in [23.91,35.42]:
  for j in 8:b(x,.139+j*.218,5.102,.114,.19,2.18,WOOD,2)
  b(x,1.28,5.1,.138,.42,1.53,RED)
  tag("ЗАКРЫТО",x-.095,1.28,5.1,.19,PAPER,-H)
 for i in 3:
  var x=-19.85+29.964*i
  for s in [8.14,25.9]:
   b(x,4.27,s,.135,8.54,.18,FRAME,3)
   b(x,.23,s,.41,.526,.47,BASE)
   if s<14.:solid(x,1.,s,.41,2.,.47)
  b(x,8.08,17.,.237,.22,18.64,FRAME,3)
  b(x,8.57,17.,.163,.111,18.64,FRAME,3)
  for j in 14:
   var p=8.15+j*1.29
   beam(Vector3(x,8.08,p),Vector3(x,8.54,p+.67),.038,.052,FRAME,3)
   beam(Vector3(x,8.54,p+.67),Vector3(x,8.08,p+1.31),.038,.052,FRAME,3)
  for s in [16.4,18.1,23.]:
   pipe(Vector3(x,7.1,s),Vector3(x,8.11,s),.043,DARK)
   for j in 6:roundel(Vector3(x,7.41+j*.095,s),.14,.033,"637783")
 for s in [16.4,18.1,23.]:
  for i in 16:
   var a=Vector3(-19.85+3.7455*i,7.131-.48*absf(sin(i*PI/8.)),s)
   var end=Vector3(-19.85+3.7455*(i+1),7.131-.48*absf(sin((i+1)*PI/8.)),s)
   pipe(a,end,.028,DARK)
 bake()

func station():
 # One continuous indoor space behind the arched entrance.
 solid(0,-.52,-5.24,21.,1.04,11.61)
 solid(0,3.,-10.43,21.,6.,.41)
 b(0,3.22,-10.43,21.,6.46,.41,"b39c76")
 for s in [-1,1]:
  b(s*10.51,3.22,-5.04,.486,6.42,10.43,WALL)
  solid(s*10.51,3.,-5.,.53,6.,10.4)
  b(5.96*s,3.26,-.234,8.94,6.52,.514,WALL)
  solid(s*6.,3.,.042,8.94,6.,.55)
  for h in [.16,.38,.63,.95,1.18,4.82,5.01,5.28,6.18,6.44]:
   b(s*5.96,h,.052,8.92,.105 if h>1. else .163,.117,BASE if h<1. else C)
  for j in 3:
   var x=(3.083+2.848*j)*s
   window(x,.096,1.766,2.616,j==1 and (s<0 or not root.rescue),1)
   window(x,-.55,1.73,2.55,j==1,-1)
   pillar(x+1.398*s,.192)
  wing(s)
  bake()
  pillar(1.655*s,.261)
  pillar(10.211*s,.257)
 b(0,5.18,-.171,3.08,2.66,.541,WALL)
 b(0,3.279,-.21,3.1,1.49,.427,GREEN)
 b(0,3.031,.066,2.994,1.03,.099,GLASS)
 arch(Vector3(0,3.129,.136),1.376,.168,C)
 for j in range(-4,5):
  var a=j*PI/10.
  beam(Vector3(0,3.15,.225),Vector3(1.329*sin(a),3.15+1.329*cos(a),.225),.033,.061,COPPER,3)
 b(0,2.889,.168,3.071,.41,.174,GREEN)
 tag("ЗАЛ ОЖИДАНИЯ",0,2.913,.276,.239)
 b(0,2.639,.14,3.095,.098,.173,COPPER,3)
 b(0,5.549,.549,9.62,.956,.232,C)
 for j in [-1,1]:
  b(0,5.551+j*.467,.665,9.786,.076,.094,"ab8761")
  b(0,5.552+j*.541,.479,9.948,.081,.48,C)
 var nameplate=tag("К А Р Ы М С К А Я",0,5.552,.69,.879,"a52a1c")
 nameplate.outline_size=0
 nameplate.font_size=152
 nameplate.pixel_size=.877/152.
 for s in [-1,1]:
  for j in 2:
   var x=s*(1.413+j*.112)
   b(x,1.32,-.085,.137,2.67,.66,WOOD,2)
   b(x,1.32,.259,.095,2.61,.043,COPPER,3)
  b(1.435*s,1.278,-.959,.095,2.542,1.15,GREEN,2)
  solid(1.427*s,1.22,-.946,.14,2.44,1.29)
  b(s*1.372,1.536,-.937,.061,1.224,.88,GLASS)
  pipe(Vector3(s*1.29,.87,-1.34),Vector3(s*1.29,1.31,-1.34),.043,COPPER)
  b(s*2.02,2.336,.633,.212,.44,.227,GLOW,4)
  b(s*2.02,2.626,.621,.325,.143,.352,DARK)
  b(s*2.02,2.084,.618,.243,.088,.249,DARK)
  b(s*2.02,2.265,.323,.064,.061,.512,DARK)
  lamp(2.04*s,2.312,.943,"ffc174",2.05,4.87)
  lamp(s*6.86,3.161,1.339,"ffb067",1.77,5.2)
  # Projecting raking cornices on the broad gable.
  for j in 3:
   beam(Vector3(0,9.547+.108*j,.165),Vector3(10.962*s,6.571+.108*j,.165),.177,.45+j*.235,C if j!=2 else WHITE)
  for j in 20:
   var x=s*(.25+j*.52)
   b(x,6.341,.273,.221,.196,.38,C)
 for j in 56:
  var x=-10.706+.389*j
  var h=3.12-absf(x)*.278
  b(x,6.482+h*.5,-.211,.395,h,.52,WALL)
 b(0,6.329,-5.08,21.56,.29,10.42,C)
 for s in [-1,1]:
  b(s*5.542,8.238,-5.031,11.59,.188,11.24,GREEN,0,Z*(-s*.266))
  b(s*5.542,8.36,-5.031,11.58,.116,11.33,WHITE,1,Z*(-s*.266))
 b(0,6.46,.177,21.697,.195,.44,C)
 b(0,6.786,.135,22.07,.145,.549,C)
 clock_face(Vector3(0,7.969,.181),.808,1.)
 lamp(0,5.498,2.087,"ffdfa3",2.84,8.)
 for j in [-1,1]:
  b(3.83*j,6.206,.941,.721,.112,.158,GLOW,4)
  for k in [-1,1]:b(j*3.83+.303*k,6.16,.659,.04,.05,.737,DARK)
 # A second, smaller clock above the exit on the inside.
 clock_face(Vector3(0,4.02,-.606),.61,-1.)
 b(0,2.99,-.615,2.352,.381,.097,GREEN)
 tag("ВЫХОД   К   ПОЕЗДАМ",0,2.99,-.677,.147,C,PI)
 bake()

func arch(p,r,width,c):
 for j in 26:
  var a=j*PI/26.
  var t=a+PI/26.
  beam(p+r*Vector3(cos(a),sin(a),0),p+r*Vector3(cos(t),sin(t),0),width,.192,c)

func window(x,z,w,h,lit,side):
 var base=1.086
 var center=base+h
 var r=w*.5
 var paint=GLASS if not lit else "c59660"
 var tint=5 if lit else 0
 b(x,base+h*.5,z,w,h,.082,paint,tint)
 for j in 16:
  var a=(j-7.5)*w/16.
  var height=sqrt(r*r-a*a)
  b(x+a,center+height*.5,z,w/16.+.019,height,.082,paint,tint)
 for s in [-1,1]:
  b(x+s*(r+.062),base+h*.5,z+.02*side,.143,h,.215,C)
  b(x+s*(r+.055),center,z+.049*side,.318,.188,.31,C)
  b(x+s*(r-.04),base+h*.5,z+.067*side,.077,h,.068,GREEN)
 arch(Vector3(x,center,z+.06*side),r+.028,.169,C)
 for j in range(1,8):
  var a=j*PI/8.
  beam(Vector3(x,center,z+.064*side),Vector3(x+.941*r*cos(a),center+.941*r*sin(a),z+.066*side),.034,.058,BROWN,2)
 b(x,center,z+.071*side,w,.124,.094,BROWN,2)
 for j in [-1,0,1]:
  b(x+j*w*.254,base+h*.5,z+.077*side,.055,h,.073,BROWN,2)
 for j in 4:b(x,base+.43+j*.612,z+.066*side,w,.041,.092,GREEN,2)
 if not lit:
  for j in 3:
   b(x,base+.212+j*.326,z+.166*side,w+.32,.227,.098,WOOD if j else BROWN,2,Z*(.047*sin(x+j*1.93)))
  b(x,base+.478,z+.259*side,w+.098,.094,.084,FRAME,3,Z*.344)
 b(x,base-.067,z,w+.482,.166,.478,C)
 if side==1:b(x,base+.06,z+.182,w+.404,.094,.232,WHITE,1)
 b(x,center+r+.067,z+.095*side,.202,.301,.311,C)

func pillar(x,z):
 b(x,3.147,z,.365,6.31,.452,C)
 b(x,.485,z,.579,.97,.56,BASE)
 for y in [1.01,1.187,4.871,5.124,5.96,6.11,6.218]:
  b(x,y,z,.553,.107,.564,C)
 for i in 3:b(x+.096*(i-1),3.06,z+.23,.034,3.42,.041,BASE)

func wing(side):
 var x=side*25.55
 b(x,2.609,-6.12,30.284,5.296,10.619,WALL)
 solid(x,2.58,-.566,30.284,5.164,1.089)
 b(x,.446,-.606,30.262,.898,.391,BASE)
 for h in [.883,1.04,4.921,5.11]:
  b(x,h,-.622,30.49,.101,.379,C)
 for i in 9:
  var xx=side*(12.622+3.173*i)
  window(xx,-.706,1.623,2.398,i in [1,5,6],1)
  b(xx+1.566*side,2.61,-.613,.227,5.12,.39,C)
  if i%3==0:
   pipe(Vector3(xx+1.622*side,.3,-.365),Vector3(xx+1.622*side,5.22,-.365),.142,FRAME)
   lamp(xx,2.815,.32,"edbe82",1.48,4.53)
 b(x,6.082,-3.02,30.547,.237,6.2,GREEN,0,X*.254)
 for i in 44:b(side*(10.652+.69*i),6.224,-3.02,.034,.054,6.134,FRAME,3,X*.254)
 b(x,5.414,-.114,30.68,.176,.413,GREEN)
 b(x,5.522,-.114,30.69,.105,.479,WHITE,1)
 for j in 4:b(side*(13.+7.02*j),5.381,-1.527,3.153,.125,1.589,WHITE,1,X*.254)

func clock_face(p,r,sgn):
 var angle=H*sgn
 roundel(p,r*2.22,.171,DARK,3,X*angle)
 roundel(p+Z*.119*sgn,r*2.083,.112,COPPER,3,X*angle)
 roundel(p+Z*.187*sgn,r*1.947,.074,C,0,X*angle)
 for i in 60:
  var a=i*TAU/60.
  var q=p+Vector3(.854*r*sin(a),.854*r*cos(a),.237*sgn)
  piece(q,Vector3(.032 if i%5==0 else .015,r*(.157 if i%5==0 else .079),.031),DARK,Z*-a)
 var material=StandardMaterial3D.new()
 material.albedo_color=Color(DARK)
 for i in 2:
  var arm=Node3D.new()
  root.add_child(arm)
  arm.position=p+Z*(.248+.024*i)*sgn
  var length=r*(.552 if i==0 else .794)
  g.mesh(arm,Y*length*.44,Vector3(.069-.023*i,length*1.12,.021),material)
  hands.append([arm,sgn*(1./12. if i==0 else 1.)])
 roundel(p+Z*.29*sgn,.091,.022,RED,0,X*angle)
func hall():
 # Aged parquet with stone runners in the public hall.
 for i in 26:
  for j in 17:
   var x=-10.+i*.8
   var z=-.324-j*.604
   var col=["6b5645","594638","624934"][(i*3+j*11+i*j)%3]
   var center=absf(x)<2.79
   b(x,.0,z,.79,.023,.598,"977e60" if center and (i+j)%2==0 else FLOOR if center else col,0 if center else 2)
 b(0,.026,-1.542,2.61,.043,2.606,"584338")
 for j in 24:b(0,.052,-.357-j*.102,2.5,.015,.029,DARK)
 for s in [-1,1]:
  var x=s*10.212
  b(x,.802,-5.24,.177,1.66,10.36,GREEN,2)
  b(x-s*.031,1.73,-5.24,.231,.142,10.36,WOOD,2)
  for j in 23:b(x-s*.09,.84,-.64-j*.416,.061,1.48,.04,COPPER,3)
  for j in 5:b(x-s*.042,3.126,-1.322-j*2.081,.149,2.699,.294,C)
  for i in 3:
   var z=-1.52-3.57*i
   b(x-s*.252,3.64,z,.201,.496,.28,GLOW,4)
   b(x-s*.275,3.952,z,.31,.141,.373,COPPER,3)
   lamp(x-s*.754,3.29,z,"fcbb76",1.3,4.99)
  b(x-s*.106,5.86,-5.24,.178,.237,10.36,C)
  for i in 3:
   var a=s*(3.073+2.848*i)
   b(a,.513,-.676,2.134,.904,.233,GREEN)
   for j in 14:
    b(a-.915+j*.141,.568,-.862,.117,.791,.204,"83745d",3)
   for h in [.228,.927]:pipe(Vector3(a-1.11,h,-.951),Vector3(a+1.11,h,-.951),.081,COPPER)
  for j in 5:
   var p=Vector3(s*(1.9+j*1.791),6.088,-5.28)
   piece(p,Vector3(.171,.15,9.71),C)
  bake()
 # Slatted seats leave a clear line from the entrance to the ticket windows.
 bench(-6.26,-3.39,1)
 bench(-6.26,-6.29,-1)
 bench(6.26,-3.39,1)
 bench(6.26,-6.29,-1)
 case_at(-8.476,-3.76,"6c3e30")
 case_at(4.171,-3.69,"4f4938")
 case_at(4.193,-4.21,"60402e")
 for i in 3:
  var x=(i-1)*3.409
  b(x,1.436,-9.897,3.372,2.925,.485,WOOD,2)
  b(x,1.768,-9.613,2.96,1.792,.13,GREEN)
  b(x,1.664,-9.537,1.662,1.408,.107,"121b1c")
  for j in 12:
   var h=.839 if j in [4,5,6,7] else 1.324
   b(x-.777+j*.142,2.335-h*.5,-9.449,.027,h,.028,COPPER,3)
  for j in 4:b(x,1.469+j*.22,-9.442,1.631,.026,.034,COPPER,3)
  for s in [-1,1]:
   b(x+s*1.563,1.359,-9.519,.094,2.693,.233,"7a5034",2)
   b(x+s*.979,1.716,-9.433,.103,1.404,.197,WOOD,2)
   b(x+s*1.258,.424,-9.607,.193,.821,.095,BROWN,2)
  b(x,.974,-9.297,3.392,.098,.827,"825839",2)
  b(x,1.013,-8.891,3.41,.03,.063,COPPER,3)
  b(x,2.574,-9.466,1.947,.319,.082,DARK)
  tag("КАССА   "+str(i+1),x,2.594,-9.413,.193)
  if i!=1:
   for j in 5:b(x,1.226+j*.218,-9.393,1.735,.19,.068,WOOD,2,Z*(.13 if j%2 else -.05))
   b(x,1.69,-9.309,1.37,.266,.035,RED)
   tag("ЗАКРЫТО",x,1.695,-9.28,.134)
  else:
   b(x,1.96,-9.572,1.481,.752,.164,PAPER,5)
   for j in 4:b(-.719+j*.072,1.045+j*.018,-9.244,.241,.015,.291,PAPER,0,Y*(j*.12))
   b(.281,1.041,-9.143,.316,.012,.291,"e9cca0",0,Y*.19)
   for j in 5:b(.292,1.049,-9.193+j*.023,.182,.005,.009,BASE)
   b(.268,1.059,-9.079,.126,.017,.024,RED,0,Y*.867)
   lamp(0.,2.16,-8.497,"ffd58b",1.36,3.293)
  solid(x,1.32,-9.421,3.386,2.64,1.119,"ticket" if i==1 else "notice")
 b(0,2.845,-9.512,10.4,.172,.427,WOOD,2)
 b(0,2.974,-9.637,10.331,.092,.417,COPPER,3)
 b(0,4.191,-10.045,9.481,2.166,.239,DARK)
 b(0,5.311,-10.032,9.603,.102,.291,COPPER,3)
 tag("О Т П Р А В Л Е Н И Е",0,4.992,-9.911,.29)
 for j in 3:
  b(0,4.69-j*.436,-9.896,9.223,.022,.045,COPPER,3)
  tag(["АС–001      ВЛАДИВОСТОК         1 ПУТЬ          ПОСАДКА","    322         БОРЗЯ                           —                   ОТМЕНЁН","    070         ЧИТА II                        —                   ОТМЕНЁН"][j],0,4.48-j*.436,-9.859,.252,"ffcc76" if j==0 else "ac9780")
 solid(0,4.191,-9.914,9.481,2.166,.23,"times")
 for s in [-1,1]:
  b(s*7.61,1.644,-10.01,2.63,3.32,.21,GREEN)
  for k in [-1,1]:
   b(s*7.61+k*.561,1.54,-9.854,1.023,2.977,.124,WOOD,2)
   b(s*7.61+k*.561,1.934,-9.775,.841,1.395,.068,GLASS)
  for j in 3:b(s*7.61,1.124+j*.236,-9.654,2.58,.173,.059,BROWN,2,Z*.126*j)
  tag("СЛУЖЕБНОЕ",s*7.61,2.828,-9.741,.15)
  solid(s*7.61,1.61,-9.92,2.616,3.203,.65,"notice")
 bake()
 for x in [-5.64,0.,5.64]:
  var c=Vector3(x,4.414,-5.27)
  pipe(c,c+Y*1.89,.056,DARK)
  for y in [0.,.39,1.61]:roundel(c+Y*y,.251,.161,COPPER,3)
  for i in 8:
   var a=TAU*i/8.
   var end=c+Vector3(cos(a),0,sin(a))*.936
   pipe(c,end,.034,COPPER)
   pipe(c+Y*.733,end,.018,DARK)
   roundel(end,.256,.089,COPPER,3)
   piece(end+Y*.164,Vector3(.213,.312,.213),GLOW,Vector3.ZERO,2,8)
   roundel(end+Y*.299,.198,.069,FRAME,3)
  root.lights.append(lamp(x,3.514,-5.2,"ffcb90",4.4,8.412))
 lamp(0,3.99,-7.984,"ffe2a9",2.32,5.38)
 lamp(-6.323,1.884,-2.015,"ffcc8f",1.32,3.71)
 lamp(1.472,2.418,-3.9,"ffce9d",1.43,5.43)
 for x in [-4.6,4.6]:
  b(x,2.716,-8.936,.638,.068,.107,GLOW,4)
  for s in [-1,1]:b(x+.24*s,2.807,-9.207,.035,.049,.808,COPPER,3,X*.264)
  lamp(x,2.393,-8.991,"ffb65c",1.064,3.517)
 bake()

func equipment():
 # A kettle, a radio, a telephone and an information stand.
 var x=7.148
 b(x,.467,-1.338,1.82,.913,.696,WOOD,2)
 b(x,.962,-1.338,1.918,.102,.746,BASE)
 solid(x,.746,-1.338,1.82,1.492,.746,"tea")
 var p=Vector3(x,1.029,-1.366)
 for j in 3:roundel(p+Y*(.064+j*.222),.396,.088,COPPER,3)
 piece(p+Y*.29,Vector3(.541,.477,.541),COPPER,Vector3.ZERO,2,3)
 roundel(p+Y*.611,.172,.224,DARK,3)
 pipe(p+Y*.24+Z*.118,p+Y*.24-Z*.367,.058,COPPER)
 pipe(p+Y*.263-Z*.346,p+Y*.157-Z*.346,.049,COPPER)
 for s in [-1,1]:
  pipe(p+Y*.386+X*.21*s,p+Y*.4+X*.392*s,.049,WOOD)
  roundel(p+X*.641*s+Y*.078-Z*.039,.139,.151,PAPER)
  roundel(p+X*.641*s+Y*.155-Z*.039,.119,.01,BROWN)
  for j in 3:b(x+.693*s,1.049+j*.032,-1.585,.049,.032,.048,C)
 tag("КИПЯТОК",x,.68,-1.707,.119,C,PI)
 lamp(x,1.941,-1.911,"ffad5c",.62,2.186)
 heater=CPUParticles3D.new()
 root.add_child(heater)
 heater.position=p+Y*.717
 heater.amount=36
 heater.lifetime=1.46
 heater.preprocess=1.3
 heater.direction=Vector3(.16,.947,.09)
 heater.spread=19.
 heater.initial_velocity_min=.215
 heater.initial_velocity_max=.427
 heater.gravity=Vector3(.036,.16,0.)
 heater.scale_amount_min=.044
 heater.scale_amount_max=.121
 heater.mesh=g.proto[2]
 heater.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=Color("dfdcd510")
 heater.material_override=mat
 x=-7.
 b(x,.44,-1.406,2.01,.851,.674,BROWN,2)
 b(x,.927,-1.406,2.12,.12,.781,WOOD,2)
 solid(x,.791,-1.406,2.012,1.583,.821,"station_radio")
 b(x,1.21,-1.406,.917,.402,.411,FRAME)
 b(x,1.245,-1.625,.806,.336,.037,GREEN)
 for j in 13:b(x+.098+j*.021,1.247,-1.651,.012,.243,.017,BASE)
 b(x-.141,1.307,-1.657,.27,.112,.027,GLOW,5)
 for j in 3:roundel(Vector3(x-.264+j*.115,1.137,-1.675),.067,.096,DARK,3,X*H)
 pipe(Vector3(x+.26,1.401,-1.407),Vector3(x+.604,2.207,-1.417),.012,COPPER)
 tag("РАДИОУЗЕЛ",x,.679,-1.765,.128,PAPER,PI)
 lamp(x,2.013,-1.939,"ffbc6e",.6,2.2)
 x=-2.73
 b(x,1.42,-.903,.406,.67,.316,RED)
 roundel(Vector3(x,1.39,-1.087),.236,.064,DARK,3,X*H)
 pipe(Vector3(x-.187,1.623,-1.125),Vector3(x+.187,1.623,-1.125),.062,DARK)
 for k in [-1,1]:roundel(Vector3(x+k*.169,1.586,-1.143),.106,.108,DARK,3)
 tag("ТЕЛЕФОН",x,1.957,-1.074,.095,PAPER,PI)
 solid(x,1.412,-1.009,.533,.757,.42,"phone")
 x=2.239
 b(x,1.285,-.742,.41,.682,.303,FRAME,3)
 b(x,1.381,-.915,.133,.29,.075,DARK)
 b(x,1.29,-.959,.163,.161,.08,RED)
 b(x,1.503,-.977,.095,.038,.071,GLOW,4)
 tag("СВЕТ",x,1.831,-.948,.112,GLOW,PI)
 solid(x,1.322,-.86,.531,.824,.439,"breaker")
 for pair in [[-4.744,1.531],[4.744,1.531]]:
  var x1=pair[0]
  b(x1,1.568,1.496,1.794,1.336,.154,GREEN,2)
  for side in [-1,1]:b(x1+side*.744,.73,1.469,.094,1.45,.126,BROWN,2)
  solid(x1,1.122,1.467,1.794,2.244,.24,"times" if x1<0 else "notice")
  if x1<0:
   tag("РАСПИСАНИЕ",x1,2.019,1.594,.149)
   for i in 3:tag(["АС–001     1   ПОСАДКА","322          —   ОТМЕНЁН","070          —   ОТМЕНЁН"][i],x1,1.702-i*.252,1.596,.105,"ffd891")
  else:
   tag("ОБЪЯВЛЕНИЯ",x1,2.02,1.594,.144)
   for j in 7:
    var middle=Vector3(x1-.649+.22*j,1.534+.076*sin(j*9.),1.586+j*.006)
    piece(middle,Vector3(.341,.51,.015),PAPER if j%3 else "996452",Z*(.136*sin(j)))
    for i in 8:piece(middle+Vector3(0,.139-.043*i,.012),Vector3(.218,.014,.006),BASE)
 bake()

func roofline():
 # Service buildings outside the playable railings.
 for i in 18:
  var x=-33.+5.75*i
  var h=rng.randf_range(3.,11.)
  b(x,h*.5,34.,5.68,h,7.,["404956","4e5256","383f46"][i%3])
  for j in 4:
   b(x+(j-1.5)*1.21,h-1.49,30.455,.673,1.091,.082,GLOW,5 if i%3==0 else 0)
 for i in 3:
  var p=Vector3(5.+i*8.,6.719,43.)
  pipe(p-Y*8.,p+Y*10.,.953,BASE)
  for j in 4:roundel(p+Y*(6.+j),.998,.533,RED if j%2 else C)
  roundel(p+Y*10.17,.304,.245,GLOW,6)
 for x in [-25.,30.]:
  for k in 6:
   var p=Vector3(x+.47*k,0,1.423+sin(k*27.))
   piece(p+Y*.478,Vector3(.76,.966,.823),BROWN,Y*k*.54,0,2)
   for j in [-1,1]:piece(p+Y*(.482+j*.284),Vector3(.797,.066,.857),FRAME,Y*k*.54,0,3)
  solid(x+1.1,.5,1.398,3.318,1.,2.38,"cases")
 root.hazard=g.mesh(root,Vector3(-29.71,2.68,9.02),Vector3(.21,.291,.21),mats[6],1)
 root.hazard_lamp=lamp(-29.29,2.494,9.02,"ff4714",.7,4.54)
