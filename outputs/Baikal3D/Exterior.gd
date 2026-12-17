extends Node3D
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK="10151a"
const IRON="272d33"
const RIM="4a5155"
const RUST="602820"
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
var platform_obstacles=[]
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
var wagon_index=-1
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
  if wagon_index>=0:
   obj.set_meta("wagon",wagon_index)

  obj.multimesh=mm
  obj.material_override=surfaces[floori(key/10.)]
  if key>=10:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.visibility_range_end=limit
  if limit in [156.,161.] or (limit==142. and key==32):platform_obstacles.append(obj)
  add_child(obj)
 batch.clear()

func part(p,d,c=IRON,r=Vector3.ZERO,key=0):
 if wagon_index>=0:
  if absf(p.x)<.01 and d.x>1.3:d.x+=2.04
  elif absf(p.x)>.52 and (p.y>.67 or absf(p.x)>1.52):p.x+=signf(p.x)*1.02
 if not batch.has(key):batch[key]=[]
 batch[key].append([Transform3D(Basis.from_euler(r).scaled_local(d),p+Z*car_z),Color(c).srgb_to_linear()])

func rod(a,b,w,c,kind=1):
 var v=b-a
 part((a+b)*.5,Vector3(w,v.length(),w),c,Quaternion(Y,v.normalized()).get_euler(),kind)

func bolt(p,side=false):
 part(p,Vector3(.047,.031,.047),BOLT,Z*H if side else X*H,3)

func label_at(txt,p,angle,sz):
 var placard=Label3D.new()
 placard.text=txt
 if wagon_index>=0:
  p.x+=signf(p.x)*1.02
  placard.set_meta("wagon",wagon_index)
 placard.position=p+Z*car_z
 placard.rotation.y=angle
 placard.font_size=96
 placard.pixel_size=sz/96.
 placard.outline_size=0
 placard.modulate=Color("c2ae8e")
 placard.visibility_range_end=60.
 add_child(placard)
 return placard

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
 surfaces=[metal(false),glow("dc9d65",.62),glow("a86432",.47),metal(true),glow("ce301a",1.14)]
 add_child(view)
 view.near=.042
 view.far=290.
 view.fov=54.
 view.add_child(lamp)
 lamp.light_color=Color("ffeac4")
 lamp.light_energy=3.
 lamp.spot_range=13.
 lamp.spot_angle=27.
 lamp.visible=false
 world()
 track()
 for n in 31:
  wagon_index=n
  car_z=-18.*n
  wagon(n)
  if n==30:rear()
  finish(152.)
  fittings(n)
  finish(67.)
 wagon_index=0
 car_z=0.
 nose()
 cab_details()
 finish()
 wagon_index=-1
 landscape()
 flurries()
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
    part(Vector3(s*1.692,2.02,z+k*.462),Vector3(.054,.14,.924),RUST if (j+n)%4==1 else "807363")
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

