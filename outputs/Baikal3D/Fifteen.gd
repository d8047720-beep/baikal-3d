extends RefCounted

var game
var car
var mat
var bin={}
var geo={}
var rng=RandomNumberGenerator.new()
const P="39504c"
const O="25312f"
const S="797671"
const R="8b4637"
const B="b9925b"
const K="1b2122"
const L="bbaf96"
const W="7a5440"
const F="d8cbb1"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const H=PI*.5

func init(g):
 game=g
 rng.seed=175
 mat=ShaderMaterial.new()
 var sh=Shader.new()
 sh.code=FileAccess.get_file_as_string("res://sleeper.gdshader")
 mat.shader=sh
 var im=Image.load_from_file("res://atlas.png")
 im.generate_mipmaps()
 mat.set_shader_parameter("atlas",ImageTexture.create_from_image(im))
 mat.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
 geo["b"]=BoxMesh.new()
 var cyl=CylinderMesh.new()
 cyl.height=1
 cyl.bottom_radius=.5
 cyl.top_radius=.5
 cyl.radial_segments=24
 geo["c"]=cyl
 var sp=SphereMesh.new()
 sp.radius=.5
 sp.height=1
 sp.radial_segments=24
 sp.rings=14
 geo["s"]=sp
 var pin=sp.duplicate()
 pin.radial_segments=9
 pin.rings=5
 geo["pin"]=pin
 var wire=cyl.duplicate()
 wire.radial_segments=9
 geo["wire"]=wire
 return self

func grid(nx,ny,fn):
 var v=PackedVector3Array()
 var uv=PackedVector2Array()
 var ix=PackedInt32Array()
 var norms=PackedVector3Array()
 for j in ny+1:
  for i in nx+1:
   var u=float(i)/nx
   var w=float(j)/ny
   v.append(fn.call(u,w))
   uv.append(Vector2(u,w))
 for j in ny+1:
  for i in nx+1:
   var t=j*(nx+1)+i
   var dx=v[t+int(i<nx)]-v[t-int(i>0)]
   var dy=v[t+(nx+1)*int(j<ny)]-v[t-(nx+1)*int(j>0)]
   var n=dx.cross(dy).normalized()
   norms.append(n if n.length()>.1 else Y)
   if j<ny and i<nx:
    ix.append_array(PackedInt32Array([t,t+nx+1,t+1,t+1,t+nx+1,t+nx+2]))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_NORMAL]=norms
 arr[Mesh.ARRAY_INDEX]=ix
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 return m

func put(key,p,d,c,t,rot=Vector3.ZERO):
 if not bin.has(key):bin[key]=[]
 var col=Color(c).srgb_to_linear()
 col.a=t/32.0
 var basis=rot if rot is Basis else Basis.from_euler(rot)
 bin[key].append([Transform3D(basis.scaled_local(d),p),col])

func bake(parent):
 for key in bin:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=geo[key]
  mm.instance_count=bin[key].size()
  for i in bin[key].size():
   mm.set_instance_transform(i,bin[key][i][0])
   mm.set_instance_color(i,bin[key][i][1])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  if key=="pin" or key=="wire":obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.material_override=mat
  parent.add_child(obj)
 bin.clear()

func blk(p,d,c,t=0,r=Vector3.ZERO):
 put("b",p,d,c,t,r)
func egg(p,d,c,t=5,r=Vector3.ZERO):
 put("pin" if d.length()<.099 else "s",p,d,c,t,r)
func pipe(p,d,c,t=4,r=Vector3.ZERO):
 put("wire" if d.x<.072 else "c",p,d,c,t,r)
func line(a,b,w,c,t=4):
 var v=b-a
 var up=v.normalized()
 var side=up.cross(X if abs(up.x)<.8 else Y).normalized()
 pipe((a+b)*.5,Vector3(w,v.length(),w),c,t,Basis(side,up,side.cross(up)))
func arc(points,w,c,t=4):
 for j in points.size()-1:
  line(points[j],points[j+1],w,c,t)
  if j>0:egg(points[j],Vector3.ONE*w,c,t)
func ring(p,r,w,c,t=4,rot=Vector3.ZERO):
 var key="ring"+str(snappedf(w/r,.01))
 if not geo.has(key):
  var tor=TorusMesh.new()
  tor.inner_radius=1.-w/r*.5
  tor.outer_radius=1.+w/r*.5
  tor.rings=32
  tor.ring_segments=8
  geo[key]=tor
 put(key,p,Vector3.ONE*r,c,t,rot)

func soft(p,d,r,c,t=5,rot=Vector3.ZERO):
 var key="soft"+str(d)+str(r)
 if not geo.has(key):
  var inner=d*.5-Vector3.ONE*r
  var data=ArrayMesh.new()
  var vs=PackedVector3Array()
  var ns=PackedVector3Array()
  var idx=PackedInt32Array()
  for normal in [X,-X,Y,-Y,Z,-Z]:
   var u=normal.cross(Y if abs(normal.y)<.5 else X)
   var v=normal.cross(u)
   for j in 8:
    for i in 8:
     var a=[-1.,-.66,-.33,0.,0.,.33,.66,1.]
     var pos=normal*d*.5+u*(inner.dot(u.abs())*(-1 if i<4 else 1)+r*a[i])+v*(inner.dot(v.abs())*(-1 if j<4 else 1)+r*a[j])
     var core=pos.clamp(-inner,inner)
     var nr=(pos-core).normalized()
     var q=vs.size()
     vs.append(core+nr*r)
     ns.append(nr)
     if i<7 and j<7:idx.append_array(PackedInt32Array([q,q+8,q+1,q+1,q+8,q+9]))
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=vs
  arr[Mesh.ARRAY_NORMAL]=ns
  arr[Mesh.ARRAY_INDEX]=idx
  data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  geo[key]=data
 put(key,p,Vector3.ONE,c,t,rot)

