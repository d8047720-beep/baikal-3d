extends Node3D
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK="10151a"
const IRON="272d33"
const RIM="4a5155"
const RUST="752c24"
const BOLT="736a5b"
const SNOW="abbacb"
const GLASS="151e25"
const H=PI*.5
var g
var view=Camera3D.new()
var sun=DirectionalLight3D.new()
var flakes=CPUParticles3D.new()
var batch={}
var kit=[]
var surfaces=[]
var pat
var rng=RandomNumberGenerator.new()
var frame=0
var active=false
var lamp=SpotLight3D.new()
var saved_ui=true
var saved_tip=""
var saved_info=""
var saved_time=0.
var saved_top=""
var bob=0.
var car_z=0.
var yard_test=false

func finish(limit=0.):
 for key in batch:
  var items=batch[key]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=kit[key%10]
  mm.instance_count=items.size()
  for i in items.size():
   mm.set_instance_transform(i,items[i][0])
   mm.set_instance_color(i,items[i][1])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=surfaces[floori(key/10.)]
  if key>=10:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.visibility_range_end=limit
  add_child(obj)
 batch.clear()

func part(p,d,c=IRON,r=Vector3.ZERO,key=0):
 if not batch.has(key):batch[key]=[]
 batch[key].append([Transform3D(Basis.from_euler(r).scaled_local(d),p+Z*car_z),Color(c).srgb_to_linear()])

func rod(a,b,w,c,kind=1):
 var v=b-a
 part((a+b)*.5,Vector3(w,v.length(),w),c,Quaternion(Y,v.normalized()).get_euler(),kind)

func bolt(p,side=false):
 part(p,Vector3(.047,.031,.047),BOLT,Z*H if side else X*H,3)

func label_at(txt,p,angle,sz):
 var sign=Label3D.new()
 sign.text=txt
 sign.position=p+Z*car_z
 sign.rotation.y=angle
 sign.font_size=96
 sign.pixel_size=sz/96.
 sign.outline_size=0
 sign.modulate=Color("c2ae8e")
 sign.visibility_range_end=60.
 add_child(sign)
 return sign

func metal(ground):
 var mat=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code=FileAccess.get_file_as_string("res://hull.gdshader")
 mat.shader=shader
 mat.set_shader_parameter("pat",pat)
 mat.set_shader_parameter("ground",ground)
 return mat

func glow(c,intensity):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 m.emission_enabled=true
 m.emission=Color(c)
 m.emission_energy_multiplier=intensity
 return m

func make(game):
 g=game
 name="SnowYard"
 g.add_child(self)
 rng.seed=17001
 pat=g.metal.get_shader_parameter("pat")
 kit=g.proto.duplicate()
 var nut=kit[1].duplicate()
 nut.radial_segments=6
 kit.append(nut)
 var round_mesh=kit[1].duplicate()
 round_mesh.radial_segments=40
 kit.append(round_mesh)
 var peak=CylinderMesh.new()
 peak.radial_segments=9
 peak.height=1.
 peak.bottom_radius=.6
 peak.top_radius=0.
 kit.append(peak)
 surfaces=[metal(false),glow("cf8e53",.87),glow("a86432",.47),metal(true)]
 add_child(view)
 view.near=.042
 view.far=290.
 view.fov=61.
 view.add_child(lamp)
 lamp.light_color=Color("ffeac4")
 lamp.light_energy=3.
 lamp.spot_range=13.
 lamp.spot_angle=27.
 lamp.visible=false
 world()
 track()
 for n in 31:
  car_z=-18.*n
  wagon(n)
  finish(152.)
 car_z=0.
 nose()
 finish()
 landscape()
 yard_test="--yard-test" in OS.get_cmdline_user_args()
 home()