func nose():
 part(Vector3(0,2.035,-.054),Vector3(3.43,2.111,.811),DARK)
 part(Vector3(0,2.321,.351),Vector3(3.58,1.123,.352),IRON,-X*.253)
 part(Vector3(0,2.344,.676),Vector3(1.355,.649,.105),"303638",-X*.253)
 label_at("АС-001",Vector3(0,2.339,.741),0,.212).rotation.x=-.253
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
  part(p+Z*.166-Y*.164,Vector3(.971,.115,.012),"6e4a36",-X*.22)
  for j in 4:
   part(p+Z*(.174-j*.006)-Y*(.21-j*.029),Vector3(.928,.009,.01),"563529",-X*.22)
  part(p+Z*.213-Y*.346,Vector3(1.334,.046,.115),"616971")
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
   part(Vector3(s*1.226+i*.486,3.21,.71),Vector3(.088,1.242,.184),RIM,-X*.294)
  part(Vector3(s*1.263,1.605,.869),Vector3(.592,.381,.151),DARK)
  part(Vector3(s*.421,1.59,.879),Vector3(.372,.416,.218),RIM)
  for i in [-1,1]:bolt(Vector3(s*.421+i*.131,1.59,.997))
  var start=Vector3(s*1.84,1.41,.551)
  rod(start,start+Y*1.281,.056,RIM)
  for h in [0.,1.281]:rod(start+Y*h,start+Y*h-Z*.752,.056,RIM)
  var rot=Vector3(-.536,s*.121,0.)
  var plow=Vector3(s*.948,.636,1.28)
  part(plow,Vector3(1.988,1.269,.154),RUST,rot)
  part(plow+Basis.from_euler(rot)*Vector3(0,-.572,.076),Vector3(1.987,.139,.118),RIM,rot)
  for i in 5:
   var local=Vector3(s*(-.821+i*.421),0,.106)
   part(plow+Basis.from_euler(rot)*local,Vector3(.068,1.156,.098),"54231f",rot)
   for y in [-.44,0.,.44]:
    bolt(plow+Basis.from_euler(rot)*(local+Y*y+Z*.061))
   part(plow+Basis.from_euler(rot)*(local-Y*.552),Vector3(.482,.058+rng.randf()*.084,.159),SNOW,rot,2)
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
  part(Vector3(0,4.378,v[1]+.131),Vector3(v[0],.247,v[0]),v[2],X*H,4)
 part(Vector3(0,4.378,.809),Vector3(.409,.091,.409),RUST,X*H,14)
 for i in 10:bolt(Vector3(.284*sin(i*TAU/10),4.378+.284*cos(i*TAU/10),.813))
 var halo=MeshInstance3D.new()
 halo.mesh=QuadMesh.new()
 halo.mesh.size=Vector2(2.38,2.38)
 halo.position=Vector3(0,4.378,.912)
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
    var p=Vector3(s*rng.randf_range(18.6,27.),-.58,z-8.5+i)
    part(p,Vector3(7.,rng.randf_range(1.8,4.2),9.),SNOW,Y*rng.randf(),32)
  for i in 42:
   var q=Vector3(rng.randf_range(-1.6,1.6),-.062,z+rng.randf_range(-8.99,8.99))
   part(q,Vector3(.127,.083,.183),"484447",Vector3(.16,i,.13),3)
  for i in 24:part(Vector3(0,-.078,z-8.68+i*.75),Vector3(2.612,.079,.247),"48362c")
  finish(142.)

func world():
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky.sky_material=clouds()
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b1c6e6")
 env.ambient_light_energy=.76
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.fog_enabled=true
 env.fog_light_color=Color("526b89")
 env.fog_density=.0093
 env.fog_sky_affect=.23
 view.environment=env
 sun.rotation_degrees=Vector3(-31,57,0)
 sun.light_color=Color("ffebd4")
 sun.light_energy=.73
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=58.
 add_child(sun)
 flakes.amount=3550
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
 flakes.scale_amount_max=.023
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
   for b in 10:
    var a=TAU*(b+rng.randf())/10.
    var axis=Vector3(cos(a),0,sin(a))
    var v=axis.cross(Y)*w*.23
    var foot=axis*w*rng.randf_range(.66,1.32)+Y*(y+rng.randf_range(-.023,.022))
    var top=Y*(y+.072)
    st.set_color(Color("192c34"))
    for pt in [top,foot-v,foot+v]:st.add_vertex(pt)
    st.set_color(Color("71849b").darkened(.17+rng.randf()*.61))
    var spine=top.lerp(foot,.65)+Y*.012
    var branch=foot.lerp(top,.23)
    for pt in [top,branch-v,spine,spine,branch+v,top,spine,foot-v*.4,foot+v*.23]:st.add_vertex(pt)
    st.set_color(Color("233140"))
    for pt in [spine,foot-v*1.05-Y*.007,branch-v*.13,spine,foot+v*1.11,branch+v*.18]:st.add_vertex(pt)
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
  forest.instance_count=74
  for i in 74:
   var z=61.-section*51.+rng.randf_range(-26.,26.)
   var h=rng.randf_range(3.,11.)
   var p=Vector3((1 if i%2 else -1)*rng.randf_range(17.,62.),-.18,z)
   forest.set_instance_transform(i,Transform3D(Basis(Y,rng.randf()*TAU).scaled(Vector3.ONE*h),p))
   part(p+Y*h*.33,Vector3(.218,h*.72,.218),"473732",Vector3.ZERO,3)
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=forest
  obj.material_override=leaves
  obj.visibility_range_end=156.
  platform_obstacles.append(obj)
  add_child(obj)
  finish(161.)
 ridges()

func home():
 view.position=Vector3(6.84,1.284,5.47)
 view.look_at(global_position+Vector3(.17,2.236,-4.24),Y)
 bob=0.