func shell():
 blk(Vector3(0,-.077,0),Vector3(3.35,.143,18),K,3)
 for i in 24:
  var z=-8.625+.75*i
  blk(Vector3(0,-.022,z),Vector3(3.24,.044,.744),"777571",3)
  for side in [-1,1]:
   blk(Vector3(side*.525,.001,z),Vector3(.028,.004,.742),S,4)
   for dz in [-.31,.31]:pipe(Vector3(side*.525,.004,z+dz),Vector3(.016,.004,.016),K)
 if not geo.has("vault"):
  geo.vault=grid(40,1,func(u,v):return Vector3(1.64*cos(u*PI),2.13+.55*sin(u*PI),(v-.5)*18))
 put("vault",Vector3.ZERO,Vector3.ONE,"908d78",0)
 for j in 13:
  var z=-8.98+1.496*j
  for i in 20:
   var a=i*PI/20
   line(Vector3(1.625*cos(a),2.13+.536*sin(a),z),Vector3(1.625*cos(a+PI/20),2.13+.536*sin(a+PI/20),z),.034,"52554e")
 for k in [-1,1]:
  var x=k*1.64
  for j in 6:
   var z=-7.5+j*3
   for y in [.544,1.82]:
    blk(Vector3(x,y,z),Vector3(.1,1.09 if y<1 else .696,2.99),P if y<1 else "938b77")
   for dz in [-1.04,1.04]:blk(Vector3(x,1.28,z+dz),Vector3(.1,.4,.94),P)
   for yy in [1.08,1.47]:
    soft(Vector3(k*1.552,yy,z),Vector3(.084,.088,1.37),.012,O,4)
    for i in 8:pipe(Vector3(k*1.502,yy,z-.59+i*.17),Vector3(.025,.023,.025),S,4,Z*H)
   for dz in [-.6,.6]:
    blk(Vector3(k*1.55,1.28,z+dz),Vector3(.08,.38,.081),O)
   for yy in [.82,1.7]:
    blk(Vector3(k*1.53,yy,z),Vector3(.055,.175,1.58),"91654b",1,Vector3(.043 if yy>1 else -.028,0,0))
    for dz in [-.72,.72]:
     for y in [-.053,.053]:pipe(Vector3(k*1.496,yy+y,z+dz),Vector3(.022,.016,.022),K,4,Z*H)
   soft(Vector3(k*1.49,1.454,z),Vector3(.04,.146,1.26),.013,"494740",3)
   line(Vector3(k*1.46,1.4,z-.13),Vector3(k*1.46,1.4,z+.13),.017,B)
   for dz in [-.54,.54]:
    blk(Vector3(k*1.45,1.52,z+dz),Vector3(.055,.07,.155),S,4)
   for dz in [-1.38,1.38]:
    blk(Vector3(k*1.56,1.05,z+dz),Vector3(.048,2.10,.046),O)
    for i in 8:egg(Vector3(k*1.53,.22+.25*i,z+dz),Vector3(.016,.024,.024),S,4)
   blk(Vector3(k*1.57,.96,z),Vector3(.041,.032,2.98),"994e3a")
   for j2 in 3:
    var px=k*(.92+j2*.116)
    var py=2.49-j2*.034
    line(Vector3(px,py,z-1.5),Vector3(px,py,z+1.5),.051,O if j2!=1 else "8a7050")
    for dz in [-1.12,1.12]:
     pipe(Vector3(px,py,z+dz),Vector3(.079,.067,.079),S,4,X*H)
   if j%2==0:
    for off in [0.,.07]:
     var points=[]
     for i in 15:
      var t=i/14.
      points.append(Vector3(k*.82,2.53-sin(t*PI)*(.14+off),z-1.4+2.8*t))
     arc(points,.018,K)
 for dz in [-8.44,-3.3,3.8,8.4]:
  var p=Vector3(0,2.505,dz)
  soft(p,Vector3(.405,.11,.73),.035,O,4)
  for k in [-1,1]:pipe(p+X*k*.078-Y*.067,Vector3(.066,.61,.066),"b8d2b7",7,X*H)
  for i in 7:line(p+Vector3(-.174,-.108,-.265+i*.088),p+Vector3(.174,-.108,-.265+i*.088),.009,K)
  var l=game.lamp(p-Y*.22,"b8cea9",.49 if abs(dz)>6 else .27,4.7,"grid")
  l.shadow_enabled=abs(dz)<6.
  l.shadow_bias=.046
  l.shadow_normal_bias=.34
  l.omni_attenuation=1.46
 for z in [-8.9,8.9]:
  var k=sign(z)
  for side in [-1,1]:
   soft(Vector3(side*1.12,1.26,z),Vector3(1.06,2.6,.14),.025,P,0)
   game.solid(Vector3(side*1.12,1.24,z),Vector3(1.06,2.55,.14))
   blk(Vector3(side*.6,1.13,z),Vector3(.085,2.26,.215),S,4)
   for y in [.22,.26,1.54]:
    blk(Vector3(side*1.11,y,z),Vector3(.94,.024,.17),L,0)
   var x=side*.784
   line(Vector3(x,.75,z-k*.13),Vector3(x,1.69,z-k*.13),.037,B)
   for y in [.75,1.69]:
    line(Vector3(x,y,z-k*.13),Vector3(x,y,z),.037,B)
  soft(Vector3(0,2.4,z),Vector3(1.32,.42,.18),.038,O,4)
  game.sign3("16   •   К ХВОСТУ" if k<0 else "14   •   К ГОЛОВЕ",Vector3(0,2.38,z-.11*k),.103,0 if k<0 else PI)
 game.door(15)