func wagon(n):
 var engine=n==0
 var center=-8.98
 part(Vector3(0,2.348,center),Vector3(3.34,2.854,17.41),"212b2c")
 part(Vector3(0,3.892,center),Vector3(2.94,.388,17.42),IRON)
 part(Vector3(0,4.104,center),Vector3(2.26,.191,17.36),DARK)
 part(Vector3(0,4.197,center),Vector3(2.22,.058,17.22),SNOW)
 part(Vector3(0,.945,center),Vector3(3.42,.362,17.53),DARK)
 part(Vector3(0,.759,center),Vector3(2.41,.63,9.24),IRON)
 for i in 4:
  part(Vector3(0,4.307,-2.14-i*4.44),Vector3(1.43,.234,1.147),IRON)
  part(Vector3(0,4.44,-2.14-i*4.44),Vector3(1.51,.05,1.189),SNOW)
 for s in [-1,1]:
  var side=Z*(-s*H)
  part(Vector3(s*1.443,3.875,center),Vector3(.71,.224,17.41),IRON,Z*(-s*.715))
  part(Vector3(s*1.43,3.957,center),Vector3(.72,.104,17.36),SNOW,Z*(-s*.715))
  for y in [1.32,2.28,3.462,3.61]:
   part(Vector3(s*1.698,y,center),Vector3(.081,.061,17.42),RIM)
  for j in 9:
   var z=-1.24-1.935*j
   part(Vector3(s*1.699,1.078,z),Vector3(.135,.81,1.925),IRON,Z*s*.191)
   part(Vector3(s*1.766,.677,z),Vector3(.092,.077,1.902),DARK,Z*s*.18)
   part(Vector3(s*1.706,1.543,z),Vector3(.171,.158,1.943),RIM)
   part(Vector3(s*1.706,1.627,z),Vector3(.166,.046,1.879),SNOW)
   for k in [-1,1]:
    part(Vector3(s*1.692,2.02,z+k*.462),Vector3(.054,.14,.924),RUST if (j+n)%4==1 else "938979")
    for h in [1.53,2.21,3.456]:
     bolt(Vector3(s*1.802 if h==1.53 else s*1.753,h,z+k*.78),true)
   if engine and j in [2,3,5,6]:
    part(Vector3(s*1.739,2.858,z),Vector3(.122,1.036,1.8),DARK)
    for k in 11:part(Vector3(s*1.805,2.419+.087*k,z),Vector3(.092,.04,1.747),RIM,Z*-s*.38)
   elif j in [0,8]:
    door_panel(s,z,n,j)
   else:
    port(s,z,n,j)
  for z in [-.658,-4.724,-8.97,-13.216,-17.302]:
   band(s,z)
  for z in [-2.75,-15.217]:
   for dz in [-.741,.741]:
    var w=Vector3(s*1.064,.492,z+dz)
    part(w,Vector3(.996,.207,.996),DARK,side,1)
    part(w+X*s*.105,Vector3(.759,.105,.759),IRON,side,1)
    part(w+X*s*.258,Vector3(.294,.215,.294),RIM,side,1)
   part(Vector3(s*1.297,.539,z),Vector3(.212,.245,2.744),IRON)
   for m in [-1,1]:
    for j in 5:part(Vector3(s*1.428,.412+j*.054,z+m*.342),Vector3(.257,.037,.257),DARK,Vector3.ZERO,1)
  if n>0:
   label_at("%02d"%n,Vector3(s*1.83,2.504,-1.23),s*H,.165)
 if n<30:
  for j in 6:
   part(Vector3(0,2.366,-17.687-j*.119),Vector3(3.12 if j%2 else 3.27,2.934 if j%2 else 3.08,.12),DARK if j%2 else IRON)
 else:
  part(Vector3(0,2.086,-17.77),Vector3(1.32,2.152,.206),DARK)
  for s in [-1,1]:
   part(Vector3(s*1.27,2.46,-17.78),Vector3(.209,.114,.209),RUST,X*H,21)
   rod(Vector3(s*.771,1.12,-17.81),Vector3(s*.771,3.31,-17.81),.053,RIM)