func show_yard(on):
 if active==on:return
 g.cancel_live_scope()
 if not on:tour_stop()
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
  view.fov=54.
  view.make_current()
  if yard_test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  recording=yard_test and "--yard-film" in OS.get_cmdline_user_args()
  if recording:tour_start()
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

func reset_scoped_view()->void:
 if touring:previous_fov=54.
 else:view.fov=54.

func input_event(e):
 if touring:
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
   if e.pressed:g.input_router.set_scope(&"yard")
   else:g.input_router.cancel_scope()
   previous_fov=36. if g.input_router.scope_active(&"yard") else 54.
  if e is InputEventKey and e.pressed and not e.echo:tour_stop()
  return
 if e is InputEventMouseMotion and not yard_test:
  var look:Vector2=g.input_router.mouse_look(e)
  view.rotation.y-=look.x
  view.rotation.x=clampf(view.rotation.x-look.y,-1.42,1.42)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
  if e.pressed:g.input_router.set_scope(&"yard")
  else:g.input_router.cancel_scope()
  view.fov=36. if g.input_router.scope_active(&"yard") else 54.
 var control_key:int=g.input_router.key(e)
 if control_key!=KEY_NONE:
  match control_key:
   KEY_ESCAPE:g.pause_page("АС-001   /   СТОЯНКА\n\nWASD   идти    •    Shift   ускориться    •    Ctrl   пригнуться\nПКМ   приблизить    •    F   фонарь    •    H   интерфейс\n1   локомотив    •    2   вагон №15    •    3   хвост    •    4   облёт\nB   вернуться в игру\n\nEsc   продолжить    •    Q   выход",true)
   KEY_H:
    g.ui_on=not g.ui_on
    g.hud.visible=g.ui_on
   KEY_F:lamp.visible=not lamp.visible
   KEY_4:tour_start()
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
 if touring:
  tour_move(dt)
  return
 var p=view.position
 if not yard_test:
  var look:Vector2=g.input_router.stick_look(dt)
  view.rotation.y-=look.x
  view.rotation.x=clampf(view.rotation.x-look.y,-1.42,1.42)
 var v:Vector3=g.input_router.movement(true)
 var speed=9. if g.input_router.held(&"sprint") else 3.26
 if yard_test:v=Vector3.ZERO
 var step=v.rotated(Y,view.rotation.y)*speed*minf(dt,.083)
 var next=p+step
 next.x=clampf(next.x,-13.6,13.6)
 next.z=clampf(next.z,-571.,20.)
 if next.z<2.11 and next.z> -558.41 and absf(next.x)<3.21:
  if absf(p.x)>=3.21:next.x=signf(p.x)*3.21
  else:next.z=2.11 if p.z>0 else -558.41
 bob+=step.length()*2.6
 next.y=lerpf(p.y,(.967 if g.input_router.held(&"crouch") else 1.676)+(sin(bob)*.026*v.length() if g.ride.enabled else 0.),minf(1.,dt*10.))
 view.position=next
 flakes.position=next+Y*3.1
 var n=clampi(floori(-next.z/18.),0,30)
 g.top.text="АС-001    /    БАЙКАЛ        •        СТОЯНКА        /        "+("ТЕПЛОВОЗ" if n==0 else "№ %02d    %s"%[n,g.TYPES[n]])+"      •      "+g.weather.label()
 g.tip.text=""
 g.info.text=""
 g.guidance(dt,"Байкал    /    Стоянка","B    Вернуться в поезд")
 if not g.watch.active and (next.z>-.7 or absf(next.x)<3.68):g.tip.text="["+g.input_router.binding_label(&"interact")+"]    Вернуться в поезд"
 if yard_test:
  g.hud.hide()
  frame+=1
  if frame==39:
   g.capture_frame("yard")
   view.position=Vector3(7.,1.59,-12.85)
   view.look_at(global_position+Vector3(0,2.2,-26.),Y)
  if frame==70:
   g.capture_frame("coach")
   view.position=Vector3(1.821,1.48,6.12)
   view.look_at(global_position+Vector3(0,2.181,0),Y)
  if frame==95:
   g.capture_frame("nose")
   view.position=Vector3(-6.,1.66,-564.)
   view.look_at(global_position+Vector3(0,2.13,-554.),Y)
  if frame==119:
   g.capture_frame("tail")
   view.position=Vector3(4.21,1.683,-3.44)
   view.look_at(global_position+Vector3(1.97,2.29,-4.89),Y)
  if frame==144:
   g.capture_frame("detail")
   view.position=Vector3(11.2,1.371,6.42)
   view.look_at(global_position+Vector3(0,2.324,-7.71),Y)
   view.fov=39.
  if frame==170:
   g.capture_frame("profile")
   show_yard(false)
   print("INTERIOR ",g.cam.current," CAR ",g.car)
   g.shutdown()