func beds(z,k,i):
 var x=1.145*k
 var base=Vector3(x,0,z)
 game.solid(base+Y,Vector3(.874,2,2.38),"rest")
 for dz in [-1.22,1.22]:
  var p=base+Z*dz
  soft(p+Y*1.14,Vector3(.86,2.27,.048),.015,P,0)
  line(p-X*k*.432+Y*.05,p-X*k*.432+Y*2.35,.043,"897960")
  for y in [.38,1.43,2.16]:pipe(p-X*k*.432+Y*y,Vector3(.063,.082,.063),B)
  for y in [.63,1.7]:
   for yy in [0,.24]:line(p-X*k*.46+Y*(y+yy),p-X*k*.46+Y*(y+yy)+X*k*.34,.021,S)
 for floor_i in 2:
  var y=.395+floor_i*1.054
  var p=base+Y*y
  var special=(k==1 and i==3 and floor_i==0)
  soft(p,Vector3(.888,.117,2.37),.038,"683832",8)
  soft(p+Y*.108,Vector3(.84,.141,2.31),.057,"bea987")
  soft(p+Y*.155,Vector3(.83,.069,2.305),.032,"d1c2a3")
  var rev=1 if (i+floor_i)%2==1 else -1
  soft(p+Vector3(.04*k,.264,rev*.87),Vector3(.64,.185,.468),.091,"b5ab92",5,X*-.076*rev)
  var key="blanket"+str(k)+str(i)+str(floor_i)
  if not geo.has(key):
   geo[key]=grid(32,57,func(u,v):
    var dx=u-.5
    var a=1.83*(v-.5)-.18*rev
    var dr=maxf(0.,-k*dx-.365)
    var fold=sin(21*a+dx*4)+.47*sin(38*a-12*dx)+sin(14*dx+a*4)
    var bump=.014*fold+.008*cos(36*dx+5*a)+.035*sin(PI*v)
    if special:bump+=.258*exp(-pow((dx-.02)*3.3,2.)-pow((a-.29)*1.44,2.))+.11*exp(-pow(dx*4.,2.)-pow((a+.52)*2.1,2.))
    return Vector3(dx*.905+k*dr*.62+dr*.134*cos(21*a),.236+bump-dr*(1.9+.38*sin(a*7+i)),a+.022*cos(13*dx)+.017*cos(v*9)))
  var cloth=["c9b394","b5c1bf","e9d8bd","d7b29d"][(i+floor_i)%4]
  put(key,p,Vector3.ONE,cloth,2)
  var ledge=p-X*k*.455
  for dz in [-.69,.67]:
   blk(ledge+Z*dz,Vector3(.024,.108,.13),S,4)
   for off in [-.037,.037]:egg(ledge+Z*(dz+off)-X*k*.016,Vector3(.019,.026,.026),K,4)
  if floor_i==1:
   var a=ledge+Z*rev*.2
   arc([a,a+Y*.366,a+Y*.402+Z*rev*.038,a+Y*.402+Z*rev*.86,a+Y*.366+Z*rev*.898,a+Z*rev*.898],.028,S)
   for d in [.12,.76]:line(a+Z*rev*d,a+Y*.4+Z*rev*d,.018,S)
   if (i+k)%3==0:
    var key2="wash"+str(k)
    if not geo.has(key2):geo[key2]=grid(16,18,func(u,v):return Vector3(-k*(.04+sin(u*18.)*.016+v*.028),.399-v*.64+.018*sin(u*8.),(u-.5)*.39))
    put(key2,a+Z*rev*.48,Vector3.ONE,"ddd3b7",2)
  if special:
   var q=p+Vector3(-.116,.366,.788)
   egg(q,Vector3(.218,.194,.275),"ad7a5a",9,Vector3(-.2,.3,.2))
   egg(q+Vector3(.025,.051,.041),Vector3(.252,.183,.263),"312620",5)
   for strand in 13:
    egg(q+Vector3(-.09+strand*.015,.015+.045*cos(strand*.39),.104),Vector3(.063,.091,.091),"3b2b21",5)
   egg(q+Vector3(-.074,-.005,-.002),Vector3(.062,.029,.012),"36291d",5,X*.2)
   egg(q+Vector3(-.104,-.027,-.03),Vector3(.038,.042,.032),"bd866d",9)
   egg(q+Vector3(-.008,-.064,-.196),Vector3(.34,.176,.279),"4c433b",5)
   egg(q+Vector3(-.163,-.071,-.201),Vector3(.132,.12,.143),"524139",5)
   soft(q+Vector3(-.147,-.058,-.12),Vector3(.109,.07,.159),.034,"aa795b",9)
 var shelf=base+Y*2.122
 soft(shelf,Vector3(.76,.044,2.37),.013,W,1)
 for j in 2:
  var p=base+Vector3(.012,.178 if j==0 else 2.296,(-.54 if j==0 else .44)+.15*sin(i*3.))
  var leather=["593e2c","424438","484137","62452d"][(i+j)%4]
  soft(p,Vector3(.54,.278,.925),.069,leather,8)
  for dz in [-.283,.283]:
   soft(p+Z*dz,Vector3(.563,.293,.059),.026,"2e2119",8)
   blk(p+Z*dz-X*.286*k,Vector3(.012,.08,.063),B,4)
  arc([p-X*.278*k-Z*.09,p-X*.33*k-Z*.08,p-X*.33*k+Z*.08,p-X*.278*k+Z*.09],.023,leather)
  if j==1:
   for b in 2:
    soft(p+Vector3(0,b*.123-.068,-1.03),Vector3(.51,.122,.44),.055,["bcb097","524237"][b])
 for dz in [-.8,-.4,.4,.8]:
  line(base+Vector3(-k*.36,.02,dz),base+Vector3(-k*.36,.38,dz),.048,S)
 var boot=base+Vector3(-k*.4,0,.76)
 if i%2==1:
  for d in [0,.2]:
   var bp=boot+Z*d
   soft(bp+Y*.073,Vector3(.314,.132,.155),.055,"3d3128",8)
   soft(bp+Y*.024,Vector3(.333,.038,.16),.017,K,3)
   pipe(bp+Y*.167+X*k*.062,Vector3(.158,.193,.146),"4d4031",8)
   pipe(bp+Y*.266+X*k*.062,Vector3(.133,.01,.119),K,5)
   for n in 3:line(bp+Vector3(-k*.057,.113+n*.018,-.043),bp+Vector3(-k*.057,.113+n*.018,.043),.009,"baa67c")

