extends "res://Counter.gd"
# A separate compartment for the title camera. No player inventory or save state.
var glass=ShaderMaterial.new()
var intruder
var offset=Vector2.ZERO
var red
var rim
var ice
var grain
var palette={}
var last_beat=-1
var noise=AudioStreamPlayer.new()

func make_scene(train):
 game=train
 position=Vector3(0,70.,0)
 camera=Camera3D.new()
 add_child(camera)
 camera.fov=36.
 camera.near=.02
 camera.far=9.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("080e13")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("9fbacf")
 env.ambient_light_energy=.08
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 camera.environment=env
 grain=Shader.new()
 grain.code="""shader_type spatial;
 uniform vec3 tint:source_color;
 uniform float wood;
 uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
 varying vec3 p;
 void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){
 vec2 uv=vec2(p.x+.42*p.z,p.z*.74+p.y);
 float a=texture(pat,uv*vec2(1.6,2.4)).r;
 float n=texture(pat,uv*38.).r;
 float b=texture(pat,uv*vec2(2.2,5.+wood*25.)+vec2(.14,a*.38)).r;
 float pits=smoothstep(.68,.84,n*.5+.52*b);
 ALBEDO=tint*(.27+.54*a+.57*b+.49*n)+vec3(.082,.045,.02)*pits;
 ROUGHNESS=.45+.27*b+.16*a;
 METALLIC=.41*(1.-wood);
 }"""
 wall()
 car=self
 intruder=preload("res://Sanka.gd").new()
 intruder.setup(self,"Burned")
 intruder.dress(-1)
 intruder.scale=Vector3.ONE*1.14
 intruder.gaiter.hide()
 for obj in intruder.find_children("*","MeshInstance3D",true,false):
  if not obj.mesh:continue
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if mat is ShaderMaterial and mat.get_shader_parameter("wool")==true:
    mat.set_shader_parameter("dye",Vector3(.018,.014,.012))
 red=light(Vector3(.72,1.68,-.52),"ff280d",1.3,1.24)
 rim=light(Vector3(.052,1.68,-.703),"8acbff",2.,1.02)
 light(Vector3(-.33,1.31,.11),"88b9c9",.31,1.3)
 add_child(noise)
 animate(0.,0.,Vector2.ZERO)

func plate(p,d,col,wood=false,parent=null,rot=Vector3.ZERO):
 var code=col+str(wood)
 if not palette.has(code):
  var m=ShaderMaterial.new()
  m.shader=grain
  m.set_shader_parameter("tint",Color(col))
  m.set_shader_parameter("wood",float(wood))
  m.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
  palette[code]=m
 var part=game.mesh(self if not parent else parent,p,d,palette[code])
 part.rotation=rot
 return part

func wall():
 plate(Vector3(-1.35,1.48,-.32),Vector3(2.,2.55,.09),"1b2626")
 plate(Vector3(1.77,1.45,-.32),Vector3(.58,2.71,.11),"253639")
 plate(Vector3(.58,.667,-.27),Vector3(2.02,.746,.091),"354340")
 var window=MeshInstance3D.new()
 add_child(window)
 window.mesh=QuadMesh.new()
 window.mesh.size=Vector2(1.93,1.183)
 window.position=Vector3(.556,1.603,-1.34)
 window.mesh.size=Vector2(4.,2.44)
 glass.shader=Shader.new()
 glass.shader.code=FileAccess.get_file_as_string("res://pass.gdshader")
 glass.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
 window.material_override=glass
 for y in [1.052,2.153]:
  for k in 4:
   plate(Vector3(.54,y-.031*k,-.255+.03*k),Vector3(2.02,.048,.077),["111718","394443","262f31","604530"][k],k==3)
  for j in 17:disk(Vector3(-.368+.114*j,y-.053,-.183),.022,.024,EDGE)
 for side in [-.396,1.477]:
  for j in 4:
   plate(Vector3(side+.029*j,1.6,-.239+.017*j),Vector3(.043,1.24,.099),["31383b","6a5741","1c2325","34403b"][j])
  for i in 12:disk(Vector3(side+.067,1.049+.101*i,-.133),.024,.027,BRASS)
 plate(Vector3(.56,1.08,-.113),Vector3(2.14,.033,.297),"5c3b25",true)
 for j in 3:
  var y=1.932+.092*j
  plate(Vector3(.523,y,-.169),Vector3(2.12,.084,.057),"202d31",false,null,X*.22)
  plate(Vector3(.523,y-.028,-.136),Vector3(2.12,.009,.012),"6e5f4e")
  for x in [-.24,.648,1.33]:disk(Vector3(x,y,-.128),.022,.019,BRASS)
 for x in [-.2,1.283]:
  plate(Vector3(x,1.511,-.235),Vector3(.031,.927,.047),"20282a")
  plate(Vector3(x+.014,1.511,-.212),Vector3(.007,.936,.013),"665645")
 for i in 19:
  var x=-.225-i*.064
  piece(Vector3(x,1.564,-.084+.035*cos(i*2.)),Vector3(.127,1.581,.117),"392b24" if i%2 else "251e1a",1)
 for i in 3:
  piece(Vector3(1.437+.051*i,1.445,-.069),Vector3(.043,1.93,.043),BRASS if i==0 else BLACK,1)

 ice=MeshInstance3D.new()
 add_child(ice)
 ice.mesh=QuadMesh.new()
 ice.mesh.size=Vector2(1.93,1.183)
 ice.position=Vector3(.556,1.603,-.285)
 var film=ShaderMaterial.new()
 film.shader=Shader.new()
 film.shader.code=FileAccess.get_file_as_string("res://frostglass.gdshader")
 film.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
 ice.material_override=film
 for y in [1.257,1.744]:
  plate(Vector3(.32,y,-.19),Vector3(1.55,.087,.048),"262f33")
  plate(Vector3(.32,y+.026,-.157),Vector3(1.55,.009,.014),"583928")
  for i in 11:disk(Vector3(-.2+i*.079,y,-.157),.017,.021,EDGE)
 for x in [-.015,.026,.555]:
  plate(Vector3(x,1.51,-.194),Vector3(.024,1.23,.04),"28292b")
  for y in [1.207,1.815]:
   plate(Vector3(x,y,-.172),Vector3(.04,.081,.017),"5b4130")
   disk(Vector3(x,y,-.154),.018,.021,EDGE)

