extends RefCounted
# Platform-facing elevation. X points into the concourse, Z towards the spawn.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const PLASTER="ba985f"
const TRIM="e0d1ad"
const STONE="524844"
const ROOF="7c2822"
const METAL="273139"
const GLASS="151e2b"
const ICE="adbace"
const LAMP="+ffbd6d"
var s
var rnd=RandomNumberGenerator.new()

func b(p,d,c,r=Vector3.ZERO):
 s.box(p,d,c,r)

func beam(a,end,w,c):
 var v=end-a
 b((a+end)*.5,Vector3(w,v.length(),w),c,Quaternion(Y,v.normalized()).get_euler())

func arc(o,r,w,c):
 for j in 16:
  var a=PI*j/16.
  var t=a+PI/16.
  beam(o+r*(Y*sin(a)+Z*cos(a)),o+r*(Y*sin(t)+Z*cos(t)),w,c)

func window(o,r,h,lit,door=false):
 var glass=LAMP if lit else GLASS
 b(o-Y*h*.5,Vector3(.1,h,2.*r),glass)
 b(o+Y*.29,Vector3(.11,.59,2*r),glass)
 b(o+Y*.617-X*.064,Vector3(.28,.155,2*r+.35),TRIM)
 b(o+Y*.746-X*.1,Vector3(.35,.061,2*r+.52),ICE)
 for side in [-1,1]:
  b(o+Z*side*(r+.069)-Y*(h-.55)*.5-X*.05,Vector3(.2,h+.55,.16),TRIM)
  b(o+Z*side*(r+.07),Vector3(.31,.18,.36),TRIM)
  b(o-X*.081+Y*.255+Z*r*.51*side,Vector3(.08,.51,.041),METAL)
 b(o-X*.09+Y*(.55-h)*.5,Vector3(.07,h+.55,.064),METAL)
 b(o-X*.078,Vector3(.08,.091,2*r),METAL)
 b(o+Y*.65-X*.13,Vector3(.24,.31,.23),TRIM)
 if door:
  for side in [-1,1]:
   b(o-X*.093-Y*(h-.51)+Z*side*r*.5,Vector3(.12,.98,r-.05),"513c30")
   b(o-X*.185-Y*(h-1.09)+Z*side*.125,Vector3(.08,.34,.038),"ae8952")
 else:
  b(o-Y*h,Vector3(.48,.16,2*r+.53),TRIM)
  b(o-Y*(h-.099),Vector3(.49,.043,2*r+.55),ICE)
  b(o-X*.085-Y*h*.46,Vector3(.08,.05,2*r),METAL)
  if rnd.randf()<.29:
   for j in 2:b(o-X*.19-Y*(.46+j*.74),Vector3(.07,.22,2*r+.37),"635242",X*(.43-j*.67))

func roof(p,width,length):
 for sign_x in [-1,1]:
  var q=p+X*width*.25*sign_x+Y*width*.109
  b(q,Vector3(width*.556,.21,length),ROOF,Z*(-.412*sign_x))
  b(q+Y*.133,Vector3(width*.53,.068,length-.05),ICE,Z*(-.412*sign_x))
  for j in int(length*1.6):
   b(q+Y*.16+Z*(j*.625-.5*length),Vector3(width*.561,.043,.043),ROOF,Z*(-.412*sign_x))
 b(p+Y*width*.227,Vector3(.22,.19,length+.12),ROOF)