# The metal jacket is repeated per car. Small fittings have their own draw distance.
func rivet(p,side=false,size=.051):
 var r=Z*H if side else X*H
 part(p,Vector3(size*1.52,.021,size*1.52),DARK,r,1)
 var front=X*signf(p.x) if side else Z
 part(p+front*.016,Vector3(size,.03,size),BOLT,r,3)

func ice_lip(p,length,side,seed_value):
 # Irregular packed snow and short icicles on ledges.
 var dice=RandomNumberGenerator.new()
 dice.seed=seed_value
 var along=Z if side else X
 part(p,Vector3(.072,.027,length) if side else Vector3(length,.027,.072),"747e8d")
 var width=length/9.
 for i in 9:
  var q=p+along*(width*(i-4))
  var height=dice.randf_range(.021,.063)
  var size=Vector3(width*1.63,height,.096)
  if side:size=Vector3(.095,height,width*1.63)
  part(q+Y*height*.11,size,SNOW,Vector3.ZERO,2)
  if dice.randf()<.44:
   var fall=dice.randf_range(.048,.176)
   part(q-Y*fall*.459,Vector3(.021,fall,.021),"8896a8",X*PI,5)

func fittings(n):
 for s in [-1,1]:
  for j in 9:
   var z=-1.24-1.935*j
   var x=X*s
   var skirt=x*1.814+Z*z
   part(skirt+Y*.601,Vector3(.126,.57,1.908),"32363a",Z*s*.078)
   part(skirt+Y*.312,Vector3(.151,.054,1.923),RIM)
   part(skirt+Y*.906,Vector3(.157,.071,1.938),DARK)
   for k in [-1,1]:
    var latch=skirt+x*.084+Y*.755+Z*k*.644
    part(latch,Vector3(.037,.278,.087),IRON)
    part(latch+x*.026,Vector3(.064,.061,.142),RIM,X*H,3)
    rivet(latch+Y*.094+x*.017,true,.029)
    part(skirt+Y*1.15+Z*k*.899-x*.057,Vector3(.046,.609,.049),RIM,Z*s*.191)
    for h in [.416,1.522,3.54]:
     rivet(Vector3(s*(1.88 if h<.5 else 1.795 if h<2. else 1.843),h,z+k*.792),true,.042)
   # Armour at the eaves and long bolted strip over the faded livery.
   part(x*1.746+Y*3.556+Z*z,Vector3(.214,.297,1.916),"393e43",Z*s*.184)
   part(x*1.717+Y*3.767+Z*z,Vector3(.148,.285,1.922),IRON,Z*s*.61)
   part(x*1.454+Y*4.017+Z*z,Vector3(.15,.55,1.914),"3a3f44",Z*s*.936)
   part(x*1.824+Y*3.424+Z*z,Vector3(.136,.04,1.931),RIM)
   if j not in [0,8]:
    part(x*1.707+Y*2.235+Z*z,Vector3(.098,.089,1.913),IRON)
    part(x*1.708+Y*1.745+Z*z,Vector3(.103,.134,1.909),IRON)
    for k in [-1,1]:
     part(x*1.802+Y*2.842+Z*(z+k*.789),Vector3(.108,.904,.049),RIM)
    for h in [2.41,3.263]:
     part(x*1.798+Y*h+Z*z,Vector3(.135,.08,1.625),IRON)
     for dz in [-.625,0.,.625]:bolt(x*1.874+Y*h+Z*(z+dz),true)
   if j%2==0:
    ice_lip(x*1.784+Y*1.649+Z*z,1.875,true,103*j+n+6)
    ice_lip(x*1.857+Y*3.706+Z*z,1.913,true,97*j+n+13)
  for z in [-.658,-4.724,-8.97,-13.216,-17.302]:
   var p=Vector3(s*2.024,2.973,z)
   part(p,Vector3(.172,.841,.641),"383c40")
   for k in [-1,1]:
    part(p+Z*k*.303+X*s*.086,Vector3(.037,.865,.043),DARK)
    for h in [-.35,.35]:rivet(p+Vector3(s*.088,h,k*.249),true)
    part(Vector3(s*2.032,1.126,z+k*.246),Vector3(.134,1.289,.063),RIM)
    part(Vector3(s*2.048,2.019,z+k*.246),Vector3(.135,1.037,.066),RIM,Z*s*.219)
   for i in [-1,0,1]:
    part(p+Vector3(s*.09,i*.157,0),Vector3(.017,.088,.503),"792c28",X*s*.78)
   part(Vector3(s*2.028,2.003,z),Vector3(.155,1.064,.464),IRON,Z*s*.214)
   part(Vector3(s*1.652,3.866,z),Vector3(.257,1.486,.573),IRON,Z*s*.886)
   for i in [-1,0,1]:
    rivet(Vector3(s*(1.734-.29*i),3.964+.239*i,z),true)
   ice_lip(Vector3(s*2.11,3.402,z),.651,true,159+int(z*4))
  for j in 4:
   var z=-2.69-j*4.18
   for k in [-1,1]:
    var q=Vector3(s*1.921,2.284,z+k*1.424)
    part(q,Vector3(.126,.179,2.129),IRON,-X*k*.878)
    part(q+X*s*.065,Vector3(.017,.115,2.119),RIM,-X*k*.878)
    for a in [-1,0,1]:rivet(q+Vector3(s*.078,a*.639,k*a*.53),true,.041)
  if n<30:
   for j in 5:
    var p=Vector3(s*1.685,2.328,-17.766-j*.119)
    part(p,Vector3(.162,3.089,.065),DARK)
    part(p+X*s*.033,Vector3(.17,.8,.065),IRON,Z*s*.61)
   for h in [.832,1.23,3.448]:
    rod(Vector3(s*1.891,h,-17.455),Vector3(s*1.891,h,-18.484),.062,DARK,3)