func animate(t,dt,cursor):
 var ride=1. if game.ride.enabled else 0.
 offset=offset.lerp(cursor*ride,1.-exp(-dt*2.7))
 var sway=ride*(sin(t*1.6)+.28*sin(t*4.2))
 camera.position=Vector3(-.166+.024*offset.x+.006*sway,1.502-.017*offset.y,.49+.018*ride*sin(.48*t))
 camera.rotation=Vector3(.003-.01*offset.y,-.295-.017*offset.x,-.036+.005*sway)
 var phase=fposmod(t,16.)
 var strike=smoothstep(5.98,6.17,phase)*(1.-smoothstep(6.6,8.2,phase))
 var gone=phase>=10.3 and phase<13.45
 intruder.visible=not gone
 var bump=maxf(0.,phase-6.12)
 camera.rotation.z+=ride*.028*sin(bump*42.)*exp(-bump*9.)
 var beat=1 if phase<6.12 else 2 if phase<10.36 else 3
 if beat!=last_beat:
  last_beat=beat
  if beat>1 and game.vol>-50 and DisplayServer.get_name()!="headless":
   noise.stream=game.voice.clip("slam" if beat==2 else "roof")
   noise.pitch_scale=.69 if beat==2 else .81
   noise.volume_db=game.vol-4.
   noise.play()
 if game.vol<-50:noise.stop()
 var flash=.63+.16*sin(2.31*t)+.06*sin(12.6*t)+.48*strike
 var dark=smoothstep(9.84,10.26,phase)*(1.-smoothstep(10.85,11.65,phase))
 dark+=smoothstep(13.13,13.4,phase)*(1.-smoothstep(13.56,14.1,phase))
 get_parent().menu.vignette.set_shader_parameter("blackout",dark)
 red.light_energy=flash*1.83*(1.-dark)
 rim.light_energy=(1.11+.18*cos(t*.76))*(1.-dark)
 glass.set_shader_parameter("run",t)
 glass.set_shader_parameter("pulse",1.-dark)
 ice.material_override.set_shader_parameter("run",t)
 ice.material_override.set_shader_parameter("heat",flash*(1.-dark))
 intruder.position=Vector3(.456+.018*sin(.83*t),1.507+.013*cos(t*1.7),-.685+.055*strike+.014*cos(1.37*t))
 intruder.face(dt,Vector3(-.165+.08*sin(1.15*t),-.66+.13*cos(t*.79),-.16+.12*sin(.64*t)),.56+.34*strike+.11*sin(t*3.))
 for side in [-1,1]:
  var hand=Vector3((.14 if side==1 else -.299),-.10+.034*side+.022*sin(2.*t+side),(-.365-intruder.position.z)/1.14)
  intruder.reach_arm(".L" if side==1 else ".R",hand,Vector3(side*.41,-.24,.02),Quaternion.from_euler(Vector3(-.4,.15*side,.17*side)))
