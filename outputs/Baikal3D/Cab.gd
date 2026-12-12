extends Node3D
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK="191f21"
const FRAME="364440"
const EDGE="91724b"
const RUST="65382b"
var g
var needles=[]
var track=[]
var clock=0.
var lamps=[]
var snow

func block(p,size,c,k=0,r=Vector3.ZERO):
 g.box(p,size,c,k,r)

func rod(a,b,width,c):
 var direction=(b-a).normalized()
 block((a+b)*.5,Vector3(width,a.distance_to(b),width),c,1,Quaternion(Y,direction).get_euler())

func light_color(c,energy):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 m.emission_enabled=true
 m.emission=Color(c)
 m.emission_energy_multiplier=energy
 lamps.append([m,energy])
 return m

func gauge(x,r,i):
 var p=Vector3(x,1.165,7.805)
 var rot=X*PI/2.
 for spec in [[.0,1.19,EDGE],[-.016,1.12,DARK],[-.025,1.02,"192325"]]:
  block(p+Z*spec[0],Vector3(2*r*spec[1],.035,2*r*spec[1]),spec[2],1,rot)
 var dial=g.mesh(self,p-Z*.05,Vector3(r*1.92,.014,r*1.92),light_color("bdb67c" if i!=2 else "bad496",.47),1)
 dial.rotation=rot
 for j in 33:
  var a=lerpf(-2.2,2.2,j/32.)
  var axis=Vector3(sin(a),cos(a),0)
  rod(p+axis*r*.91-Z*.061,p+axis*r*(.68 if j%4==0 else .81)-Z*.061,.005 if j%4==0 else .003,RUST if j>26 else DARK)
 var pin=Node3D.new()
 add_child(pin)
 pin.position=p-Z*.068
 needles.append(pin)
 g.mesh(pin,Y*r*.33,Vector3(.007,r*.93,.006),g.paint("742312"))
 block(p-Z*.079,Vector3(.024,.024,.016),EDGE,2)
 g.sign3(["БАР","А","КМ/Ч","В","БАР"][i],p-Y*r*.39-Z*.069,.014,PI)

func build(game):
 g=game
 name="Cab"
 g.root.add_child(self)
 # Front wall with two protected panes.
 g.solid(Vector3(0,1.35,8.85),Vector3(3.35,2.7,.15))
 for part in [[.65,1.30],[2.43,.44]]:
  block(Vector3(0,part[0],8.75),Vector3(3.34,part[1],.25),FRAME)
 for x in [-1.56,0.,1.56]:
  block(Vector3(x,1.76,8.69),Vector3(.118,1.16,.22),DARK)
  block(Vector3(x,1.76,8.569),Vector3(.061,1.14,.033),EDGE)
  for i in 7:block(Vector3(x,1.31+i*.144,8.538),Vector3.ONE*.027,DARK,2)
 for y in [1.32,2.21]:
  block(Vector3(0,y,8.64),Vector3(3.14,.084,.162),DARK)
 for s in [-1,1]:
  var x=.78*s
  block(Vector3(x,2.22,8.47),Vector3(1.16,.28,.046),DARK,0,X*.17)
  rod(Vector3(1.44*s,1.39,8.54),Vector3(.93*s,2.19,8.54),.021,DARK)
  rod(Vector3(1.34*s,1.51,8.515),Vector3(1.02*s,2.06,8.515),.048,DARK)
  for j in 4:
   rod(Vector3(1.41*s,2.25,8.43-j*.069),Vector3(1.41*s,2.25,4.14-j*.069),.043,DARK if j!=2 else EDGE)
 # Dashboard.
 g.solid(Vector3(0,.604,8.1),Vector3(3.16,1.20,1.21),"instruments")
 block(Vector3(0,.47,8.01),Vector3(3.15,.94,1.14),FRAME)
 block(Vector3(0,.945,7.986),Vector3(3.16,.078,1.24),"70513a")
 block(Vector3(0,.943,7.361),Vector3(3.16,.038,.03),EDGE)
 block(Vector3(0,1.17,8.025),Vector3(2.81,.427,.43),DARK)
 block(Vector3(0,1.39,8.),Vector3(2.93,.038,.496),EDGE)
 for j in 5:gauge((j-2)*.318,.153 if j==2 else .11,j)
 for x in [-1.14,-.38,.38,1.14]:
  block(Vector3(x,.51,7.423),Vector3(.727,.712,.047),DARK)
  block(Vector3(x,.51,7.392),Vector3(.681,.677,.046),FRAME)
  for k in 8:block(Vector3(x,.32+.051*k,7.359),Vector3(.437,.023,.039),DARK)
  for side in [-1,1]:
   for yy in [.23,.79]:block(Vector3(x+side*.291,yy,7.353),Vector3.ONE*.029,EDGE,2)
 for i in 13:
  var p=Vector3(-.171+.089*i,1.,7.573)
  block(p,Vector3(.061,.026,.061),EDGE,1)
  rod(p,p+Y*.062+Z*(.026 if i%3 else -.02),.013,DARK)
  block(p+Y*.066+Z*(.026 if i%3 else -.02),Vector3(.027,.043,.027),RUST if i%3 else DARK,2)
 for i in 2:
  var p=Vector3(-.47-.165*i,.997,7.615)
  block(p,Vector3(.145,.213,.273),EDGE,1,Z*PI*.5)
  block(p+Y*.012,Vector3(.084,.22,.28),DARK,1,Z*PI*.5)
  var tip=p+Y*.287-Z*(.093 if i else -.059)
  rod(p,tip,.028,EDGE)
  block(tip,Vector3.ONE*.082,"872b1e" if i else DARK,2)
 for i in 2:
  for j in 3:
   var p=Vector3(1.13+j*.105,1.11+.105*i,7.785)
   block(p,Vector3(.08,.069,.082),EDGE)
   g.mesh(self,p-Z*.051,Vector3(.061,.052,.022),light_color("e38935" if (j+i)%2 else "68b38a",1.24),2)
 block(Vector3(.841,1.326,7.745),Vector3(.442,.117,.08),EDGE)
 block(Vector3(.841,1.326,7.696),Vector3(.424,.1,.022),DARK)
 g.sign3("АС–001",Vector3(.841,1.326,7.676),.065,PI)
 g.solid(Vector3(.841,1.326,7.665),Vector3(.45,.12,.072),"plate")
 drawing()
 seat()
 exterior()
 g.lamp(Vector3(0,1.97,8.24),"8db6ec",.86,3.8,"sky")
 g.lamp(Vector3(-.48,1.82,6.41),"ffc083",1.59,2.24,"grid")
 g.lamp(Vector3(.59,1.69,7.28),"ffb66d",.57,2.25,"grid")
 block(Vector3(0,2.49,7.71),Vector3(.036,.34,.036),DARK,1)
 block(Vector3(0,2.347,7.71),Vector3(.358,.117,.358),EDGE,2)
 g.mesh(self,Vector3(0,2.295,7.71),Vector3(.172,.127,.172),light_color("ffd599",3.),2)