func door_panel(s,z,n,j):
 part(Vector3(s*1.707,2.342,z),Vector3(.129,2.28,1.021),DARK)
 part(Vector3(s*1.78,2.34,z),Vector3(.063,2.183,.924),IRON)
 part(Vector3(s*1.802,3.,z),Vector3(.045,.402,.547),GLASS)
 for k in [-1,1]:
  var p=Vector3(s*1.915,1.29,z+k*.43)
  rod(p,p+Y*1.432,.042,RIM)
  for h in [.0,1.432]:rod(p+Y*h,p+Y*h-X*s*.117,.043,RIM)
 for i in 4:
  part(Vector3(s*1.802,.478+.246*i,z),Vector3(.317,.063,.87),IRON)
 if j==0 and n%5==0:part(Vector3(s*1.841,3.,z),Vector3(.036,.054,.473),RUST,Vector3.ZERO,20)

func port(s,z,n,j):
 var p=Vector3(s*1.728,2.842,z)
 part(p,Vector3(.111,.869,1.627),IRON)
 part(p+X*s*.054,Vector3(.053,.664,1.437),DARK)
 if n%4==2 and j in [2,5]:
  for i in 4:
   part(p+Vector3(s*.127,-.294+i*.191,0),Vector3(.097,.175,1.608),"654638",X*(.04*sin(i*7.)))
 else:
  for i in [-2,-1,1,2]:part(p+Vector3(s*.121,i*.118,0),Vector3(.108,.113,1.402),RIM if abs(i)==2 else IRON,Z*s*.34)
  if (n*3+j)%7==0 or (n==15 and j==4):
   part(p+X*s*.1,Vector3(.038,.036,1.336),RUST,Vector3.ZERO,20)
  for k in [-1,1]:
   part(p+Vector3(s*.158,0,k*.697),Vector3(.096,.81,.065),DARK)
   for y in [-.312,.312]:bolt(p+Vector3(s*.21,y,k*.693),true)

func band(s,z):
 for layer in [0,1]:
  var w=.55 if layer==0 else .39
  var c=DARK if layer==0 else IRON
  var x=s*(1.808+layer*.061)
  part(Vector3(x,2.54,z),Vector3(.18,2.186,w),c)
  part(Vector3(x*.806,3.93,z),Vector3(.221,1.16,w),c,Z*s*.91)
  part(Vector3(x*.287,4.281,z),Vector3(1.22,.17,w),c)
 part(Vector3(s*1.961,1.132,z),Vector3(.193,1.179,.492),IRON)
 part(Vector3(s*1.891,2.038,z),Vector3(.22,.925,.48),IRON,Z*s*.244)
 for h in [1.251,2.52,3.307]:
  var x=s*(2.048 if h<2. else 1.979)
  part(Vector3(x,h,z),Vector3(.092,.514,.518),RIM)
  for a in [-1,1]:
   for b in [-1,1]:bolt(Vector3(x+s*.053,h+a*.19,z+b*.188),true)
 for i in [-1,0,1]:part(Vector3(s*1.983,2.92+i*.111,z),Vector3(.03,.065,.331),RUST,X*.68)
 for k in [-1,1]:
  if abs(z+k*1.07+9.)<8.48:
   part(Vector3(s*1.845,2.029,z+k*.561),Vector3(.141,.136,1.591),IRON,X*k*.693)