func cab_details():
 for s in [-1,1]:
  # The angular hood shelters the recessed lights.
  part(Vector3(s*.596,4.259,.202),Vector3(.252,.978,1.024),IRON,Z*s*.48)
  part(Vector3(s*1.169,4.183,.114),Vector3(1.452,.174,1.162),IRON,-Z*s*.193)
  part(Vector3(s*1.174,4.286,.124),Vector3(1.468,.05,1.176),SNOW,-Z*s*.193)
  part(Vector3(s*1.718,3.981,.149),Vector3(.487,.341,1.341),IRON)
  for i in 3:
   var p=Vector3(s*(.339+.615*i),3.982,.68 if i<2 else .827)
   part(p,Vector3(.624,.244,.261),"42464b")
   for k in [-1,1]:rivet(p+Z*.139+X*.241*k)
   ice_lip(p+Vector3(0,.122,.129),.656,false,56+i)
  for step in range(6):
   var q=Vector3(s*(.56+.214*step),4.37-.042*step,.564)
   part(q,Vector3(.206,.235,.176),IRON,-Z*s*.185)
   bolt(q+Z*.094)
  for j in [-1,1]:
   var p=Vector3(s*.805,3.294+.369*j,.527-.077*j)
   part(p,Vector3(1.344,.072,.126),IRON,-X*.219)
   for i in [-1,0,1]:bolt(p+Vector3(.564*i,0,.071))
  for i in range(9):
   var stud=Vector3(s*1.696,2.87+.109*i,.484-.026*i)
   rivet(stud,false,.033)
  part(Vector3(s*1.566,3.31,.473),Vector3(.153,.991,.203),IRON,-X*.233)
  part(Vector3(s*1.75,2.561,.11),Vector3(.203,1.121,.858),IRON,-X*.312)
  for i in 3:
   var y=1.954+i*.358
   var p=Vector3(s*1.222,y,.931-i*.104)
   part(p,Vector3(1.132,.397,.136),"36393d",-X*.294)
   for k in [-1,1]:
    part(p+Vector3(k*.512,0,.087),Vector3(.063,.391,.052),RIM,-X*.294)
   for j in 4:rivet(p+Vector3(j*.287-.432,.121,.043),false,.044)
   ice_lip(p+Vector3(0,.188,.014),1.137,false,i*32+11)
  part(Vector3(s*.773,2.347,.822),Vector3(.139,1.207,.229),IRON,-X*.29)
  part(Vector3(s*1.272,1.62,1.021),Vector3(.659,.416,.145),DARK)
  part(Vector3(s*1.272,1.617,1.098),Vector3(.502,.254,.027),RUST,Vector3.ZERO,10)
  for i in 7:part(Vector3(s*1.272+.084*(i-3),1.621,1.134),Vector3(.02,.327,.036),RIM)
  for i in [-2,-1,0,1,2]:part(Vector3(s*1.272,1.623+i*.077,1.133),Vector3(.571,.019,.036),IRON)
  for k in [-1,1]:
   for j in [-1,1]:rivet(Vector3(s*1.272+.297*k,1.621+.168*j,1.109),false,.035)
  part(Vector3(s*1.278,1.817,.984),Vector3(.831,.064,.412),RIM)
  ice_lip(Vector3(s*1.277,1.864,1.182),.835,false,166)
  part(Vector3(s*1.835,.798,.626),Vector3(.187,.94,1.43),IRON,Vector3(.19,s*.094,0))
  rod(Vector3(s*1.923,1.428,.152),Vector3(s*1.968,.182,1.509),.111,IRON,0)
  for k in range(6):
   var z=.131+k*.213
   part(Vector3(s*1.933,.74+.16*(z-.66),z),Vector3(.026,.778,.046),RIM,X*.17)
   for h in [.45,.956]:rivet(Vector3(s*1.952,h+.151*(z-.66),z),true,.041)
  for h in [.462,.885,1.142]:
   rivet(Vector3(s*1.932,h,.71),true)
  ice_lip(Vector3(s*.961,1.342,1.061),1.903,false,16)
  for j in range(7):
   var a=j*.413
   var b=a+.413
   var p=Vector3(s*.407,1.552,1.051)
   rod(p+Vector3(s*.165*sin(a),-.25*sin(a),.142*cos(a)),p+Vector3(s*.165*sin(b),-.25*sin(b),.142*cos(b)),.052,DARK)
 # Layered glacis, inset number panel and coupler pocket.
 for i in [-1,1]:
  var p=Vector3(0,2.346+.287*i,.671-.073*i)
  part(p,Vector3(1.332,.079,.114),IRON,-X*.253)
  for j in range(7):rivet(p+Vector3((j-3)*.199,0,.068),false,.035)
 part(Vector3(0,1.779,.987),Vector3(1.317,.164,.366),IRON,-X*.22)
 ice_lip(Vector3(0,1.861,1.138),1.292,false,205)
 part(Vector3(0,1.558,1.149),Vector3(.52,.367,.138),DARK)
 part(Vector3(0,1.541,1.287),Vector3(.27,.296,.211),IRON)
 part(Vector3(.125,1.538,1.441),Vector3(.248,.229,.164),RIM)
 part(Vector3(-.112,1.534,1.477),Vector3(.106,.182,.238),DARK)
 for i in [-1,1]:
  part(Vector3(i*.107,4.378,.876),Vector3(.018,.32,.022),DARK)
 part(Vector3(0,4.378,.876),Vector3(.378,.014,.017),DARK)