func tea_table():
 var p=Vector3(-1.082,.783,1.5)
 game.solid(p-Y*.354,Vector3(.941,.798,1.032),"tea")
 soft(p,Vector3(.981,.081,1.064),.037,"746451",4)
 soft(p+Y*.026,Vector3(.974,.056,1.061),.024,"a68a67",1)
 for d in [-1,1]:
  var a=p+Z*.51*d
  line(a+X*.39-Y*.036,p-Y*.692+Z*d*.157,.047,S)
  pipe(a-Z*.21*d-Y*.41,Vector3(.085,.708,.085),K)
  var b=Vector3(-1.103,.42,1.5+d*.966)
  soft(b-Y*.21,Vector3(.821,.414,.498),.021,O,0)
  soft(b,Vector3(.907,.167,.576),.062,"713b30",8)
  soft(b+Vector3(0,.29,d*.254),Vector3(.899,.76,.119),.051,"743e32",8,X*d*.063)
  for f in [-1,1]:
   var q=b+X*.43*f
   arc([q+Y*.08+Z*d*.177,q+Y*.638+Z*d*.214,q+Y*.685+Z*d*.245,q+Y*.686+Z*d*.31,q+Y*.505+Z*d*.33],.027,S)
  for j in 6:egg(b+Vector3(-.34+.134*j,.489,d*.204),Vector3(.024,.024,.013),WOOD_DARK,8)
  game.solid(b,Vector3(.905,.97,.56),"seat" if d>0 else "sanka")
 var l=Vector3(-1.235,1.865,1.56)
 line(l+Y*.218,l+Y*.49,.026,K)
 line(l+Y*.49,l+Y*.49-X*.36,.033,K)
 for i in 4:pipe(l+Y*(.174+i*.021),Vector3(.083,.017,.083),B)
 if not geo.has("lamp"):
  geo.lamp=grid(40,12,func(u,v):
   var r=.048+.134*pow(v,1.89)
   return Vector3(cos(u*TAU)*r,.175*(1-v),sin(u*TAU)*r))
 put("lamp",l,Vector3.ONE,"56624f",0)
 ring(l,.183,.012,B)
 egg(l+Y*.013,Vector3(.074,.118,.074),"ffb66d",6)
 pipe(l+Y*.015,Vector3(.31,.006,.31),"ffcc90",6)
 var fill=game.lamp(Vector3(-.745,1.436,1.203),"a5c1df",.36,1.64,"sky")
 var light=game.lamp(l-Y*.092,"ffbc76",.45,1.83,"tea")
 light.shadow_enabled=true
 light.shadow_bias=.046
 light.shadow_normal_bias=.37
 light.omni_attenuation=1.5
 game.solid(l+Y*.059,Vector3(.33,.209,.33),"lamp")
 var m=Vector3(-.86,.915,1.69)
 var mug=game.solid(m,Vector3(.177,.159,.16),"cup")
 mug.name="Mug"
 var paper=p+Vector3(.036,.058,-.083)
 soft(paper,Vector3(.28,.008,.201),.003,"d5bea1",5,Y*.123)
 for i in 7:
  var z=-.066+.018*i
  blk(paper+Vector3(.123*z,.0047,z),Vector3(.17+.023*sin(i),.0008,.0028),"60523e",5,Y*.123)
 line(paper+Vector3(-.04,.01,.135),paper+Vector3(.134,.01,.077),.009,R)
 game.solid(paper,Vector3(.296,.023,.214),"letter")
 var tin=Vector3(-1.351,.903,1.739)
 pipe(tin,Vector3(.166,.126,.166),"9d7646",4)
 for f in [-1,1]:ring(tin+Y*f*.061,.084,.013,B)
 pipe(tin+Y*.069,Vector3(.164,.013,.164),S)
 egg(tin+Y*.083,Vector3(.036,.024,.036),B,4)
 game.solid(tin,Vector3(.162,.16,.17),"sugar")
 for i in 4:
  var q=Vector3(-1.343,.865+i*.053,1.114)
  soft(q,Vector3(.307,.054,.173),.007,[R,K,P,W][i],8)
  blk(q+X*.008,Vector3(.304,.039,.159),L,5)
 game.sign3("15   •   БАЙКАЛ",Vector3(-1.548,1.981,1.975),.058,H)
 game.solid(Vector3(-1.5,1.271,1.5),Vector3(.04,.31,1.18),"frost")
 game.solid(Vector3(-.966,1.126,.716),Vector3(.54,.861,.46),"sanka")
const WOOD_DARK="432a1f"