func nose():
 part(Vector3(0,2.035,-.054),Vector3(3.43,2.111,.811),DARK)
 part(Vector3(0,2.321,.351),Vector3(3.58,1.123,.352),IRON,-X*.253)
 part(Vector3(0,2.344,.564),Vector3(1.421,.711,.074),"303638",-X*.253)
 label_at("АС-001",Vector3(0,2.339,.619),0,.237).rotation.x=-.253
 part(Vector3(0,3.257,-.055),Vector3(3.455,1.172,.623),DARK,-X*.197)
 part(Vector3(0,3.233,.326),Vector3(.171,1.145,.211),IRON,-X*.226)
 part(Vector3(0,3.949,-.098),Vector3(3.624,.309,1.282),IRON,-X*.044)
 part(Vector3(0,4.114,-.143),Vector3(3.697,.057,1.263),SNOW,-X*.044)
 part(Vector3(0,3.842,.507),Vector3(3.706,.104,.152),DARK)
 part(Vector3(0,1.475,.524),Vector3(3.634,.637,.547),IRON)
 part(Vector3(0,1.187,.896),Vector3(3.785,.268,.317),RUST)
 part(Vector3(0,1.338,.964),Vector3(3.814,.046,.319),SNOW)
 for s in [-1,1]:
  var p=Vector3(s*.814,3.291,.307)
  part(p,Vector3(1.423,.848,.133),RIM,-X*.22)
  part(p+Z*.046,Vector3(1.32,.741,.126),DARK,-X*.22)
  part(p+Z*.08,Vector3(1.22,.593,.079),"0e1c26",-X*.22)
  part(p+Z*.193-Y*.211,Vector3(1.144,.023,.039),"cf8548",Vector3.ZERO,20)
  part(p+Z*.213-Y*.346,Vector3(1.334,.046,.115),SNOW)
  for k in [-1,1]:
   rod(p+Vector3(k*.384,-.277,.214),p+Vector3(k*.206,.144,.126),.023,DARK)
  for i in 6:
   part(p+Vector3(s*.509,-.239+i*.092,.183-i*.019),Vector3(.314,.075,.119),IRON,-X*.37)
  part(p+Vector3(s*.796,-.026,.03),Vector3(.221,1.246,.239),IRON,-X*.236)
  for h in [1.32,1.849,2.83]:
   for i in 6:bolt(Vector3((i+.5)*.291*s,h,1.059 if h<1.5 else .929 if h<2. else .66))
  for j in 3:
   var y=1.959+j*.358
   part(Vector3(s*1.217,y,.792-j*.104),Vector3(1.011,.396,.172),IRON,-X*.294)
   part(Vector3(s*1.217,y+.195,.782-j*.104),Vector3(1.052,.049,.156),RIM)
   for i in [-1,1]:bolt(Vector3(s*1.217+i*.412,y,.899-j*.104))
  for i in [-1,1]:
   part(Vector3(s*1.226+i*.486,2.334,.71),Vector3(.088,1.242,.184),RIM,-X*.294)
  part(Vector3(s*1.263,1.605,.869),Vector3(.592,.381,.151),DARK)
  part(Vector3(s*1.263,1.605,.951),Vector3(.436,.237,.021),RUST,Vector3.ZERO,10)
  for i in 6:part(Vector3(s*1.263-.235+.094*i,1.605,.986),Vector3(.023,.321,.039),IRON)
  for h in [-.142,0.,.142]:part(Vector3(s*1.263,1.605+h,.987),Vector3(.557,.021,.033),IRON)
  part(Vector3(s*.421,1.59,.879),Vector3(.372,.416,.218),RIM)
  for i in [-1,1]:bolt(Vector3(s*.421+i*.131,1.59,.997))
  var start=Vector3(s*1.84,1.41,.551)
  rod(start,start+Y*1.281,.056,RIM)
  for h in [0.,1.281]:rod(start+Y*h,start+Y*h-Z*.752,.056,RIM)
  var rot=Vector3(-.536,s*.121,0.)
  var plow=Vector3(s*.948,.636,1.28)
  part(plow,Vector3(1.972,1.217,.154),RUST,rot)
  part(plow+Basis.from_euler(rot)*Vector3(0,-.572,.076),Vector3(1.987,.139,.118),RIM,rot)
  for i in 5:
   var local=Vector3(s*(-.876+i*.449),0,.106)
   part(plow+Basis.from_euler(rot)*local,Vector3(.068,1.156,.098),"54231f",rot)
   for y in [-.44,0.,.44]:
    bolt(plow+Basis.from_euler(rot)*(local+Y*y+Z*.061))
   part(plow+Basis.from_euler(rot)*(local-Y*.563),Vector3(.642,.046+rng.randf()*.091,.156),SNOW,rot,2)
  part(Vector3(s*.511,4.318,-.152),Vector3(.243,.895,1.16),IRON,Z*s*.504)
 part(Vector3(0,1.535,.942),Vector3(.371,.329,.51),DARK)
 part(Vector3(0,1.534,1.228),Vector3(.457,.195,.214),RIM)
 for j in 15:
  bolt(Vector3(-1.69+j*.241,3.987,.558))
  if j%2==0:part(Vector3(-1.69+j*.241,3.796,.598),Vector3(.024,.194*rng.randf(),.026),SNOW,Vector3.ZERO,1)
 for h in [2.716,3.076,3.456,3.753]:bolt(Vector3(0,h,.452-(h-3.23)*.219))
 part(Vector3(0,4.68,-.076),Vector3(.792,.141,1.228),IRON)
 part(Vector3(0,4.762,-.093),Vector3(.838,.057,1.239),SNOW)
 for v in [[.77,.21,DARK],[.689,.403,RIM],[.613,.491,DARK],[.486,.543,"906443"]]:
  part(Vector3(0,4.314,v[1]),Vector3(v[0],.247,v[0]),v[2],X*H,4)
 part(Vector3(0,4.314,.678),Vector3(.409,.091,.409),RUST,X*H,14)
 for i in 10:bolt(Vector3(.284*sin(i*TAU/10),4.314+.284*cos(i*TAU/10),.622))
 var halo=MeshInstance3D.new()
 halo.mesh=QuadMesh.new()
 halo.mesh.size=Vector2(2.38,2.38)
 halo.position=Vector3(0,4.314,.766)
 var light_shader=Shader.new()
 light_shader.code="""shader_type spatial;
 render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
 void fragment(){
  vec2 q=UV-.5;
  float falloff=max(0.,1.-length(q)*2.);
  ALBEDO=vec3(1.,.51,.166);
  ALPHA=.51*pow(falloff,4.)+.24*pow(falloff,2.)*exp(-abs(q.y)*113.);
 }"""
 var halo_mat=ShaderMaterial.new()
 halo_mat.shader=light_shader
 halo.material_override=halo_mat
 halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(halo)
 var bulb=OmniLight3D.new()
 bulb.position=Vector3(0,4.304,1.)
 bulb.light_color=Color("ffb569")
 bulb.light_energy=2.15
 bulb.omni_range=1.65
 add_child(bulb)
 var beam=SpotLight3D.new()
 add_child(beam)
 beam.position=Vector3(0,4.31,.731)
 beam.rotation=Vector3(-.21,PI,0)
 beam.spot_range=26.
 beam.light_color=Color("ffcb86")
 beam.spot_angle=23.
 beam.light_energy=3.1