func building():
 for j in 8:
  var z=19.-j*5.
  if j in [2,3,6,7]:continue
  var o=Z*z+X*15.3
  b(o+4.*Y,Vector3(7.6,8.,5.),PLASTER)
  roof(o+8.*Y,8.52,5.02)
  for h in [8.14,8.68]:b(o-X*4.11+Y*h,Vector3(.051,.055,5.),METAL)
  for k in 10:
   var q=o-X*4.11+Z*(.5*k-2.25)+Y*8.41
   b(q,Vector3(.046,.59,.041),METAL)
   for sign_z in [-1,1]:b(q+Z*.244,Vector3(.035,.65,.035),METAL,X*sign_z*.806)
  var wall=o-X*3.8
  for k in [-1,1]:
   var pier=wall+Z*2.35*k
   b(pier+Y*4.-X*.09,Vector3(.21,7.44,.32),TRIM)
   for i in 8:b(pier+Y*(1.66+.39*i)-X*.12,Vector3(.26,.32,.38),"c5b495")
   for y in [1.32,4.78,7.39]:
    b(pier+Y*y-X*.11,Vector3(.49,.27,.54),TRIM)
   window(wall+Z*1.14*k+Y*3.49,.72,1.56,j==5 or j==9)
   window(wall+Z*1.14*k+Y*6.66,.645,1.27,(j+k)%4==0)
  for y in [1.43,4.66,4.87,7.55,7.87]:
   b(wall+Y*y,Vector3(.42,.14,5.01),TRIM)
  b(wall+Y*.78,Vector3(.22,1.23,5.),STONE)
  for i in 12:
   b(wall+Y*7.7+Z*(i*.416-2.27)-X*.14,Vector3(.3,.23,.145),TRIM)
 # Breached entrances, central pavilion and canopy.
 for z in [6.5,-11.]:
  for side in [-1,1]:
   var pillar_base=Vector3(10.78,0,z+side*(4.6 if z>0 else 2.24))
   b(pillar_base+Y*3.42,Vector3(.64,5.,.66),TRIM)
   for y in [1.17,5.59]:b(pillar_base+Y*y,Vector3(.93,.43,.93),STONE)
  var wide=10.4 if z>0 else 5.67
  b(Vector3(13.45,5.94,z),Vector3(8.32,.37,wide),ROOF)
  b(Vector3(13.45,6.17,z),Vector3(8.5,.15,wide),ICE)
  for j in int(wide):
   b(Vector3(10.31,5.44,z+float(j)-wide*.5+.5),Vector3(2.07,.075,.09),METAL,Z*.34)
  var p=Vector3(9.23,5.73,z)
  b(p,Vector3(.19,.81,wide-.37),METAL)
  s.signboard("ЗАЛ ОЖИДАНИЯ" if z>0 else "КАССЫ",p-X*.112,-PI*.5,.405)
  for side in [-1,1]:
   b(Vector3(14.8,3.35,z+side*(3.25 if z>0 else 1.86)),Vector3(.32,5.,2.2),STONE)
   for k in 5:b(Vector3(14.51,2.14+k*.47,z+side*(3.25 if z>0 else 1.86)),Vector3(.12,.31,2.11),"594838",X*rnd.randf_range(-.25,.25))
 street_portico(16.5)
 street_portico(-3.5)
 promenade()
 forecourt()
 tower()
 for z in [12.,-9.83]:
  var p=Vector3(9.93,3.38,z)
  b(p,Vector3(2.46,.68,.12),METAL)
  b(p+X*1.1-Y*1.2,Vector3(.074,2.47,.085),METAL)
  s.signboard("ЧИТА  II",p+Z*.071,0,.354)