func make_mug(parent):
 pipe(Y*-.009,Vector3(.108,.138,.108),"9b682d",11)
 pipe(Y*.06,Vector3(.103,.002,.103),"4b1703",11)
 for y in [-.073,-.063,-.048,-.008,.007,.063]:
  ring(Y*y,.056 if y<.03 else .054,.004,"c19c60" if y<.03 else "d3d9d4")
 pipe(-Y*.034,Vector3(.111,.077,.111),"654328")
 for j in 28:
  var a=TAU*j/28
  var vec=Vector3(sin(a),0,cos(a))
  var pt=vec*.055
  line(pt-Y*.047,pt-Y*.012,.003,B)
  egg(pt+Y*.002,Vector3(.007,.01,.007),"c49650",4)
 for j in 8:
  var a=TAU*j/8
  var q=Vector3(sin(a),0,cos(a))*.057
  egg(q-Y*.03,Vector3(.029,.033,.004),"be975a",4,Y*a)
  egg(q*1.04-Y*.03,Vector3(.017,.02,.004),"533b2a",4,Y*a)
 arc([Vector3(.052,.026,0),Vector3(.089,.035,0),Vector3(.102,.026,0),Vector3(.1,-.027,0),Vector3(.084,-.046,0),Vector3(.053,-.046,0)],.008,B)
 line(Vector3(-.031,.057,-.019),Vector3(-.079,.145,-.013),.004,S)
 egg(Vector3(-.079,.145,-.013),Vector3(.009,.029,.012),S,4,Z*.47)
 bake(parent)
 vapour(parent)

func build(g):
 car=g.root
 rng.seed=175
 game.solid(Vector3(0,-.12,0),Vector3(3.4,.24,18))
 for side in [-1,1]:game.solid(Vector3(1.65*side,1.32,0),Vector3(.13,2.7,18))
 shell()
 bake(car)
 for i in 6:
  for k in [-1,1]:
   if i==3 and k==-1:tea_table()
   else:beds(-7.5+i*3,k,i)
  if i%2==1:bake(car)
 closet()
 personal()
 bake(car)
 hatch()
 character()
 glass()
 make_mug(car.get_node("Mug"))
 refresh()
func refresh():
 if is_instance_valid(car) and car.has_meta("glass"):car.get_meta("glass").set_shader_parameter("night",1. if game.power else .003)
 mat.set_shader_parameter("on",1. if game.power else 0.)
 mat.set_shader_parameter("tea",1. if game.tea and game.power else 0.)
func coat_segment(a,b,r,c):
 var direction=(b-a).normalized()
 var side=direction.cross(X).normalized()
 egg((a+b)*.5,Vector3(r,(b-a).length()+.069,r*.98),c,5,Basis(side,direction,side.cross(direction)))