func track():
 car_z=0.
 var field=MeshInstance3D.new()
 field.mesh=PlaneMesh.new()
 field.mesh.size=Vector2(268.,1060.)
 field.position=Vector3(0,-.078,-270.)
 field.material_override=surfaces[3]
 add_child(field)
 var bank=PlaneMesh.new()
 bank.size=Vector2(12.,36.)
 bank.subdivide_width=83
 bank.subdivide_depth=143
 for i in 23:
  var strip=MeshInstance3D.new()
  strip.mesh=bank
  strip.material_override=surfaces[3]
  strip.position=Vector3(0,-.065,126.-36.*i)
  strip.visibility_range_end=156.
  add_child(strip)
 for n in 43:
  var z=105.-n*18
  for s in [-1,1]:
   part(Vector3(s*.761,-.013,z),Vector3(.132,.129,18.),RIM)
   part(Vector3(s*.761,.053,z),Vector3(.154,.021,18.),BOLT)
  for s in [-1,1]:
   for i in 18:
    var p=Vector3(s*rng.randf_range(13.9,27.),-.58,z-8.5+i)
    part(p,Vector3(7.,rng.randf_range(1.8,4.2),9.),SNOW,Y*rng.randf(),32)
  for i in 24:part(Vector3(0,-.078,z-8.68+i*.75),Vector3(2.612,.079,.247),"48362c")
  finish(142.)