func tower():
 # Separate western ticket wing and low glazed link.
 var p=Vector3(12.88,0,-18.)
 for z in [-11.,-14.9]:
  var q=Vector3(14.86,0,z)
  b(q+Y*3.,Vector3(6.,5.65,4.1),STONE)
  b(q+Y*5.96,Vector3(6.6,.15,4.3),ICE)
  for k in 4:
   b(q+Vector3(-3.08,4.51,k-1.5),Vector3(.14,1.62,.92),GLASS)
   b(q+Vector3(-3.16,4.39,k-1.5),Vector3(.12,.078,.91),TRIM)
 b(Vector3(15.15,3.75,-23.),Vector3(8.44,7.5,13.4),"a9977d")
 for y in [1.19,4.66,7.55]:b(Vector3(15.16,y,-23.),Vector3(8.96,.21,13.58),TRIM)
 for j in 13:
  for h in [3.,6.09]:
   b(Vector3(10.89,h,-29.+j),Vector3(.18,1.97,.863),GLASS if j%5 else "+ba8347")
   b(Vector3(10.74,h,-29.+j),Vector3(.12,.074,.873),TRIM)
 b(Vector3(10.2,4.36,-24.12),Vector3(2.08,.32,9.3),METAL)
 s.signboard("КАССЫ",Vector3(9.13,4.35,-24.),-PI*.5,.27)
 var mast=p+X*1.3
 b(mast+Y*7.,Vector3(3.82,14.,3.84),"863d31")
 for i in [-1,1]:
  for j in [-1,1]:
   b(mast+Vector3(i*1.9,6.51,j*1.91),Vector3(.17,13.,.17),"9f7059")
 for h in [8.59,13.85,14.18]:
  b(mast+Y*h,Vector3(4.21,.19,4.26),TRIM)
 b(mast+Y*14.36,Vector3(4.29,.21,4.34),ICE)
 for face in [0.,-PI*.5,PI*.5,PI]:
  var normal=Z.rotated(Y,face)
  var across=X.rotated(Y,face)
  var o=mast+Y*11.59+normal*1.98
  for layer in 3:
   var disk=MeshInstance3D.new()
   disk.mesh=CylinderMesh.new()
   disk.mesh.top_radius=1.51-.093*layer
   disk.mesh.bottom_radius=disk.mesh.top_radius
   disk.mesh.height=.083
   disk.rotation=Vector3(PI*.5,face,0)
   disk.position=o+normal*(.065*layer)
   disk.material_override=s.surface(METAL) if layer!=2 else s.yard.glow("f0daae",.69)
   s.add_child(disk)
  o+=normal*.19
  for i in 12:
   var v=Y*cos(i*PI/6.)+across*sin(i*PI/6.)
   beam(o+.99*v,o+1.23*v,.074,METAL)
  beam(o,o+Y*.61-across*.48,.116,METAL)
  beam(o,o+Y*.27+across*1.05,.072,METAL)
 for i in 8:b(Vector3(10.99,8.42,-27.5+i*1.1),Vector3(.061,1.8,.063),METAL)
 s.signboard("Ч И Т А",Vector3(10.84,8.64,-23.8),-PI*.5,1.91,"ff3b23")

 s.lamp(mast+Z*2.77+Y*9.39,"ff7151",1.45,5.)

func rail():
 for z in [13.,-7.,-30.]:
  for side in [-16.,-3.1]:
   var p=Vector3(side,0,z)
   for dx in [-.25,.25]:
    b(p+X*dx+Y*4.6,Vector3(.099,9.2,.21),METAL)
   for j in 10:beam(p+X*(.24 if j%2 else -.24)+Y*.89*j,p+X*(-.24 if j%2 else .24)+Y*.89*(j+1),.072,METAL)
   b(p+Y*.64,Vector3(.81,1.28,.88),STONE)
  for y in [8.52,9.21]:b(Vector3(-7,y,z),Vector3(18.7,.089,.2),METAL)
  for j in 18:beam(Vector3(j-16,8.52+.69*(j%2),z),Vector3(j-15,9.21-.69*(j%2),z),.073,METAL)
  for x in [-12.,-7.,0.]:
   b(Vector3(x,7.88,z),Vector3(.091,1.24,.091),METAL)
   for k in 5:b(Vector3(x,8.41-k*.109,z),Vector3(.21,.045,.21),TRIM)
 for x in [-12.,-7.,0.]:
  for j in 36:
   var a=Vector3(x,7.25,-42+j*2.)
   beam(a-Y*.38*abs(sin(j*.24)),a+Z*2.-Y*.38*abs(sin((j+1)*.24)),.029,METAL)
  if x==0.:continue
  for side in [-1,1]:b(Vector3(x+side*.76,.19,0),Vector3(.081,.16,86),METAL)
  for i in 82:b(Vector3(x,.12,i-41.),Vector3(2.42,.14,.23),STONE)
 for z in [12.4,-.17,-8.51,-21.]:
  var p=Vector3(10.,1.41,z)
  for i in 5:
   b(p+X*(i*.105-.22),Vector3(.095,.071,2.1),"704632")
   if i<4:b(p+X*.28+Y*(.18+i*.105),Vector3(.074,.093,2.1),"704632")
  for i in [-1,1]:
   b(p+Z*i*.82+Y*.064,Vector3(.12,1.,.092),METAL)
   b(p+Z*i*.82+Y*.22,Vector3(.56,.066,.088),METAL)
  b(p+Y*.12,Vector3(.52,.17,.72),ICE)
 for i in 23:
  var p=Vector3(rnd.randf_range(9.42,10.64),1.12,rnd.randf_range(-18,17))
  b(p,Vector3(.44,.33,.62),"694335" if i%2 else "3e4335",Y*i)
  for k in [-1,1]:b(p+Z.rotated(Y,i)*.188*k,Vector3(.46,.341,.046),METAL,Y*i)
  b(p+Y*.205,Vector3(.05,.085,.19),METAL,Y*i)
 for i in 360:
  var p=Vector3(rnd.randf_range(2.95,9.),.957,rnd.randf_range(-19.,19.))
  b(p,Vector3(.07,.004,.21),"484549" if i%5 else "a09a8e",Y*rnd.randf_range(-.45,.45))