func character():
 var skin="c1977f"
 var dark="633e30"
 var jacket="364843"
 var cap="ac592e"
 var scarf="584d40"
 var hair="32251e"
 var mid=Vector3(-.994,0,.588)
 for k in [-1,1]:
  var knee=mid+Vector3(k*.157,.541,.474)
  coat_segment(mid+Vector3(k*.122,.555,0),knee,.198,"363633")
  coat_segment(knee,mid+Vector3(k*.17,.108,.381),.162,"373732")
  soft(mid+Vector3(k*.168,.104,.428),Vector3(.171,.211,.326),.071,"40362d",8)
  soft(mid+Vector3(k*.168,.043,.435),Vector3(.182,.063,.355),.028,K,3)
 soft(mid+Vector3(0,.841,.022),Vector3(.494,.621,.364),.153,jacket,5,X*.158)
 egg(mid+Vector3(.0,.787,.083),Vector3(.512,.456,.366),jacket,5)
 for j in 8:
  var h=.657+.058*j
  var d=.236+.014*sin(j*.46)
  line(mid+Vector3(-.02,h,d),mid+Vector3(-.02,h+.06,d),.028,O)
  egg(mid+Vector3(-.014,h,.011+d),Vector3(.019,.019,.012),B,4)
 for k in [-1,1]:
  var a=mid+Vector3(.226*k,1.034,.095)
  var elbow=mid+Vector3(.286*k,.932,.411)
  var wrist=mid+Vector3(.103*k,.934,.692)
  var hand=mid+Vector3(.061*k,.923,.753)
  egg(a,Vector3(.212,.214,.23),jacket)
  coat_segment(a,elbow,.226,jacket)
  coat_segment(elbow,wrist,.189,"30413e")
  egg(elbow,Vector3(.201,.194,.218),jacket)
  var u=(wrist-elbow).normalized()
  var sa=u.cross(Y).normalized()
  var basis=Basis(sa,u,sa.cross(u))
  for j in 5:
   pipe(wrist-u*.015*j,Vector3(.116+j*.004,.019,.124+j*.004),"5a5043" if j%2==0 else "423b32",5,basis)
  for j in 3:
   var ctr=wrist-u*(.09+.034*j)
   egg(ctr,Vector3(.178,.072,.169),jacket,5,basis)
  var v=(elbow-a).normalized()
  var va=v.cross(Y).normalized()
  pipe(a+v*.143,Vector3(.222,.043,.225),L if k<0 else R,5,Basis(va,v,va.cross(v)))
  soft(mid+Vector3(.135*k,.985,.217),Vector3(.164,.038,.033),.009,L if k<0 else R,5,Y*k*.17)
  egg(hand,Vector3(.119,.101,.149),skin,9,Y*(-k*.49))
  for j in 4:
   var pt=mid+Vector3(.002*k,.887+.02*j,.815+.012*sin(j)+.009*k)
   var end=pt+Vector3(-k*(.048+.009*sin(j)),.008,.002)
   arc([hand+Vector3(-k*.012,j*.019-.029,.038),pt,end],.022,"bf8c70",9)
  egg(hand+Vector3(-k*.047,.044,.027),Vector3(.042,.039,.096),"cd9274",9,Y*(-k*.93))
 for j in 6:
  var q=mid+Vector3(0,1.091+j*.022,.121)
  egg(q,Vector3(.337-j*.012,.091,.314-j*.008),scarf if j%2==0 else "4a4031",5,Vector3(.23,.05,.077*cos(j)))
 var face=Node3D.new()
 car.add_child(face)
 face.name="Sanka"
 face.position=mid+Vector3(.017,1.303,.193)
 face.rotation=Vector3(.31,.22,-.056)
 bake(car)
 var rings=[[-.146,.035,.043,.066],[-.13,.061,.071,.047],[-.092,.083,.086,.03],[-.051,.095,.102,.017],[-.024,.103,.112,.009],[.007,.102,.107,.005],[.032,.104,.115,.008],[.074,.108,.116,.001],[.117,.089,.092,0.],[.141,.03,.044,0.]]
 if not geo.has("face"):
  geo.face=grid(48,36,func(u,v):
   var a=TAU*u
   var y=v*9
   var j=mini(8,floori(y))
   var f=y-j
   var r=rings[j]
   var b=rings[j+1]
   var xx=lerpf(r[1],b[1],f)*cos(a)
   var zz=lerpf(r[3],b[3],f)-sin(a)*lerpf(r[2],b[2],f)
   var yy=lerpf(r[0],b[0],f)
   if zz>.052:zz+=.011*exp(-pow((abs(xx)-.05)*28,2)-pow((yy+.035)*48,2))
   return Vector3(xx,yy,zz))
 put("face",Vector3.ZERO,Vector3.ONE,skin,9)
 egg(Vector3(0,.027,-.058),Vector3(.238,.259,.202),hair)
 for k in [-1,1]:
  egg(Vector3(k*.103,-.015,.009),Vector3(.038,.076,.048),skin,9)
  egg(Vector3(k*.115,-.016,.018),Vector3(.019,.049,.028),"995842",9)
  for j in 7:
   egg(Vector3(k*(.088+j*.003),.027-j*.009,.046-j*.007),Vector3(.034,.091,.054),hair,5,Vector3(.13,0,.23*k))
  var eye=Vector3(.044*k,.002,.111)
  egg(eye,Vector3(.058,.024,.016),"946049",9,Y*k*.36)
  egg(eye+Z*.005,Vector3(.04,.012,.014),"ae9381",9,Y*k*.36)
  egg(eye+Z*.011-X*k*.003,Vector3(.013,.011,.007),"31241d",9)
  egg(eye+Z*.014-X*k*.002+Y*.003,Vector3.ONE*.003,"e1d7bc",5)
  var lash=[]
  var brow=[]
  for j in 7:
   var t=j/6.
   var a=.019+.052*t
   lash.append(Vector3(k*a,.004+.004*sin(t*PI)+.002*t,.123-.029*t*t-.006*t))
   brow.append(Vector3(k*(.014+.067*t),.021+.011*sin(PI*t)-.003*t,.125-.036*t*t))
  arc(lash,.0038,"432b21",9)
  arc(brow,.011,hair,5)
  egg(Vector3(k*.013,-.044,.129),Vector3(.018,.014,.017),"b8775c",9)
  egg(Vector3(k*.012,-.048,.137),Vector3(.01,.004,.006),dark,9)
  for j in 16:
   var xx=.035+rng.randf()*.042
   egg(Vector3(k*xx,-.032-rng.randf()*.023,.125-xx*xx*5.1),Vector3(.0025,.002,.0027),"885744",9)
 egg(Vector3(0,-.016,.127),Vector3(.025,.076,.032),"be8369",9,X*-.29)
 egg(Vector3(0,-.04,.141),Vector3(.024,.02,.018),"cd9072",9)
 egg(Vector3(0,-.082,.114),Vector3(.052,.01,.011),"aa6e5c",9)
 arc([Vector3(-.029,-.076,.109),Vector3(-.011,-.074,.118),Vector3(.004,-.076,.119),Vector3(.024,-.073,.112)],.0045,dark,9)
 for j in 17:
  var x=-.098+j*.012
  egg(Vector3(x,.063+sin(j*3.1)*.008,.116-x*x*6),Vector3(.025,.051+.033*abs(cos(j)),.035),hair,5,Vector3(.14,0,-.5))
 egg(Vector3(0,.129,-.034),Vector3(.302,.236,.319),cap)
 egg(Vector3(-.028,.187,-.065),Vector3(.227,.143,.216),"9a4123")
 for i in 64:
  var u=TAU*i/64
  var a=Vector3(.144*cos(u),.075+.013*sin(u),.153*sin(u)-.011)
  var b=Vector3(.14*cos(u),.138+.015*sin(u),.154*sin(u)-.017)
  line(a,b,.017,cap if i%2 else "92381d",5)
  egg(a,Vector3.ONE*.016,cap)
  arc([b,Vector3(.132*cos(u),.179,.143*sin(u)-.033),Vector3(.093*cos(u)-.011,.218,.101*sin(u)-.054),Vector3(.038*cos(u)-.024,.246,.04*sin(u)-.063)],.012,"a34422",5)
 bake(face)
func glass():
 var shader=Shader.new()
 shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform float night=1.;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float h(float f){return fract(sin(f*771.23)*451.74);}