func world():
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 var gradient=ProceduralSkyMaterial.new()
 gradient.sky_top_color=Color("142337")
 gradient.sky_horizon_color=Color("869ab2")
 gradient.ground_horizon_color=Color("8da5ba")
 gradient.ground_bottom_color=Color("495970")
 gradient.sky_curve=.204
 sky.sky_material=gradient
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b1c6e6")
 env.ambient_light_energy=.76
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.fog_enabled=true
 env.fog_light_color=Color("526b89")
 env.fog_density=.0062
 env.fog_sky_affect=.26
 view.environment=env
 sun.rotation_degrees=Vector3(-31,57,0)
 sun.light_color=Color("ffebd4")
 sun.light_energy=.73
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=58.
 add_child(sun)
 flakes.amount=1850
 flakes.lifetime=3.5
 flakes.preprocess=3.4
 flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 flakes.emission_box_extents=Vector3(12,5,12)
 flakes.direction=Vector3(.67,-1,.37)
 flakes.spread=19.
 flakes.gravity=Vector3(.29,-.59,.06)
 flakes.initial_velocity_min=.9
 flakes.initial_velocity_max=2.4
 flakes.mesh=SphereMesh.new()
 flakes.mesh.radial_segments=4
 flakes.mesh.rings=2
 flakes.scale_amount_min=.006
 flakes.scale_amount_max=.027
 flakes.material_override=glow("b9ccdf",.36)
 add_child(flakes)

func landscape():
 var trees=[]
 for variant in 4:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in 23:
   var y=.073+.038*j
   var w=.193*(1.-y)
   for b in 11:
    var a=TAU*(b+rng.randf())/11.
    var axis=Vector3(cos(a),0,sin(a))
    var v=axis.cross(Y)*w*.32
    var foot=axis*w*rng.randf_range(.66,1.32)+Y*(y+rng.randf_range(-.023,.022))
    var top=Y*(y+.107)
    st.set_color(Color("192c34"))
    for pt in [top,foot-v,foot+v]:st.add_vertex(pt)
    st.set_color(Color("71849b").darkened(.17+rng.randf()*.61))
    for pt in [top+Y*.006,foot-v*.83+Y*.008,foot+v*.78+Y*.017]:st.add_vertex(pt)
  st.generate_normals()
  trees.append(st.commit())
 var leaves=StandardMaterial3D.new()
 leaves.cull_mode=BaseMaterial3D.CULL_DISABLED
 leaves.vertex_color_use_as_albedo=true
 leaves.roughness=1.
 for section in 14:
  var forest=MultiMesh.new()
  forest.transform_format=MultiMesh.TRANSFORM_3D
  forest.mesh=trees[section%4]
  forest.instance_count=94
  for i in 94:
   var z=61.-section*51.+rng.randf_range(-26.,26.)
   var h=rng.randf_range(4.,17.)
   var p=Vector3((1 if i%2 else -1)*rng.randf_range(15.,53.),-.18,z)
   forest.set_instance_transform(i,Transform3D(Basis(Y,rng.randf()*TAU).scaled(Vector3.ONE*h),p))
   part(p+Y*h*.33,Vector3(.218,h*.72,.218),"473732",Vector3.ZERO,3)
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=forest
  obj.material_override=leaves
  obj.visibility_range_end=156.
  add_child(obj)
  for i in 17:
   var p=Vector3((1 if i%2 else -1)*rng.randf_range(43.,109.),-5.,55.-section*51.+rng.randf_range(-36.,36.))
   part(p,Vector3(82.,rng.randf_range(21.,74.),81.),"6b8198",Vector3(.1,rng.randf(),-.2),5)
  finish(245.)
func home():
 view.position=Vector3(6.11,1.498,5.51)
 view.look_at(global_position+Vector3(.34,2.224,-3.49),Y)
 bob=0.

func show_yard(on):
 if active==on:return
 active=on
 visible=on
 flakes.emitting=on
 sun.visible=on
 if on:
  saved_ui=g.ui_on
  saved_info=g.info.text
  saved_time=g.timer
  saved_tip=g.tip.text
  saved_top=g.top.text
  g.ui_on=true
  g.hud.show()
  g.info.text=""
  g.tip.text=""
  g.amb.volume_db=g.vol-8.
  view.fov=61.
  view.make_current()
  if yard_test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 else:
  g.ui_on=saved_ui
  g.hud.visible=saved_ui
  g.info.text=saved_info
  g.timer=saved_time
  g.tip.text=saved_tip
  g.top.text=saved_top
  g.cam.make_current()
  g.cam.fov=68.
  g.amb.volume_db=g.vol