func town():
 for i in 26:
  var x=-42.+(i%9)*11.
  var p=Vector3(x,0,-52.-(i%3)*6.) if i<9 else Vector3(-29.-(i%3)*8. if i<18 else 38.+i%3*8.,0,12.*(i%9)-43.)
  var floors=rnd.randi_range(4,9)
  var h=floors*2.83
  var c=["474954","584945","706861"][i%3]
  b(p+Y*h*.5,Vector3(10,h,9),c)
  b(p+Y*h,Vector3(10.49,.47,9.46),STONE)
  b(p+Y*(h+.26),Vector3(10.47,.16,9.43),ICE)
  b(p+Y*(h+.71),Vector3(3.2,1.41,2.7),c)
  b(p+Y*(h+2.6),Vector3(.074,4.2,.074),METAL)
  for k in 3:b(p+Y*(h+4.-k*.39),Vector3(1.62,.052,.054),METAL)
  var n=Z if i<9 else X if i<18 else -X
  var side=n.cross(Y)
  for level in floors:
   var edge=p+Y*(level*2.83+1.67)+side*5.04
   for k in [-1,1]:
    b(edge+n*2.75,Vector3(.14,1.43,.94) if i<9 else Vector3(.94,1.43,.14),GLASS)
    b(edge-Y*1.32,Vector3(.19,.084,9.12) if i<9 else Vector3(9.12,.084,.19),STONE)
    edge-=side*10.08

  var rot=Vector3.ZERO if i<9 else Y*PI*.5
  for j in floors:
   var o=p+Y*(j*2.83+1.62)+n*(4.54 if i<9 else 5.04)
   for k in 4:
    var q=o+n.cross(Y)*(k-1.5)*2.12
    var lit=rnd.randf()
    b(q,Vector3(1.32,1.53,.1),"+d34a1a" if lit<.075 else "+a78a51" if lit<.17 else GLASS,rot)
    b(q+Y*.02+n*.087,Vector3(.081,1.53,.081),STONE)
    if k==1 or (k==3 and i%2):
     b(q-Y*.72+n*.5,Vector3(1.99,.16,1.13),STONE,rot)
     b(q-Y*.33+n*.98,Vector3(1.97,.81,.11),c,rot)
 # Covered pedestrian overpass in the distance.
 for level in [6.43,8.91]:
  b(Vector3(-5.,level,-31.),Vector3(32.,.32,3.54),METAL)
 b(Vector3(-5.,9.16,-31.),Vector3(32.2,.19,3.76),ICE)
 for i in 16:
  var p=Vector3(-20.+2.*i,7.63,-29.47)
  b(p,Vector3(1.93,2.23,.13),GLASS if i%5 else "+855938")
  b(p-X,Vector3(.13,2.42,.19),STONE)
  b(p+Z*.13,Vector3(2.,.087,.07),METAL)
  b(p+Z*.11,Vector3(.12,2.95,.11),METAL,Z*(.71 if i%2 else -.71))
 for x in [-19.,-3.,10.]:
  b(Vector3(x,3.38,-31.),Vector3(.94,6.74,2.5),STONE)
 for x in [-21.,-15.]:
  var p=Vector3(x,0,-36.)
  for j in 10:b(p+Y*(1.68+3.36*j),Vector3(1.54,3.38,1.54),TRIM if j%2 else ROOF)
  b(p+Y*33.83,Vector3(.24,.24,.24),"+ff2a17")
  s.plume(p+Y*34.,true)