float trees(vec2 u,float seed){
 float id=floor(u.x);
 float height=.72+.64*h(seed+id);
 float d=(u.y+.1)/height;
 float width=.60*max(0.,1.-d)*(.53+.47*fract(8.*d));
 return 1.-smoothstep(width-.025,width+.025,abs(fract(u.x)-.5)+.055*h(seed+id+floor(u.y*60.)));
}
void fragment(){
 vec3 ray=normalize(p-CAMERA_POSITION_WORLD);
 vec2 uv=vec2(ray.z*3.+p.z*.4,ray.y*.81+.42);
 vec3 c=mix(vec3(.29,.44,.55),vec3(.069,.14,.23),uv.y);
 for(int i=1;i<=4;i++){
  float f=float(i);
  vec2 q=vec2(uv.x*(6.-f)+TIME*(.19+f*f*.094),uv.y*(1.9-.23*f));
  float d=trees(q,f*156.);
  c=mix(c,vec3(.13,.25,.36)*(1.08-f*.23),d*.9);
 }
 float frost=texture(pat,UV*vec2(2.,.45)).r;
 float rim=length(pow(abs(UV-.5)*vec2(2.,2.85),vec2(3.)));
 float grain=texture(pat,UV*vec2(9.,2.)).r;
 float ice=smoothstep(.86,1.32,rim+frost*.84+grain*.56);
 c=mix(c,vec3(.19,.35,.55)*(.12+grain),ice);
 float flakes=smoothstep(.81,.93,texture(pat,vec2(UV.x*2.+TIME*.9,UV.y*1.6-TIME*.2)).r);
 ALBEDO=(c*.53+flakes*.13)*night;
}
"""
 var m=ShaderMaterial.new()
 m.shader=shader
 m.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
 for k in [-1,1]:
  for j in 6:
   var g=MeshInstance3D.new()
   g.mesh=QuadMesh.new()
   g.mesh.size=Vector2(1.19,.41)
   g.rotation.y=-k*H
   g.position=Vector3(k*1.587,1.28,-7.5+j*3)
   g.material_override=m
   g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   car.add_child(g)
 car.set_meta("glass",m)
func personal():
 for side in [-1,1]:
  for j in 6:
   var z=-7.5+3*j
   if j==3 and side==-1:continue
   var end=z+1.232
   var a=Vector3(side*.812,1.836,end)
   for k in 2:
    var hh=a+X*k*side*.17
    arc([hh,hh+Z*.069,hh+Z*.078+Y*.045],.016,B)
    egg(hh+Z*.078+Y*.045,Vector3.ONE*.021,B,4)
   if (j+side)%3==0:
    for k in 6:
     var h=a+Vector3(k*side*.036,-.289,.085+.014*cos(k*4))
     soft(h,Vector3(.048,.64+.117*cos(k*5),.041),.019,"623d33" if j==2 else "646052",5,X*-.033)
     for b in 2:blk(h+Vector3(0,-.191+b*.041,.023),Vector3(.047,.021,.009),L,5)
   var seatno=(5-j)*4+(1 if side==-1 else 3)
   for j2 in 2:
    var q=Vector3(side*.678,.40+j2*1.056,z+.84)
    soft(q,Vector3(.013,.083,.132),.006,"c2ad86",4)
    game.sign3("%02d"%(seatno+j2),q-X*side*.012,.053,-side*H)
   if j%2==0:
    var r=Vector3(side*.688,.98,z+.67)
    for k in [-1,1]:
     line(r+Z*.34*k,r+Z*.34*k+Y*.16,.011,B)
    for b in 4:
     line(r+Y*.05*b+Z*.34,r+Y*.05*b-Z*.34,.006,S)
    for b in 11:
     var q=r+Z*(-.33+b*.066)
     line(q,q+Y*.153,.005,S)
    for b in 2:
     var q=r+Z*(b-.5)*.24+Y*.14+X*side*.038
     soft(q,Vector3(.033,.26,.193),.009,"a29a75" if b else "5e5346",5,X*(.18 if b else -.18))
 for side in [-1,1]:
  for j in 6:
   var z=-7.5+3*j
   if side==-1 and j==3:continue
   var pt=Vector3(side*.782,1.524,z+.476)
   soft(pt,Vector3(.112,.044,.252),.021,"504536",4)
   soft(pt-Y*.027,Vector3(.087,.029,.206),.012,"8e7351",4)
   if (j==3 and side==1) or (j==1 and side==-1):
    game.lamp(pt-Y*.096,"e3b985",.21,1.51,"grid")
    soft(pt-Y*.036,Vector3(.065,.022,.149),.01,"a2855b",7)
   var q=Vector3(side*.717,1.976,z-.875)
   for nr in 3:
    var rr=q+Y*(.063*nr)
    arc([rr,rr+X*(-side*.044),rr+X*(-side*.044)+Z*.286,rr+Z*.286],.009,"857968")
   for nr in 2:
    var rr=q+Z*(.061+.127*nr)+Y*.067
    soft(rr,Vector3(.043,.21,.115),.012,"7f4936" if nr else "948a67",5,X*(.18 if nr else -.12))
  for z in [-6.,0.,6.]:
   var p=Vector3(side*.816,2.184,z)
   arc([p,p-Y*.099,p+X*.141*side-Y*.244,p+X*.252*side-Y*.179,p+X*.31*side],.025,O)
 for i in 4:
  var q=Vector3(-1.548,1.986,.889+i*.17)
  blk(q,Vector3(.009,.186,.151),F,5,X*.047*(i-2))
  blk(q+X*.006,Vector3(.006,.141,.129),"675442",3)
  for b in 4:
   blk(q+Vector3(.01,-.046+b*.016,-.007),Vector3(.004,.003,.082),L,5)
  egg(q+X*.011+Y*.078,Vector3(.024,.021,.022),R,4)
 for z in [1.32,-1.47,4.59]:
  var q=Vector3(.57,.118,z+.728)
  soft(q,Vector3(.312,.214,.522),.087,"4f5142",5)
  for d in [-.159,.159]:
   soft(q+Z*d,Vector3(.318,.226,.041),.019,"302c20",8)
   blk(q+Z*d-X*.161,Vector3(.013,.063,.043),B,4)
  arc([q+Y*.1-Z*.062,q+Y*.168-Z*.053,q+Y*.168+Z*.053,q+Y*.1+Z*.062],.017,K)

func hatch():
 for n in [14,15]:
  if not game.doors.has(n):continue
  var b=game.doors[n]
  if b.has_meta("trimmed"):continue
  b.set_meta("trimmed",true)
  for o in b.get_children():
   if o is MeshInstance3D or o is Label3D:o.hide()
  if n==15:
   for side in [-1,1]:
    soft(Vector3(side*.426,0,0),Vector3(.313,2.17,.076),.014,P,0)
   blk(Vector3(0,-.55,0),Vector3(.54,1.07,.076),P)
   blk(Vector3(0,.895,0),Vector3(.54,.38,.076),P)
  else:soft(Vector3.ZERO,Vector3(1.165,2.17,.076),.032,P,0)
  for k in [-1,1]:
   var q=Vector3(0,.348,.052*k)
   if n==15:
    for side in [-1,1]:
     soft(q+X*side*.293,Vector3(.058,.83,.064),.011,K,4)
     soft(q+Y*side*.385,Vector3(.57,.066,.064),.01,K,4)
     line(q+Vector3(side*.199,-.37,.02*k),q+Vector3(side*.199,.37,.02*k),.019,S)
   else:
    soft(q,Vector3(.64,.829,.049),.024,K,4)
    soft(q+Z*k*.017,Vector3(.57,.765,.038),.018,"252e31",3)
   for j in [-1,1]:
    for y in [-.36,0.,.36]:egg(q+Vector3(j*.291,y,k*.029),Vector3(.016,.016,.009),S,4)
   var plate=Vector3(-.408,-.096,.045*k)
   soft(plate,Vector3(.085,.254,.021),.009,S,4)
   arc([plate,plate+Z*.081*k,plate+Z*.091*k+X*.164],.034,B)
   for y in [-.761,-.71,-.659]:blk(Vector3(0,y,k*.043),Vector3(.68,.021,.012),K,4)
   var stripe=Vector3(0,.911,.043*k)
   soft(stripe,Vector3(.291,.121,.012),.005,"b9b08b",4)
   var num=Label3D.new()
   num.position=stripe+Z*k*.012
   num.rotation.y=0 if k==1 else PI
   num.text="%02d"%(n+1 if k==1 else n)
   num.modulate=Color("22231e")
   num.font_size=64
   num.pixel_size=.0015
   num.outline_size=0
   b.add_child(num)
  bake(b)
  if n==15:
   game.breach=preload("res://Breach.gd").new()
   b.add_child(game.breach)
   game.breach.build(self)

func vapour(par):
 var sh=Shader.new()
 sh.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D pat:repeat_enable;
uniform float time_offset;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(0.,1.,0.,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
 float t=TIME*.49+time_offset;
 float n=texture(pat,vec2(UV.x*.38,UV.y*.38+t*.26)).r;
 float path=UV.x-.5+.13*sin(t*4.+UV.y*5.)+.25*(n-.5);
 float a=exp(-path*path*25.)*smoothstep(.0,.44,UV.y)*smoothstep(0.,.14,1.-UV.y);
 ALBEDO=vec3(.69,.75,.73);
 ALPHA=a*smoothstep(.33,.86,n)*.24;
}
"""
 for j in 2:
  var sm=ShaderMaterial.new()
  sm.shader=sh
  sm.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
  sm.set_shader_parameter("time_offset",j*.59)
  var o=MeshInstance3D.new()
  o.mesh=QuadMesh.new()
  o.mesh.size=Vector2(.16,.244)
  o.material_override=sm
  o.position=Vector3(-.019+.026*j,.183,0)
  o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  par.add_child(o)