func input_event(e):
 if e is InputEventMouseMotion and not yard_test:
  view.rotation.y-=e.relative.x*.0022
  view.rotation.x=clampf(view.rotation.x-e.relative.y*.0022,-1.42,1.42)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
  view.fov=36. if e.pressed else 61.
 if e is InputEventKey and e.pressed and not e.echo:
  match e.physical_keycode:
   KEY_ESCAPE:g.pause_page("АС-001   /   СТОЯНКА\n\nWASD   идти    •    Shift   ускориться    •    Ctrl   пригнуться\nПКМ   приблизить    •    F   фонарь    •    H   интерфейс\n1   локомотив    •    2   вагон №15    •    3   хвост\nB   вернуться в игру\n\nEsc   продолжить    •    Q   выход")
   KEY_H:
    g.ui_on=not g.ui_on
    g.hud.visible=g.ui_on
   KEY_F:lamp.visible=not lamp.visible
   KEY_1:home()
   KEY_2:
    view.position=Vector3(9.,1.66,-272.)
    view.look_at(global_position+Vector3(0,2.18,-278.),Y)
   KEY_3:
    view.position=Vector3(-6.,1.66,-564.)
    view.look_at(global_position+Vector3(0,2.13,-554.),Y)
   KEY_E:
    if view.position.z>-.7 or absf(view.position.x)<3.68:show_yard(false)

func walk(dt):
 var p=view.position
 var v=Vector3(Input.get_axis("ui_left","ui_right")+float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,Input.get_axis("ui_up","ui_down")+float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
 var speed=9. if Input.is_physical_key_pressed(KEY_SHIFT) else 3.26
 if yard_test:v=Vector3.ZERO
 var step=v.rotated(Y,view.rotation.y)*speed*minf(dt,.083)
 var next=p+step
 next.x=clampf(next.x,-13.6,13.6)
 next.z=clampf(next.z,-571.,20.)
 if next.z<2.11 and next.z> -558.41 and absf(next.x)<2.334:
  if absf(p.x)>=2.334:next.x=signf(p.x)*2.334
  else:next.z=2.11 if p.z>0 else -558.41
 bob+=step.length()*2.6
 next.y=lerpf(p.y,(.967 if Input.is_physical_key_pressed(KEY_CTRL) else 1.676)+sin(bob)*.026*v.length(),minf(1.,dt*10.))
 view.position=next
 flakes.position=next+Y*3.1
 var n=clampi(floori(-next.z/18.),0,30)
 g.top.text="АС-001    /    БАЙКАЛ        •        СТОЯНКА        /        "+("ТЕПЛОВОЗ" if n==0 else "№ %02d    %s"%[n,g.TYPES[n]])
 g.tip.text=""
 g.info.text="WASD   идти     •     Shift   бег     •     1   нос     2   №15     3   хвост     •     B   в вагон     •     H   скрыть"
 if next.z>-.7 or absf(next.x)<3.68:g.tip.text="[E]    Вернуться в поезд"
 if yard_test:
  g.hud.hide()
  frame+=1
  if frame==39:
   g.capture_frame("yard")
   view.position=Vector3(7.,1.59,-12.85)
   view.look_at(global_position+Vector3(0,2.2,-26.),Y)
  if frame==70:
   g.capture_frame("coach")
   view.position=Vector3(3.127,1.65,7.34)
   view.look_at(global_position+Vector3(0,2.181,0),Y)
  if frame==95:
   g.capture_frame("nose")
   view.position=Vector3(-6.,1.66,-564.)
   view.look_at(global_position+Vector3(0,2.13,-554.),Y)
  if frame==119:
   g.capture_frame("tail")
   show_yard(false)
   print("INTERIOR ",g.cam.current," CAR ",g.car)
   g.shutdown()