func drawing():
 var p=Vector3(-.77,2.163,8.401)
 block(p,Vector3(.447,.273,.009),"ddd0a2")
 block(p+Y*.13-Z*.014,Vector3(.046,.05,.024),EDGE)
 for i in 4:
  block(p+Vector3(-.105+.071*i,-.064,-.012),Vector3(.047,.048,.009),DARK,2)
 block(p-Y*.023-Z*.011,Vector3(.304,.063,.009),"ad3922")
 block(p+Vector3(-.089,.024,-.011),Vector3(.098,.071,.009),"354d6f")
 block(p+Vector3(.102,.028,-.011),Vector3(.038,.061,.009),DARK)
 for i in 4:block(p+Vector3(.101-i*.03,.068+i*.01,-.01),Vector3(.039,.021,.009),"706555",2)
 rod(p+Vector3(-.19,-.091,-.014),p+Vector3(.18,-.087,-.014),.008,"463e32")
 g.solid(p,Vector3(.47,.32,.053),"drawing")

func seat():
 var base=Vector3(-.91,0,6.978)
 var rot=Y*.99
 block(base+Y*.24,Vector3(.316,.48,.316),DARK,1)
 block(base+Y*.454,Vector3(.717,.124,.674),RUST,0,rot)
 block(base+Vector3(-.297,.83,-.19),Vector3(.716,.781,.124),RUST,0,rot)
 g.solid(base+Y*.42,Vector3(.76,.88,.707),"driver")
 preload("res://Crew.gd").new().sit(g,"driver",base,rot.y)
 for x in [-1,1]:
  for j in 3:
   var p=Vector3(x*1.26,.634,1.15+j*1.38)
   block(p,Vector3(.607,1.26,1.32),FRAME)
   g.solid(p,Vector3(.607,1.26,1.32),"instruments")
   for k in 9:block(p+Vector3(-x*.31,.31-k*.069,0),Vector3(.032,.025,.79),DARK)
   for k in 4:block(p+Vector3(-x*.33,.523,k*.21-.316),Vector3(.043,.079,.081),EDGE,2)