func closet():
 for side in [-1,1]:
  for j in [1,2,4,5]:
   var z=-7.5+3*j
   var q=Vector3(.636*side,2.135,z)
   line(q-Z*1.14,q+Z*1.14,.017,B)
   var extent=.37+(.94 if (j==4 and side==1) else .0)
   var key="cloth"+str(j)+str(side)
   if not geo.has(key):
    geo[key]=grid(42,25,func(u,v):
     var w=extent*u
     var a=u*TAU*(6 if extent<.7 else 11)
     return Vector3(-side*(.015+.044*sin(a+v*1.37)+.016*sin(2*a-v)+.027*v),-.018-v*(.884+.012*sin(a)+.03*sin(u*9)),1.12-w-.062*v*sin(PI*u)))
   put(key,q,Vector3.ONE,"7d6759" if j%2==0 else "69635f",5)
   for i in 7:ring(q+Z*(1.12-extent*i/6.),.022,.005,B,4,X*H)
 var p=Vector3(-1.165,1.86,-.21)
 for s in [-1,1]:
  var shoulder=p+X*.165*s
  coat_segment(shoulder,shoulder+Vector3(.09*s,-.37,.032),.156,"443e33")
  coat_segment(shoulder+Vector3(.09*s,-.37,.032),shoulder+Vector3(.055*s,-.659,.08),.124,"3f3a31")
 soft(p-Y*.369,Vector3(.426,.793,.172),.074,"756c59",5)
 for side in [-1,1]:
  soft(p+Vector3(.124*side,-.58,.089),Vector3(.147,.164,.03),.013,"786957",5)
  soft(p+Vector3(.124*side,-.50,.11),Vector3(.153,.033,.016),.007,"9a8869",5)
 egg(p,Vector3(.381,.182,.205),"74604c")
 for i in 6:
  egg(p+Z*.091-Y*(.128+.104*i),Vector3(.021,.021,.013),B,4)
 for j in 6:
  var q=Vector3(1.524,1.865,-6.8+j*2.7)
  line(q-Y*.27,q+Y*.23,.03,S)
 var q=Vector3(-1.332,.862,1.395)
 for i in 3:
  var p0=q+Y*i*.017
  soft(p0,Vector3(.126,.018,.116),.008,"a27341",5,Y*(.13*i))
  for j in 4:egg(p0+Vector3(-.038+.026*j,.009,.022),Vector3(.007,.003,.008),WOOD_DARK,5)