func ridges():
 var noise=FastNoiseLite.new()
 noise.seed=5177
 noise.frequency=.022
 noise.fractal_octaves=6
 noise.fractal_gain=.36
 noise.fractal_type=FastNoiseLite.FRACTAL_RIDGED
 var stone=StandardMaterial3D.new()
 stone.cull_mode=BaseMaterial3D.CULL_DISABLED
 stone.vertex_color_use_as_albedo=true
 stone.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for s in [-1,1]:
  for strip in 8:
   var mesh_builder=SurfaceTool.new()
   mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
   var last=[]
   for i in 241:
    var row=[]
    var z=156.-(strip*240+i)*.475
    for j in 51:
     var x=38.+j*2.
     var ridge=sin(PI*j/50.)
     var n=noise.get_noise_2d(x*.66,z*.89)
     var h=-4.+ridge*(17.+n*13.+5.*cos(z*.083)+6.*sin(z*.036+s))
     var p=Vector3(s*x,h,z)
     row.append(p)
     if i>0 and j>0:
      var normal=(p-row[j-1]).cross(p-last[j]).normalized()*s
      var bright=clampf(.42*normal.z+.3*normal.x+.34*absf(normal.y)+.013*h,.0,1.)
      var c=Color("21314a").lerp(Color("7d93ad"),bright*bright)
      mesh_builder.set_color(c)
      for v in [last[j-1],last[j],p,last[j-1],p,row[j-1]]:mesh_builder.add_vertex(v)
    last=row
   var obj=MeshInstance3D.new()
   obj.mesh=mesh_builder.commit()
   obj.material_override=stone
   obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   obj.visibility_range_end=269.
   add_child(obj)