func exterior():
 # Rails and moving sleepers in front of the locomotive.
 g.mesh(self,Vector3(0,-.17,32),Vector3(124,.22,75),g.paint("435872"))
 for s in [-1,1]:
  block(Vector3(s*.76,.019,38),Vector3(.096,.14,61),DARK)
  block(Vector3(s*.76,.094,38),Vector3(.105,.023,61),"b3bdc4")
  rod(Vector3(s*3.47,4.44,9.),Vector3(s*3.47,4.44,62.),.028,DARK)
 var timber=g.paint("3e3938")
 for i in 65:
  track.append(g.mesh(self,Vector3(0,0,9+i*.85),Vector3(2.48,.073,.245),timber))
 var rng=RandomNumberGenerator.new()
 rng.seed=1234
 # Uneven ridgelines, with snow on the sunward slopes.
 for layer in 3:
  var surface=SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  var last=[]
  for j in 271:
   var x=(j-135)*.51
   var z=63.-layer*9.+.8*sin(x*.5+layer)
   var h=7.-layer*1.6+1.6*sin(.27*x+layer*7.)+sin(.88*x)+rng.randf_range(-.46,.46)
   var edge=[Vector3(x,-1.,z-5.),Vector3(x,h*.68,z-2.),Vector3(x,h,z)]
   if j>0:
    for k in 2:
     var c=Color("657e9a").lerp(Color("162937"),layer*.29)
     if k==1:c=c.lightened(.12+.16*clampf(h-last[2].y,0.,1.))
     surface.set_color(c)
     for v in [last[k],edge[k],last[k+1],last[k+1],edge[k],edge[k+1]]:surface.add_vertex(v)
   last=edge
  var mountain=MeshInstance3D.new()
  mountain.mesh=surface.commit()
  var m=StandardMaterial3D.new()
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
  m.vertex_color_use_as_albedo=true
  mountain.material_override=m
  add_child(mountain)
 scenery(rng)
 glass()
 snow=CPUParticles3D.new()
 snow.amount=1250
 snow.lifetime=1.6
 snow.preprocess=1.6
 snow.position=Vector3(0,5,28)
 snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 snow.emission_box_extents=Vector3(10,4,3)
 snow.direction=-Z
 snow.spread=6
 snow.gravity=Vector3(.25,-3,0)
 snow.initial_velocity_min=10.
 snow.initial_velocity_max=10.
 snow.mesh=SphereMesh.new()
 snow.mesh.radial_segments=4
 snow.mesh.rings=2
 snow.material_override=light_color("b9cada",.9)
 snow.scale_amount_min=.012
 snow.scale_amount_max=.043
 add_child(snow)

func _process(dt):
 if not g.running or g.car!=0:return
 clock+=dt
 for i in needles.size():needles[i].rotation.z=.66*sin(i*7.+.4*clock)+.024*sin(clock*21.+i)
 for pair in lamps:pair[0].emission_energy_multiplier=pair[1] if g.power else .06
 for row in forest:row.position.z=wrapf(row.position.z-dt*13.,-2.,58.)
 for tie in track:tie.position.z=wrapf(tie.position.z-dt*13.,8.93,64.18)

var forest=[]
func scenery(rng):
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.vertex_color_use_as_albedo=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 for strip in 10:
  var surface=SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for s in [-1,1]:
   for j in 17:
    var p=Vector3(s*rng.randf_range(4.6,20.),-.18,rng.randf_range(0.,6.))
    var h=rng.randf_range(2.4,8.)
    var c=Color("142537").lerp(Color("445976"),abs(p.x)/29.)
    surface.set_color(c)
    for v in [p-X*.132,p+X*.132,p+Y*h]:surface.add_vertex(v)
    for tier in 14:
     var off=h*(.105+.064*tier)
     var width=h*(.223-.013*tier)
     for b in 9:
      var a=TAU*(b+rng.randf())/9.
      var d=Vector3(cos(a),0,sin(a))
      var side=d.cross(Y)
      var tip=p+Y*off+d*width*rng.randf_range(.67,1.22)
      var start=p+Y*(off+h*.139)
      surface.set_color(c.darkened(.16*rng.randf()))
      for v in [start,tip-side*width*.36,tip+side*width*.36]:surface.add_vertex(v)
      surface.set_color(c.lightened(.11+.21*rng.randf()))
      for v in [start+Y*.023,tip-side*width*.24+Y*.06,tip+side*width*.22+Y*.097]:surface.add_vertex(v)
  var row=MeshInstance3D.new()
  row.mesh=surface.commit()
  row.material_override=m
  row.position.z=strip*6.
  forest.append(row)
  add_child(row)
  for s in [-1,1]:
   var post=Vector3(s*3.47,0,0)
   g.mesh(row,post+Y*2.35,Vector3(.112,5.,.126),g.paint("121d24"))
   g.mesh(row,post+Y*4.44,Vector3(1.7,.089,.111),g.paint("16232e"))

func glass():
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded,cull_disabled,depth_draw_never;
 uniform sampler2D pat:repeat_enable;
 void fragment(){
 vec2 d=min(UV,1.-UV)*vec2(1.64,1.);
 float n=texture(pat,UV*3.).r;
 float grit=texture(pat,UV*11.).r;
 float rim=1.-smoothstep(.0,.17,min(d.x,d.y)+.11*(n-.5));
 ALBEDO=mix(vec3(.065,.13,.21),vec3(.61,.74,.87),rim*grit*1.27);
 ALPHA=.11+rim*(.34+.42*grit)+.035*n;
 }"""
 var pane=ShaderMaterial.new()
 pane.shader=shader
 pane.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
 for s in [-1,1]:
  var window=MeshInstance3D.new()
  window.mesh=QuadMesh.new()
  window.mesh.size=Vector2(1.52,.896)
  window.material_override=pane
  window.position=Vector3(s*.78,1.767,8.739)
  add_child(window)