func construct(stage):
 s=stage
 rnd.seed=719
 building()
 rail()
 town()

func street_portico(z):
 var o=Vector3(19.25,0,z)
 b(o+Y*4.,Vector3(1.02,8.,5.46),PLASTER)
 b(o+X*.57+Y*2.39,Vector3(.18,4.78,2.77),GLASS)
 arc(o+X*.63+Y*4.78,1.42,.235,TRIM)
 for j in 18:
  var offset=(j-8.5)/9.
  var h=1.38*sqrt(1.-offset*offset)
  b(o+X*.56+Y*(4.78+h*.5)+Z*1.38*offset,Vector3(.18,h,.16),GLASS)
 for k in [-1,1]:
  for dx in [1.71,2.32]:
   var q=o+Z*k*dx+X*.94
   round_part(q+Y*3.59,.189,5.27,TRIM)
   for y in [1.14,1.43,5.94,6.17]:
    round_part(q+Y*y,.285,.18,TRIM)
   b(q+Y*6.37,Vector3(.61,.24,.63),TRIM)
   for i in 6:
    var angle=TAU*i/6
    b(q+Vector3(.203*cos(angle),6.12,.203*sin(angle)),Vector3(.134,.32,.134),TRIM,X*.21)
 for h in [6.68,7.23,7.95]:b(o+Y*h+X*.53,Vector3(1.87,.22,5.88),TRIM)
 s.signboard("ВОКЗАЛ",o+X*1.51+Y*7.61,PI*.5,.48)
 for j in 5:b(o+X*(2.45-.29*j)+Y*(.1+.179*j),Vector3(.65,.19,5.19),STONE)
 # Shallow domed roofs over the two historic entrances.
 var centre=o-X*3.42+Y*8.01
 round_part(centre,3.54,.72,PLASTER)
 for j in 13:
  var t=j/13.
  round_part(centre+Y*(.49+t*2.42),3.7*sqrt(1.-t*t),.223,ROOF)
 for j in 24:
  var ray=Vector3(cos(j*TAU/24.),0,sin(j*TAU/24.))
  for k in 8:
   var a=k*PI/16.
   var a2=(k+1)*PI/16.
   beam(centre+Y*(.61+2.42*sin(a))+ray*3.73*cos(a),centre+Y*(.61+2.42*sin(a2))+ray*3.73*cos(a2),.084,ICE if j%3 else TRIM)
 round_part(centre+Y*3.11,.36,.51,TRIM)
 round_part(centre+Y*3.84,.041,1.65,METAL)

func round_part(p,r,h,c):
 var part=MeshInstance3D.new()
 part.mesh=CylinderMesh.new()
 part.mesh.radial_segments=24
 part.mesh.top_radius=r
 part.mesh.bottom_radius=r
 part.mesh.height=h
 part.position=p
 part.material_override=s.surface(c)
 s.add_child(part)

func promenade():
 for z in [19.42,14.,8.,1.,-5.,-12.,-19.,-25.]:
  var p=Vector3(9.46,0,z)
  round_part(p+Y*2.53,.066,3.27,METAL)
  round_part(p+Y*1.38,.132,.92,METAL)
  for side in [-1,0,1]:
   var pt=p+Vector3(0,4.49-.48*abs(side),side*.46)
   beam(p+Y*3.49,pt-Y*.14,.065,METAL)
   round_part(pt-Y*.17,.104,.09,METAL)
   var bulb=s.game.mesh(s,pt,Vector3.ONE*.339,s.yard.glow("ffdfaa",1.24) if z!=1. else s.surface("695a54"),2)
   bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if z in [8.,-5.,-19.]:s.lamp(p+Y*4.3,"ffd3a0",.64,4.91)
 for x in [22.,25.]:
  for j in 8:
   b(Vector3(x,.41,j*6.-23.),Vector3(3.,.93,6.),"7f7773")
 var f=Vector3(24.,.96,-1.)
 round_part(f,2.46,.63,STONE)
 round_part(f+Y*.35,2.32,.16,ICE)
 for i in 32:
  var dir=Z.rotated(Y,TAU*i/32.)
  b(f+dir*2.435+Y*.38,Vector3(.472,.23,.17),STONE,Y*TAU*i/32.)
  if i%2:beam(f+dir*.39+Y*1.63,f+dir*1.02+Y*1.57,.097,STONE)
 for k in 6:round_part(f+Y*(1.13+.084*k),.31+.118*k,.088,STONE)
 round_part(f+Y*1.,.28,1.74,STONE)
 round_part(f+Y*1.77,1.13,.23,STONE)
 round_part(f+Y*1.91,1.11,.089,ICE)
 for j in 18:
  var q=Vector3(30.4,0,j*3.-28.)
  b(q+Y*2.51,Vector3(.28,5.22,.28),STONE)
  for i in 5:
   beam(q+Y*(2+i*.56),q+Vector3(.69*sin(i*3.),3.09+i*.79,1.15*cos(i*4.)),.107,STONE)