func clouds():
 var m=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code="""shader_type sky;
 uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
 uniform float daylight=0.65;
 uniform float dusk=0.15;
 uniform float storm=0.5;
 uniform float drift=0.;
 uniform float orbit=2.3;
 void sky(){
  vec3 ray=EYEDIR;
  vec2 p=ray.xz/(max(ray.y,0.)+.28);
  p.x+=drift;
  float veil=texture(pat,p*.08).r;
  float small=texture(pat,p*.34+vec2(.17*drift,.0)).r;
  float bank=texture(pat,p*.039).r;
  float grad=smoothstep(.02,.53,ray.y);
  float cloud=smoothstep(.24,.76,.41*veil+.22*small+.37*bank);
  vec3 horizon=mix(vec3(.44,.49,.59),vec3(.18,.22,.32),cloud);
  vec3 day=mix(horizon,vec3(.041,.094,.21)+vec3(.18,.19,.23)*(1.-cloud),grad);
  vec3 night=mix(vec3(.046,.065,.111),vec3(.004,.009,.027),grad)*(.64+.63*cloud);
  vec3 base=mix(night,day,daylight);
  float veil2=clamp(cloud*.67+storm*.67,0.,1.);
  vec3 sun=normalize(vec3(cos(orbit),sin(orbit)*.78,-.31));
  float facing=max(0.,dot(ray,sun));
  float moon=max(0.,dot(ray,-sun));
  vec2 stars_uv=(p-vec2(drift,0.))*125.;
  float seed=fract(sin(dot(floor(stars_uv),vec2(13.44,43.53)))*43259.71);
  float stars=step(.987,seed)*(1.-smoothstep(.0,.195,length(fract(stars_uv)-.5)))*grad*(1.-daylight);
  base+=vec3(1.,.34,.105)*dusk*(.36+.7*facing)*(1.-grad);
  base+=vec3(1.,.69,.36)*(5.*smoothstep(.99935,.99963,facing)+.91*pow(facing,22.))*(1.-veil2);
  base+=vec3(.56,.73,1.)*(.92*smoothstep(.99929,.99955,moon)+.12*pow(moon,27.)+stars)*(1.-veil2);
  COLOR=mix(base,vec3(.255,.293,.36)*(.18+.82*daylight),storm*storm*.79);
 }"""
 m.shader=shader
 m.set_shader_parameter("pat",pat)
 return m

func rear():
 var p=-Z*17.901
 part(p+Y*2.15,Vector3(1.624,2.428,.128),IRON)
 part(p+Y*2.13-Z*.071,Vector3(1.407,2.32,.081),DARK)
 for s in [-1,1]:
  var x=X*s
  part(p+x*.314+Y*2.122-Z*.132,Vector3(.611,2.231,.084),"363b3e")
  for y in [1.251,1.832,2.92]:
   part(p+x*.316+Y*y-Z*.193,Vector3(.584,.086,.057),RIM)
   for k in [-1,1]:bolt(p+x*(.314+.213*k)+Y*y-Z*.231)
  part(p+x*.314+Y*2.556-Z*.191,Vector3(.413,.396,.061),DARK)
  for j in 4:part(p+x*.314+Y*(2.416+j*.093)-Z*.246,Vector3(.369,.051,.041),IRON)
  part(p+x*.832+Y*2.194-Z*.074,Vector3(.161,2.36,.133),RIM)
  for j in 9:bolt(p+x*.832+Y*(1.15+j*.269)-Z*.151)
  var lamp_pos=p+x*1.268+Y*2.453
  part(lamp_pos,Vector3(.462,.456,.34),IRON)
  part(lamp_pos-Z*.168,Vector3(.356,.115,.356),DARK,X*H,1)
  part(lamp_pos-Z*.239,Vector3(.262,.048,.262),RUST,X*H,41)
  for j in [-1,0,1]:part(lamp_pos-Z*.272+Y*.083*j,Vector3(.328,.017,.024),RIM)
  part(lamp_pos+Y*.236,Vector3(.524,.046,.483),RIM)
  for h in [1.035,3.346,3.713]:
   part(p+Y*h+x*.879,Vector3(1.679,.134,.187),IRON)
   ice_lip(p+Y*(h+.068)+x*.879-Z*.083,1.646,false,int(h*83))
  rod(p+x*.615+Y*.341-Z*.325,p+x*.615+Y*1.9-Z*.325,.051,BOLT)
  for y in [.342,1.135,1.901]:rod(p+x*.615+Y*y-Z*.325,p+x*.615+Y*y,.042,RIM)
  for j in 3:part(p+x*1.27+Y*(1.542+j*.14)-Z*.019,Vector3(.422,.078,.073),RUST,Z*.52)
 part(p+Y*.791,Vector3(3.616,.456,.27),IRON)
 for j in 4:
  part(p+Y*(.37+j*.192)-Z*.282,Vector3(1.28,.071,.382),RIM)
  part(p+Y*(.41+j*.192)-Z*.293,Vector3(1.26,.021,.38),SNOW)
 label_at("30   /   БАЙКАЛ",p+Y*3.543-Z*.062,PI,.169)

