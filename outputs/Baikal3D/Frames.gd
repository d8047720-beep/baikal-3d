extends RefCounted
# Structural frames are batched per carriage. Sliding door trim uses door space.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BLACK="171c20"
const IRON="333b40"
const STEEL="505859"
const OXIDE="8c382a"
const EDGE="79746a"
var g
var material

func init(game):
 g=game
 material=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code=FileAccess.get_file_as_string("res://plate.gdshader")
 material.shader=shader
 material.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
 return self

func slab(p,d,c=IRON,r=Vector3.ZERO):
 g.box(p,d,c,0,r)

func pin(p,axis):
 g.box(p,Vector3(.034,.024,.034),EDGE,1,axis)
 g.box(p,Vector3(.021,.036,.021),BLACK,1,axis)

func beam(a,b,w,depth,c):
 slab((a+b)*.5,Vector3(w,a.distance_to(b),depth),c,Z*atan2(a.x-b.x,b.y-a.y))

func frame(z):
 # Layered steel web, flange and splice plates under the old roof.
 for side in [-1,1]:
  var a=Vector3(side*1.485,2.025,z)
  var b=Vector3(side*.947,2.402,z)
  var c=Vector3(0,2.535,z)
  for line in [[a,b],[b,c]]:
   beam(line[0],line[1],.143,.144,IRON)
   beam(line[0]-Y*.075,line[1]-Y*.075,.031,.208,STEEL)
  for f in [-1,1]:
   var p=b+Z*.083*f
   slab(p,Vector3(.284,.184,.023),STEEL,Z*(-side*.31))
   for j in [-1,1]:pin(p+Vector3(.103*j,-side*j*.032,f*.017),X*PI*.5)
  slab(a-Y*1.004,Vector3(.123,2.11,.16),BLACK)
  slab(a-X*side*.063-Y*1.003,Vector3(.024,2.13,.215),IRON)
  for h in [.22,1.08,1.96]:
   var p=Vector3(side*1.397,h,z)
   slab(p,Vector3(.04,.278,.235),STEEL)
   for dz in [-.084,.084]:
    for y in [-.099,.099]:pin(p+Vector3(-side*.026,y,dz),Z*PI*.5)
  marks(Vector3(side*1.374,1.96,z),true)
 slab(Vector3(0,2.521,z),Vector3(.314,.191,.188),BLACK)
 for f in [-1,1]:
  for x in [-.114,.114]:pin(Vector3(x,2.51,z+f*.102),X*PI*.5)

func marks(p,lateral):
 for j in [-1,0,1]:
  if lateral:slab(p+Y*j*.054,Vector3(.009,.029,.156),OXIDE,X*.53)
  else:slab(p+Y*j*.063,Vector3(.154,.036,.009),OXIDE,Z*.54)

func shutter(n,k,j):
 var z=-7.5+j*3.
 var tea=n==15 and k==-1 and j==3
 var cabin=n==0 and j==5
 var shut=n in [6,7,11,12,19,20,23,24,25,29] or (j+n+(1 if k==1 else 0))%4==0
 var p=Vector3(k*1.499,1.281,z)
 # A fixed margin around the tea glass leaves the scripted visitor visible.
 for s in [-1,1]:
  var edge=p+Z*.568*s
  slab(edge,Vector3(.124,.549,.134),BLACK)
  slab(edge-X*.058*k,Vector3(.038,.54,.088),STEEL)
  for y in [-.205,.205]:pin(edge+Vector3(-.083*k,y,0),Z*PI*.5)
  slab(p+Y*.213*s,Vector3(.106,.092,1.138),IRON)
  for dz in [-.41,-.24,.24,.41]:
   pin(p+Vector3(-k*.061,.213*s,dz),Z*PI*.5)
 if tea:
  for end in [-1,1]:
   var q=Vector3(k*1.471,1.68,z+end*.757)
   slab(q,Vector3(.09,.845,.114),IRON)
   slab(q-X*k*.049,Vector3(.018,.726,.061),STEEL)
   for y in [-.349,-.106,.102,.35]:pin(q+Vector3(-k*.071,y,0),Z*PI*.5)
   slab(q+Y*.172,Vector3(.133,.215,.219),STEEL)
   marks(q+Vector3(-.072*k,.172,0),true)
  slab(Vector3(k*1.51,2.114,z),Vector3(.1,.121,1.65),IRON)
  for s in [-1,1]:
   slab(p+Z*s*.437,Vector3(.04,.366,.022),STEEL)
  return
 for row in [-2,-1,0,1,2]:
  if not shut and (row==0 or (row==1 and cabin)):continue
  var q=p+Y*row*.079
  slab(q,Vector3(.043,.079,1.046),IRON if row%2 else BLACK,Z*k*.29)
  slab(q-X*.031*k-Y*.029,Vector3(.015,.014,1.036),STEEL)
 for s in [-1,1]:
  slab(p+Vector3(-.055*k,0,.369*s),Vector3(.046,.415,.051),BLACK)
 if shut:
  slab(p-X*.085*k,Vector3(.029,.059,1.01),STEEL,X*.296)
  marks(p-X*.106*k,true)