func forecourt():
 for z in [19.,14.,-1.,-6.]:
  for side in [-1,1]:
   var q=Vector3(19.14,0,z+side*1.21)
   for y in [3.,6.15]:
    var centre=q+Y*y
    b(centre,Vector3(.16,2.25,1.51),GLASS)
    for k in [-1,1]:
     b(centre+Z*k*.826,Vector3(.25,2.52,.164),TRIM)
     b(centre+Y*k*1.18,Vector3(.25,.15,1.99),TRIM)
    b(centre+X*.09,Vector3(.046,2.29,.07),STONE)
    b(centre+X*.095+Y*.34,Vector3(.053,.081,1.58),STONE)
  for level in [1.32,4.57,7.66]:
   b(Vector3(19.12,level,z),Vector3(.47,.16,5.02),TRIM)
 for z in [21.54,11.46,1.54,-8.54]:
  for j in 3:
   var p=Vector3(12.96+j*2.35,0,z)
   for h in [3.1,6.17]:
    b(p+Y*h,Vector3(1.39,2.09,.22),GLASS)
    for side in [-1,1]:
     b(p+Y*h+X*side*.77,Vector3(.17,2.35,.31),TRIM)
     b(p+Y*(h+1.1*side),Vector3(1.82,.17,.29),TRIM)
    b(p+Y*(h+.29),Vector3(1.45,.07,.29),STONE)
    b(p+Y*h,Vector3(.064,2.13,.29),STONE)
  for h in [1.38,4.71,7.72]:
   b(Vector3(15.28,h,z),Vector3(7.84,.22,.35),TRIM)
 for z in [16.5,-3.5]:
  var p=Vector3(20.,3.,z)
  for i in [-1,1]:
   b(p+Z*i*.679,Vector3(.1,3.8,1.28),"3a2f26")
   b(p+Z*i*.679+Y*.29+X*.07,Vector3(.049,2.53,1.08),"+915c30")
   for k in 3:b(p+Z*i*.679+Y*(.86*k-.62)+X*.131,Vector3(.052,.073,1.08),METAL)
   b(p+Z*i*.167+X*.18-Y*.43,Vector3(.059,.54,.04),"956635")
  s.lamp(p+X*2.+Y*.44,"ffbb65",2.4,6.5)
  for i in [-1,1]:
   var q=Vector3(22.84,0,z+i*3.13)
   round_part(q+Y*2.3,.063,3.,METAL)
   round_part(q+Y*1.32,.154,.84,STONE)
   s.game.mesh(s,q+Y*3.98,Vector3.ONE*.46,s.yard.glow("ffdea2",1.),2)
 for i in 22:
  var p=Vector3(19.39,0,-29.+i*.584)
  for h in [2.67,5.93]:
   b(p+Y*h,Vector3(.058,2.24,.496),GLASS if i%7 else "+b75c22")
 for i in 22:
  var p=Vector3(26.76,1.,-26.+i*2.7)
  b(p,Vector3(.27,.53,2.65),STONE)
  b(p+Y*.31,Vector3(.3,.15,2.66),ICE)
 s.lamp(Vector3(23.,5.4,6.1),"a1bde4",2.8,14.)