func flurries():
 # Long, translucent plumes that follow the ballast instead of the camera.
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode blend_mix,unshaded,cull_disabled,depth_draw_never;
 uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
 varying vec3 pt;
 void vertex(){pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){
  vec2 uv=vec2(pt.z*.039+TIME*.118,pt.y*.41+TIME*.018);
  float veil=texture(pat,uv*.19).r*.52+texture(pat,uv*.63).r*.33+texture(pat,uv*2.3).r*.15;
  float fade=(1.-smoothstep(.0,.84,pt.y))*smoothstep(.0,.158,pt.y);
  ALBEDO=vec3(.39,.46,.56);
  ALPHA=smoothstep(.22,.75,veil)*fade*.37*smoothstep(.04,.18,UV.x)*(1.-smoothstep(.82,.99,UV.x));
 }"""
 var mist=ShaderMaterial.new()
 mist.shader=shader
 mist.set_shader_parameter("pat",pat)
 for s in [-1,1]:
  for j in 23:
   var mesh=MeshInstance3D.new()
   mesh.mesh=QuadMesh.new()
   mesh.mesh.size=Vector2(36.,.99)
   mesh.position=Vector3(s*2.175,.404,-11.-24.*j)
   mesh.rotation.y=H
   mesh.material_override=mist
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   mesh.visibility_range_end=108.
   add_child(mesh)

# The inspection camera always restores the player's standing position.
var touring=false
var elapsed=0.
var previous_pose:Transform3D
var previous_fov=54.
var recording=false

func tour_start():
 previous_pose=view.transform
 previous_fov=view.fov
 elapsed=0.
 touring=true
 g.hud.hide()

func tour_stop():
 if not touring:return
 touring=false
 view.transform=previous_pose
 view.fov=previous_fov
 g.hud.visible=g.ui_on

func tour_move(dt):
 elapsed+=dt
 var t=elapsed
 if recording:
  frame+=1
  t=maxf(0.,(frame-8)/24.)
  if frame>=9 and frame<=392:
   var shot=get_viewport().get_texture().get_image()
   shot.save_jpg(ProjectSettings.globalize_path("res://../../work/yard15/%04d.jpg"%(frame-9)),.97)
 if t>=16.:
  tour_stop()
  if recording:
   show_yard(false)
   g.shutdown()
  return
 var eye:Vector3
 var target:Vector3
 if t<6.:
  var a=lerpf(.18,1.19,t/6.)
  eye=Vector3(sin(a)*8.32,1.14+.7*t/6.,cos(a)*8.32)
  target=Vector3(.0,2.218,-.74-t*.586)
  view.fov=45.
 elif t<10.:
  var u=(t-6.)/4.
  eye=Vector3(4.052,1.36+1.22*u,-1.69-u*6.66)
  target=Vector3(1.81,2.054+.6*u,eye.z-2.37)
  view.fov=52.
 elif t<13.:
  var u=(t-10.)/3.
  eye=Vector3(6.45,3.8-u*1.56,-14.5-u*5.25)
  target=Vector3(1.25,2.132,eye.z-4.)
  view.fov=44.
 else:
  var u=(t-13.)/3.
  eye=Vector3(10.47+u*2.99,1.095+u*1.05,6.51)
  target=Vector3(0,2.306,-7.01)
  view.fov=38.
 view.position=eye
 view.look_at(global_position+target,Y)
 flakes.position=eye+Y*3.1
