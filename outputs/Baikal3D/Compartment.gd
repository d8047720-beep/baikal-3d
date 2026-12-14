extends "res://Counter.gd"
# A separate compartment for the title camera. No player inventory or save state.
var glass=ShaderMaterial.new()
var lamp
var cup
var portable
var offset=Vector2.ZERO
var card
var warm
var grain
var palette={}

func make_scene(train):
 game=train
 position=Vector3(0,70.,0)
 camera=Camera3D.new()
 add_child(camera)
 camera.fov=47.
 camera.near=.02
 camera.far=9.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("080e13")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("9fbacf")
 env.ambient_light_energy=.39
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
 desk()
 lantern()
 for spot in [[.647,.532,.39,.39],[.01,.12,1.26,.53],[1.107,.124,.63,.54],[1.18,.61,.8,.58],[.135,.65,.95,.66],[.475,.565,.165,.099]]:
  shadow(spot)
 light(Vector3(.5,1.66,.08),"a6d9ff",1.24,2.3)
 light(Vector3(.05,1.34,.9),"698795",.37,2.1)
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
 window.position=Vector3(.556,1.603,-.35)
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

func desk():
 for i in 9:
  var z=-.098+.143*i
  plate(Vector3(.14,.751,z),Vector3(3.43,.067,.141),["704428","704831","68412b"][i%3],true)
  for x in [-.71,1.27]:
   piece(Vector3(x,.785,z),Vector3(.013,.003,.013),BLACK,1)
 portable=preload("res://Counter.gd").new()
 add_child(portable)
 portable.game=game
 portable.camera=Camera3D.new()
 portable.add_child(portable.camera)
 portable.radio()
 for child in portable.get_children():
  if child is StaticBody3D or child is Label3D and child.position.y>.36:child.hide()
  if child is StaticBody3D:child.collision_layer=0
 portable.position=Vector3(-.046,.996,.092)
 portable.rotation.y=.264
 portable.scale=Vector3.ONE*.642
 portable.radio_pose(648.,.46,1)
 cup=Node3D.new()
 add_child(cup)
 cup.position=Vector3(.647,.926,.532)
 cup.scale=Vector3.ONE*1.8
 cup.rotation.y=-.31
 game.sleeper.make_mug(cup)
 cup.get_node("Steam").scale=Vector3.ONE*1.59
 for i in 3:
  var book=Node3D.new()
  add_child(book)
  book.position=Vector3(1.19,.816+.058*i,.626)
  book.rotation.y=-.205+.171*i
  var cover=["623024","443323","2c3b37"][i]
  plate(Vector3.ZERO,Vector3(.427,.047,.31),"b79a6f",false,book)
  for s in [-1,1]:plate(Y*.026*s,Vector3(.445,.008,.328),cover,false,book)
  plate(X*-.217,Vector3(.019,.059,.325),cover,false,book)
  for j in 4:plate(Vector3(-.14+j*.019,0,.156),Vector3(.008,.047,.004),"8c6034",false,book)
 card=Node3D.new()
 add_child(card)
 card.position=Vector3(.134,.795,.645)
 card.rotation.y=-.258
 plate(Vector3.ZERO,Vector3(.573,.016,.393),"423327",false,card)
 piece(Y*.01,Vector3(.534,.005,.354),"cfb383",0,Vector3.ZERO,card)
 for s in [-1,1]:
  var line=piece(Vector3(s*.129,.015,0),Vector3(.012,.002,.435),"916648",0,Y*(s*1.04),card)
  line.scale.z=.312
 var note=label("Диме",Vector3.ZERO,.05,"432e20")
 note.reparent(card,false)
 note.rotation=Vector3(-PI*.5,0,.084)
 note.position=Vector3(0,.019,.016)
 var font=SystemFont.new()
 font.font_names=PackedStringArray(["Segoe Script","Georgia"])
 note.font=font
 for j in 2:
  var pencil=piece(Vector3(-.25+j*.021,.021,-.021),Vector3(.014,.431,.014),"803122" if j==0 else "b7863c",1,X*1.57+Y*.186,card)
  pencil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 for j in 2:
  var sugar=piece(Vector3(.45+.047*j,.808,.57-.021*j),Vector3.ONE*.042,"d8cba8",0,Y*(.48+j*.55))
  sugar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func lantern():
 lamp=Node3D.new()
 add_child(lamp)
 lamp.position=Vector3(1.107,.787,.124)
 for row in [[.05,.324,.09,BLACK],[.112,.294,.079,"613825"],[.159,.322,.027,BRASS],[.182,.263,.029,BLACK],[.483,.267,.042,BLACK],[.515,.35,.027,"5d3925"],[.547,.252,.049,BLACK],[.594,.186,.078,"4d3830"],[.643,.209,.022,BLACK]]:
  piece(Y*row[0],Vector3(row[1],row[2],row[1]),row[3],1,Vector3.ZERO,lamp).mesh=cylinder
 for i in 14:
  var angle=i*TAU/14.
  piece(Vector3(.095*sin(angle),.591,.095*cos(angle)),Vector3(.027,.042,.013),BLACK,0,Y*angle,lamp)
 for s in [-1,1]:
  piece(Vector3(.155*s,.323,0),Vector3(.034,.401,.034),"533e2d",1,Vector3.ZERO,lamp)
  piece(Vector3(.136*s,.559,0),Vector3(.019,.346,.019),EDGE,1,Z*(.27*s),lamp)
  piece(Vector3(.104*s,.754,0),Vector3(.013,.177,.013),EDGE,1,Z*(.79*s),lamp)
  piece(Vector3(.191*s,.36,0),Vector3(.018,.056,.046),BRASS,2,Vector3.ZERO,lamp)
 piece(Y*.814,Vector3(.109,.013,.013),EDGE,0,Vector3.ZERO,lamp)
 var bulb=piece(Y*.333,Vector3(.206,.337,.206),"+ffad50",2,Vector3.ZERO,lamp)
 bulb.material_override.emission_energy_multiplier=4.2
 for j in 8:
  var a=TAU*j/8
  piece(Vector3(.108*sin(a),.341,.108*cos(a)),Vector3(.008,.321,.008),BLACK,1,Vector3.ZERO,lamp)
 for h in [.227,.373,.459]:
  var ring=MeshInstance3D.new()
  lamp.add_child(ring)
  ring.mesh=TorusMesh.new()
  ring.mesh.inner_radius=.108
  ring.mesh.outer_radius=.115
  ring.material_override=mat("674326")
  ring.position.y=h
 warm=light(lamp.position+Vector3(-.057,.332,.014),"ff943e",3.,1.62)
 var halo=MeshInstance3D.new()
 halo.mesh=QuadMesh.new()
 halo.mesh.size=Vector2(1.27,1.27)
 halo.position=lamp.position+Vector3(0,.338,.186)
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
 void fragment(){
 vec2 p=UV-.5;
 float r=length(p);
 ALBEDO=vec3(1.,.338,.065);
 ALPHA=.62*exp(-r*12.)*(1.-smoothstep(.36,.5,r));
 }"""
 halo.material_override=ShaderMaterial.new()
 halo.material_override.shader=shader
 add_child(halo)

func shadow(spot):
 var o=MeshInstance3D.new()
 o.mesh=QuadMesh.new()
 o.mesh.size=Vector2(spot[2],spot[3])
 o.rotation.x=-PI*.5
 o.position=Vector3(spot[0],.7857,spot[1])
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="""shader_type spatial;
 render_mode unshaded,cull_disabled,depth_draw_never;
 void fragment(){
 ALBEDO=vec3(.023,.011,.004);
 ALPHA=.79*(1.-smoothstep(.15,.5,length(UV-.5)));
 }"""
 o.material_override=m
 add_child(o)

func animate(t,dt,cursor):
 offset=offset.lerp(cursor,1.-exp(-dt*3.))
 var sway=sin(t*1.61)+.31*cos(t*4.38)
 var motion=1. if game.ride.enabled else 0.
 sway*=motion
 camera.position=Vector3(.028*offset.x+.009*sway,1.437-.021*offset.y+.006*motion*sin(2.31*t),2.057+.04*motion*cos(t*.27))
 camera.rotation=Vector3(-.175-.008*offset.y,-.014*offset.x,.004*sway)
 var shimmer=1.+.037*sin(14.*t)+.015*cos(31.*t)+.074*sin(4.4*t)
 glass.set_shader_parameter("run",t)
 glass.set_shader_parameter("pulse",shimmer)
 warm.light_energy=2.27*shimmer
 cup.get_node("Spoon").rotation.z=.029*sin(t*6.)+.014*sin(t*17.)
 portable.needle.position.x=.21+.004*sin(t*12.)