func bulkhead(k):
 for s in [-1,1]:
  var x=.686*s
  var z=8.752*k
  slab(Vector3(x,1.102,z),Vector3(.167,2.204,.108),IRON)
  slab(Vector3(.608*s,1.102,z),Vector3(.033,2.204,.143),BLACK)
  for y in [.24,1.11,1.96]:
   var p=Vector3(x,y,z-k*.068)
   slab(p,Vector3(.205,.31,.043),STEEL)
   for h in [-.119,.119]:
    for dx in [-.071,.071]:pin(p+Vector3(dx,h,-k*.028),X*PI*.5)
   if y>1.9:marks(p-Z*k*.026,false)
  beam(Vector3(s*.813,.49,z),Vector3(s*1.52,1.98,z),.086,.096,BLACK)
  beam(Vector3(s*.81,1.98,z),Vector3(s*1.52,.49,z),.078,.123,IRON)
  beam(Vector3(s*.685,2.07,z),Vector3(s*1.14,2.53,z),.12,.167,STEEL)
 slab(Vector3(0,2.193,8.75*k),Vector3(1.43,.092,.146),BLACK)
 for j in 9:pin(Vector3((j-4)*.154,2.194,k*8.669),X*PI*.5)

func windshield():
 for s in [-1,1]:
  var x=.78*s
  for i in 3:
   var p=Vector3(x,2.072+.063*i,8.484-.042*i)
   slab(p,Vector3(1.477,.084,.173),IRON if i!=1 else BLACK,-X*.22)
   for k in [-1,1]:
    pin(p+Vector3(.489*k,-.011,-.097),X*PI*.5)
  slab(Vector3(x,1.421,8.482),Vector3(1.499,.147,.219),STEEL,X*.31)
  slab(Vector3(x,1.502,8.443),Vector3(1.497,.028,.226),BLACK)
  for j in 6:
   slab(Vector3(s*1.331,1.546+.085*j,8.45),Vector3(.34,.067,.093),IRON,-X*.39)
  for x2 in [1.525,1.162]:
   slab(Vector3(s*x2,1.802,8.427),Vector3(.077,.804,.205),BLACK)
   for j in 4:pin(Vector3(s*x2,1.546+.158*j,8.313),X*PI*.5)
  beam(Vector3(1.11*s,2.012,8.315),Vector3(1.441*s,1.62,8.315),.088,.106,STEEL)
  marks(Vector3(s*1.339,2.231,8.25),false)
  for j in 3:
   slab(Vector3(s*1.529,1.795+j*.215,7.36),Vector3(.063,.201,1.847),IRON if j!=1 else BLACK)
  for i in [-1,1]:
   slab(Vector3(s*1.47,1.916,7.36+i*.591),Vector3(.073,.86,.084),STEEL)
   for y in [1.61,1.93,2.21]:pin(Vector3(1.425*s,y,7.36+i*.591),Z*PI*.5)
 slab(Vector3(0,1.819,8.398),Vector3(.14,.916,.166),BLACK)
 slab(Vector3(0,1.784,8.309),Vector3(.089,.848,.039),STEEL)
 for j in 6:pin(Vector3(0,1.484+j*.123,8.282),X*PI*.5)

func fit(n):
 for z in [-6.,-3.,0.,3.,6.]:
  frame(z)
  if n==15 or (n!=0 and z in [-6.,6.]):aisle(z)
 for s in [-1,1]:
  for j in 6:shutter(n,s,j)
  if n==0 and s==1:windshield()
  else:bulkhead(s)
 g.flush(material)

func aisle(z):
 for s in [-1,1]:
  var x=s*.706
  g.solid(Vector3(x,1.17,z),Vector3(.158,2.34,.174))
  slab(Vector3(x,1.173,z),Vector3(.101,2.346,.111),BLACK)
  slab(Vector3(x-.053*s,1.17,z),Vector3(.023,2.34,.154),IRON)
  slab(Vector3(x-.068*s,1.15,z),Vector3(.012,1.68,.041),STEEL)
  for h in [.158,1.306,2.159]:
   var p=Vector3(x,h,z)
   slab(p,Vector3(.163,.237,.189),STEEL)
   for dir in [-1,1]:
    for j in [-1,1]:
     pin(p+Vector3(-s*.089,j*.085,dir*.063),Z*PI*.5)
     pin(p+Vector3(s*.056,j*.085,dir*.101),X*PI*.5)
    if h>2.:marks(p+Z*.101*dir,false)
  beam(Vector3(x,2.102,z),Vector3(.353*s,2.426,z),.083,.089,STEEL)
  beam(Vector3(x,2.281,z),Vector3(1.397*s,2.07,z),.073,.108,IRON)
  slab(Vector3(x,2.353,z),Vector3(.253,.126,.159),BLACK)
  for dir in [-1,1]:
   for i in 3:
    slab(Vector3(s*.697,.187+i*.064,z+dir*.102),Vector3(.139,.033,.011),OXIDE,Z*.52)
 slab(Vector3(0,2.405,z),Vector3(1.489,.102,.136),IRON)
 slab(Vector3(0,2.342,z),Vector3(1.424,.019,.17),STEEL)
 for i in range(-2,3):
  for dir in [-1,1]:pin(Vector3(.222*i,2.406,z+dir*.073),X*PI*.5)
 slab(Vector3(0,.01,z),Vector3(1.34,.018,.137),IRON)
 for i in range(-3,4):g.box(Vector3(.176*i,.023,z),Vector3(.022,.008,.022),EDGE,1)
