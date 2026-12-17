extends Node3D

const TYPES = ["Кабина","Кухня","Радиорубка","Экипаж","Генераторная","Мастерская","Запчасти","Инструменты","Жилой","Жилой","Жилой","Провизия","Запасы воды","Командный","Столовая","Жилой","Лазарет","Жилой","Отопление","Топливо","Багаж","Жилой","Жилой","Резерв","Оборудование","Электрощитовая","Жилой","Жилой","Наблюдение","Карантин","Посадочный"]
var character_quality=1
var weather=preload("res://Weather.gd").new()
var roster=preload("res://Roster.gd").new()
var chapter=preload("res://Chapter.gd").new()
var passage=preload("res://Passage.gd").new()
var yard
var lining
var sleeper
var player=CharacterBody3D.new()
var journey_audio=preload("res://JourneyAudio.gd").new()
var cam=Camera3D.new()
var watch=preload("res://Watch.gd").new()
var intro
var voice=preload("res://Voice.gd").new()
var phone_note=preload("res://PhoneNote.gd").new()
var ride=preload("res://Ride.gd").new()
var torch=SpotLight3D.new()
var aim=RayCast3D.new()
const InputRouterScript=preload("res://InputRouter.gd")
var input_router=InputRouterScript.new()
var player_settings:RefCounted
var control_panel
var pause_panel
var pause_restore:Dictionary={}
var pause_exit_pending:=false
var controls_restore:Dictionary={}
var camera_turn_pending:=false
var standing_eye_height:=1.61
var hud=CanvasLayer.new()
var spoken_line: Label
var top:Label
var tip:Label
var info:Label
var modal:Label
var root:Node3D
var car=15
var loaded={}
var batch={}
var proto=[]
var mats={}
var metal:ShaderMaterial
var power=true
var tea=false
var cup=false
var sips=0
var sweet=false
var blanket=17
var repaired=false
var timer=0.0
var hands=preload("res://Hands.gd").new()
var bob=0.0
var yaw=.22
var pitch=-.122
var crouch=false
var running=true
var pines=Node3D.new()
var amb=AudioStreamPlayer.new()
var knock=AudioStreamPlayer.new()
var vol=-12.0
var check=false
var frames=0
var bench_start=0
var doors={}
var door_open={}
var mechanism_motion=preload("res://MechanismMotion.gd").new()
var seated=false
var sitmix=0.
var saved_yaw=0.
var saved_pitch=0.
var talk_index=0
var tunnel=0.
var breach
var result=""
var intro_on=true
var ui_on=true
var notebook=preload("res://Notebook.gd").new()
var place=""
var task=""
var place_age=0.
var task_age=0.
var heading
var objective_line

func guidance(dt,location,job=""):
 if watch.active and not watch.outside():
  heading.text=watch.requests.title
  if not heading.has_meta("tracking"):
   heading.add_theme_font_size_override("font_size",19)
   heading.set_meta("tracking",true)
  heading.modulate=Color("f3c27b")
  objective_line.text=watch.requests.prompt_line
  objective_line.modulate=Color.WHITE
  top.visible=Input.is_key_pressed(KEY_ALT)
  return
 if location!=place:
  place=location
  place_age=0.
 if task!=job:
  task=job
  task_age=0.
 place_age+=dt
 task_age+=dt
 var detail=Input.is_key_pressed(KEY_ALT)
 top.visible=detail or tunnel>0 and chapter.mode=="" and not (yard and yard.active)
 if not detail and job.ends_with(" в №%02d"%car):job=job.trim_suffix(" в №%02d"%car)
 heading.text=place
 heading.modulate.a=0. if top.visible else 1.-smoothstep(2.,3.,place_age)
 objective_line.text=job
 objective_line.modulate.a=1. if detail else 1.-smoothstep(4.,5.,task_age)
 if detail and chapter.enabled and chapter.mode=="" and not (yard and yard.active):
  objective_line.text+="    ·    "+chapter.objective()[2]

func seat():
 if not seated and (car!=15 or absf(player.position.z-1.96*watch.RATIO)>2.35):
  announce("Подойди к столику в середине вагона №15.")
  return
 seated=not seated
 if seated:
  saved_yaw=yaw
  saved_pitch=pitch
  yaw=.098
  pitch=-.078
  announce("E   поговорить с Санькой     •     Пробел   встать")
 else:
  yaw=saved_yaw
  pitch=saved_pitch
  if timer<=0:announce("Снова в проходе.",1.5)
func talk():
 tea=power
 update_all()
 var lines=["Санька    /    «Тебе как всегда? Покрепче и без сахара?»","Дима    /    «Кристинка кладёт две ложки. Даже когда сахара на дне одна».","Санька    /    «Маяк на письме тоже она нарисовала?»","Дима    /    «Угу. Велела искать её на вокзале. В столовой, у батареи».","Санька    /    «Найдём, Дим. Давай пока чай не остыл»."]
 var line_id="tea"+str(talk_index%lines.size())
 if line_id in ["tea0","tea2","tea4"]:
  speak_near(line_id,"Sanka",Vector3(1.0,1.30,1.96))
 else:voice.say(line_id)
 announce(lines[talk_index%lines.size()],6)
 talk_index+=1
 if talk_index<=5:chapter.save()
 if talk_index==5 and power and result=="":breach.pending=maxf(5.,voice.stream.get_length()+.46)

var checked=false
var got_letter=false
var selected=""
var current_hint=""
var notes=[]
const DARK="202728"
const BRASS="a4814d"
const STEEL="596263"
const GREEN="294440"
const CREAM="afa48b"
const WOOD="6c4633"
const RED="823e31"
const BLACK="141d1c"

func speak_near(id,speaker,fallback=Vector3.ZERO):
 var actor=loaded.get(car)
 var visible_actor=actor.get_node_or_null(speaker) if is_instance_valid(actor) else null
 var point=fallback if fallback!=Vector3.ZERO else Vector3(1.03,1.45,watch.center(car))
 if is_instance_valid(visible_actor):point=visible_actor.global_position+Vector3.UP*1.25
 voice.say_at(id,point)

func paint(c):
 if not mats.has(c):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(c)
  m.roughness=.76
  if c in ["ffbb65","b4cfbf","ff572d","78d697"]:
   m.emission_enabled=true
   m.emission=Color(c)
   m.emission_energy_multiplier=1.2
  elif c in ["836948","bf925a"]:
   m.metallic=.63
   m.roughness=.41
  mats[c]=m
 return mats[c]

func setup_material():
 var sh=Shader.new()
 sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float glow = 0.;
uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
varying vec3 P;
varying vec3 tint;
varying vec3 world_normal;
varying float surface_id;
void vertex(){
 P=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 tint=COLOR.rgb;
 world_normal=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
 surface_id=floor(COLOR.a*8.+.5);
}
void fragment(){
 vec3 n=world_normal;
 vec2 uv=vec2(P.x+P.z*.71,P.y+P.z*.14-P.x*.11);
 float f=texture(pat,uv*.73).r;
 float grit=texture(pat,uv*6.).r;
 float stain=texture(pat,uv*vec2(2.,.24)).r;
 float wear=smoothstep(.57,.84,stain*.45+f*.42+grit*.26);
 vec3 base=mix(tint,vec3(.23,.115,.058),wear*.47);
 ALBEDO=base*(.55+f*.56+grit*.38)*(.6+.4*smoothstep(0.,.32,P.y));
 float dist=length((P-vec3(-2.23,1.49,1.5))*vec3(1.,.75,1.));
 float warm=pow(max(0.,1.-dist/1.94),2.);
 EMISSION=base*vec3(2.4,1.12,.34)*glow*warm;
 ROUGHNESS=.52+.43*f;
 METALLIC=.13;
 // Project along the dominant face to keep planks and fibres in physical units.
 vec2 q=n.y>.66?P.zx:(n.x>n.z?P.zy:P.xy);
 if(surface_id>.5 && surface_id<1.5){
  float fibre=texture(pat,q*vec2(13.,29.)).r;
  float nap=texture(pat,q*2.7).r;
  float thread=sin(q.x*483.)*sin(q.y*519.);
  float fade=1.-smoothstep(.002,.011,max(length(dFdx(q)),length(dFdy(q))));
  ALBEDO=tint*(.61+.62*nap+.29*fibre+fade*.055*thread);
  ROUGHNESS=.89+.09*fibre;
  METALLIC=0.;
  SPECULAR=.12;
 }else if(surface_id>1.5 && surface_id<2.5){
  float wave=texture(pat,q*vec2(.81,2.4)).r;
  float grain=texture(pat,vec2(q.x*.64,q.y*14.+wave*.91)).r;
  ALBEDO=tint*(.38+.86*grain+.39*wave+.19*grit);
  ROUGHNESS=.53+.31*grain;
  METALLIC=0.;
 }else if(surface_id>2.5 && surface_id<3.5){
  ALBEDO=tint*(.84+.3*grit);
  ROUGHNESS=.93;
  METALLIC=0.;
 }else if(surface_id>3.5){
  METALLIC=.69;
  ROUGHNESS=.27+.31*f;
 }
 // Mirror the quadrants of the train's material atlas at their seams.
 bool cloth=surface_id>.5 && surface_id<1.5;
 bool wood=surface_id>1.5 && surface_id<2.5;
 vec2 frequency=wood ? vec2(.52,1.3) : (cloth ? vec2(.9,1.7) : vec2(.66));
 vec2 cell=abs(fract(q*frequency*.5)*2.-1.);
 vec2 quadrant=wood ? vec2(.5,0.) : (cloth ? vec2(0.,.5) : vec2(0.));
 vec3 detail=texture(atlas,quadrant+.008+cell*.483).rgb;
 float luma=dot(detail,vec3(.23,.66,.11));
 vec3 worn=tint*(cloth ? (.52+1.18*luma) : (.57+3.45*luma));
 float chips=smoothstep(.04,.137,detail.r-detail.g);
 if(!wood && !cloth && surface_id<.5)worn=mix(worn,detail*.86,chips*.64);
 ALBEDO=mix(ALBEDO,worn,cloth?.47:wood?.53:surface_id<.5?.6:.16);
 if(cloth && P.y<.03){
  float mid=1.-smoothstep(.0,.63,abs(P.x));
  float scuff=smoothstep(.31,.77,grit*.28+f*.42+luma*.57);
  ALBEDO=mix(ALBEDO*1.25,vec3(.26,.196,.12),mid*scuff*.26);
 }
 float occ=1.-.33*smoothstep(1.9,2.7,abs(P.x))*(1.-smoothstep(.01,.53,P.y));
 ALBEDO*=occ;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grit-.5,luma-.18,f-.5)*(cloth?.18:.12));
}
"""
 metal=ShaderMaterial.new()
 metal.shader=sh
 var tex=NoiseTexture2D.new()
 var noise=FastNoiseLite.new()
 noise.frequency=.056
 noise.fractal_octaves=5
 tex.noise=noise
 tex.seamless=true
 metal.set_shader_parameter("pat",tex)
 var cyl=CylinderMesh.new()
 cyl.top_radius=.5
 cyl.bottom_radius=.5
 cyl.height=1
 cyl.radial_segments=12
 var ball=SphereMesh.new()
 ball.radius=.5
 ball.height=1
 ball.radial_segments=16
 ball.rings=8
 proto=[BoxMesh.new(),cyl,ball]

enum Finish { PAINT, CLOTH, WOOD_GRAIN, PAPER, BRASS_TRIM }

func fabric(pos,sz,c,kind=0,rot=Vector3.ZERO):
 box(pos,sz,c,kind,rot,Finish.CLOTH)

func box(pos,sz,c,kind=0,rot=Vector3.ZERO,finish=Finish.PAINT):
 if not batch.has(kind):batch[kind]=[]
 var dye=Color(c).srgb_to_linear()
 if finish==Finish.PAINT:
  if c in [WOOD,"8f6c4a","907046","91714b","635244"]:finish=Finish.WOOD_GRAIN
  elif c==BRASS:finish=Finish.BRASS_TRIM
  elif c in ["dec798","807052"]:finish=Finish.PAPER
 dye.a=finish/8.
 batch[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(sz),pos),dye])

func flush(surface=null):
 for k in batch:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=proto[k]
  mm.instance_count=batch[k].size()
  for i in mm.instance_count:
   mm.set_instance_transform(i,batch[k][i][0])
   mm.set_instance_color(i,batch[k][i][1])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=surface if surface else metal
  root.add_child(obj)
 batch.clear()

func solid(pos,sz,id="",par=null):
 var b=StaticBody3D.new()
 var cs=CollisionShape3D.new()
 cs.shape=BoxShape3D.new()
 cs.shape.size=sz
 b.add_child(cs)
 b.position=pos
 b.set_meta("act",id)
 if par==null:par=root
 par.add_child(b)
 return b

func mesh(par,pos,sz,mat,k=0):
 var o=MeshInstance3D.new()
 o.mesh=proto[k]
 o.material_override=mat
 o.position=pos
 o.scale=sz
 par.add_child(o)
 return o

func sign3(txt,pos,size,angle:float=0.0):
 var t=Label3D.new()
 t.text=txt
 t.pixel_size=size/64.0
 t.font_size=64
 t.outline_size=3
 t.modulate=Color("dfd4af")
 t.position=pos
 t.rotation.y=angle
 root.add_child(t)

func lamp(pos,c,e,r,mode="grid"):
 var l=OmniLight3D.new()
 l.position=pos
 l.light_color=Color(c)
 l.light_energy=e
 l.omni_range=r
 l.omni_attenuation=1.25
 root.add_child(l)
 l.set_meta("mode",mode)
 l.set_meta("watts",e)
 return l

func fixture(p,mode):
 var hot=mode=="tea"
 box(p+Vector3(0,.06,0),Vector3(.29,.12,.29) if hot else Vector3(.34,.09,.9),DARK,1 if hot else 0)
 var shade=mesh(root,p,Vector3(.235,.05,.235) if hot else Vector3(.23,.037,.73),paint("ffbb65" if hot else "b4cfbf"),1 if hot else 0)
 shade.set_meta("mode",mode)
 lamp(p-Vector3(0,.16,0),"ffad54" if hot else "c3e1cf",1.75 if hot else .91,2.4 if hot else 4.5,mode)
 if not hot:
  for i in range(-3,4):
   box(p+Vector3(0,-.024,i*.11),Vector3(.29,.012,.014),DARK)

func room(n):
 root=Node3D.new()
 root.name="Car"+str(n)
 root.position.z=watch.center(n)
 add_child(root)
 loaded[n]=root
 if n==15:
  sleeper.build(self)
  lining.fit(n)
  update_room(n)
  return
 solid(Vector3(0,-.12,0),Vector3(3.4,.24,18))
 box(Vector3(0,-.085,0),Vector3(3.36,.16,18),DARK)
 for i in 36:
  var z=-8.75+i*.5
  for x in [-1.12,0,1.12]:
   box(Vector3(x,-.022,z),Vector3(1.11,.04,.492),"3a3933" if x==0 else "403932")
  if i%2==0:
   for x in [-.48,.48]:box(Vector3(x,.002,z),Vector3(.031,.01,.031),STEEL,1)
 box(Vector3(0,2.73,0),Vector3(3.4,.18,18),"4c4a43")
 for side in [-1,1]:
  var x=side*1.65
  solid(Vector3(x,1.32,0),Vector3(.13,2.7,18))
  box(Vector3(x, .55,0),Vector3(.12,1.1,18),GREEN)
  box(Vector3(x,2.06,0),Vector3(.12,1.18,18),"69665c")
  box(Vector3(x*.957,1.04,0),Vector3(.045,.07,18),RED)
  box(Vector3(side*1.4,2.51,0),Vector3(.55,.09,18),STEEL,0,Vector3(0,0,-side*.5))
  for j in 3:
   box(Vector3(side*(1.12-j*.102),2.52,0),Vector3(.064,.064,18),DARK if j<2 else BRASS,1,Vector3(PI/2,0,0))
  for j in 6:
   var z=-7.5+3*j
   var closed=n in [6,7,11,12,19,20,23,24,25] or (j%3==0 and n!=15)
   box(Vector3(x,1.285,z-1.05),Vector3(.12,.37,.9),GREEN)
   box(Vector3(x,1.285,z+1.05),Vector3(.12,.37,.9),GREEN)
   for yy in [1.1,1.47]:
    box(Vector3(side*1.565,yy,z),Vector3(.083,.078,1.35),DARK)
    for dz in [-.55,0,.55]:box(Vector3(side*1.514,yy,z+dz),Vector3(.025,.033,.033),BRASS,2)
   for dz in [-.6,.6]:box(Vector3(side*1.56,1.29,z+dz),Vector3(.085,.44,.081),DARK)
   if closed:box(Vector3(x,1.28,z),Vector3(.12,.38,1.23),STEEL)
   else:
    box(Vector3(side*1.53,1.63,z),Vector3(.052,.185,1.49),WOOD,0,Vector3(.04,0,0))
    if j==3:lamp(Vector3(side*1.4,1.32,z),"92bcfa",.74,2.5,"sky")
   box(Vector3(side*1.54,1.29,z-1.46),Vector3(.09,2.58,.075),DARK)
   box(Vector3(side*.98,2.47,z),Vector3(.46,.045,.045),STEEL)
  for j in 12:
   var z=-8.25+1.5*j
   box(Vector3(side*1.58,2,z),Vector3(.034,1.07,.024),DARK)
   for y in [1.73,2.22]:
    box(Vector3(side*1.547,y,z),Vector3(.06,.033,.033),BRASS,2)
  box(Vector3(side*1.557,2.27,0),Vector3(.055,.058,18),DARK,1,Vector3(PI*.5,0,0))
 for z in [-6,0,6]:
  if n in [6,7,11,12,19,20,23,24]:continue
  fixture(Vector3(0,2.5,z),"grid")
 for k in [-1,1]:
  var z=8.91*k
  if n==0 and k==1:continue
  var dest=n-k
  for side in [-1,1]:
   box(Vector3(side*1.12,1.24,z),Vector3(1.06,2.55,.14),GREEN)
   solid(Vector3(side*1.12,1.24,z),Vector3(1.06,2.55,.14))
   box(Vector3(side*.6,1.12,z),Vector3(.08,2.26,.21),STEEL)
   for yy in [.21,.27,2.04]:box(Vector3(side*1.11,yy,z),Vector3(1,.035,.16),CREAM)
  box(Vector3(0,2.4,z),Vector3(1.36,.43,.18),DARK)
  sign3(("К ХВОСТУ   " if k<0 else "К ГОЛОВЕ   ")+pad_num(dest) if dest>=0 and dest<=30 else "КОНЕЦ СОСТАВА",Vector3(0,2.39,z-k*.11),.112,0.0 if k<0 else PI)
  if k==-1 and n<30:door(n)
  elif dest<0 or dest>30:
   box(Vector3(0,1.1,z),Vector3(1.17,2.2,.15),RED)
   solid(Vector3(0,1.1,z),Vector3(1.15,2.2,.14))
 for i in 6:
  if n==0 and i>=2:continue
  var z=-7.5+i*3
  for side in [-1,1]:
   if i==1 and (n==30 or n==14 and side==1):continue
   if n==30 and i==5 and side==1:continue
   if n==15 and i==3 and side==-1:table(z,side,true)
   elif n in [3,8,9,10,15,16,17,21,22,26,27,28]:bunk(z,side,n,i)
   elif n in [6,7,11,12,19,20,23,24]:crates(z,side,i,n)
   elif n in [4,5,18,25] and (i%2==0 or side==1):machine(z,side,n,i)
   else:table(z,side,false)
 if n in [14,30]:preload("res://Counter.gd").new().make(self,n)
 if n==30:platform_door()
 if n in [0,13,14]:passage.furnish(self,n)
 flush()
 lining.fit(n)
 update_room(n)

func platform_door():
 var p=Vector3(1.295,1.135,7.53)
 solid(p,Vector3(.28,2.27,1.33),"platform")
 box(p,Vector3(.21,2.27,1.32),DARK)
 for k in [-1,1]:
  var q=p+Vector3(-.124,0,k*.303)
  box(q,Vector3(.09,2.14,.59),"424f4e")
  box(q+Vector3(-.052,.312,0),Vector3(.033,.538,.424),BLACK)
  for j in 4:box(q+Vector3(-.078,.137+.117*j,0),Vector3(.026,.036,.44),STEEL)
  for h in [-.861,-.717,-.289,.814]:
   box(q+Vector3(-.062,h,0),Vector3(.045,.054,.597),BRASS)
  box(q+Vector3(-.075,-.018,-k*.162),Vector3(.045,.262,.045),BRASS,1)
  box(p+Vector3(-.173,0,k*.668),Vector3(.097,2.26,.105),"ba832e")
  for j in 12:box(p+Vector3(-.226,j*.175-.96,k*.669),Vector3(.016,.09,.116),BLACK,0,Vector3(.36,0,0))
 box(p+Vector3(-.16,1.076,0),Vector3(.135,.27,1.47),BLACK)
 sign3("ВЫХОД  /  ПУТЬ 1",p+Vector3(-.243,1.075,0),.122,-PI*.5)
 sign3("КАРЫМСКАЯ",p+Vector3(-.236,-.5,0),.103,-PI*.5)
 lamp(p+Vector3(-.38,.882,0),"ffc37b",.73,2.04,"grid")

func pad_num(n):
 return "%02d"%n
func door(n):
 var b=solid(Vector3(0,1.105,-9),Vector3(1.24,2.20,.06),"door")
 b.set_meta("n",n)
 doors[n]=b
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("385449")
 mat.roughness=.54
 mat.metallic=.23
 mesh(b,Vector3.ZERO,Vector3(1.24,2.20,.067),mat)
 var rim=StandardMaterial3D.new()
 rim.albedo_color=Color("142023")
 mesh(b,Vector3(0,.4,0),Vector3(.62,.67,.085),rim)
 mesh(b,Vector3(-.4,-.01,0),Vector3(.17,.048,.22),paint("836948")).name="DoorGrip"
 for k in [-1,1]:
  var t=Label3D.new()
  b.add_child(t)
  for side in [-1,1]:
   mesh(b,Vector3(side*.464,0,k*.041),Vector3(.034,2.11,.02),paint("273c3e"))
   for h in [-.89,-.59,.07,.85]:
    mesh(b,Vector3(side*.464,h,k*.061),Vector3(.044,.045,.02),paint(BRASS),2)
   mesh(b,Vector3(0,side*.36+.4,k*.047),Vector3(.69,.027,.016),paint(BRASS))
  for j in 4:
   mesh(b,Vector3(0,-.8+j*.07,k*.048),Vector3(.47,.043,.027),paint(BLACK))
  t.text=pad_num(n+1 if k==1 else n)
  t.position=Vector3(0,.4,k*.068)
  t.rotation.y=0.0 if k==1 else PI
  t.font_size=96
  t.pixel_size=.003
  t.modulate=Color("d8c49b")

func bunk(z,k,n,i):
 var x=k*1.14
 var med=(n==16 or n>=28)
 var id="rest"
 if n==17 and i==3 and k==-1:id="blanket"
 var infirmary=n==16 and i==4 and k==-1
 if infirmary:id="doctor"
 # Low bunks and loose bedding should not intercept a ray above the mattress.
 if med or id=="blanket":
  solid(Vector3(x,.371,z),Vector3(.89,.742,2.38),id)
  if not med:solid(Vector3(x,1.58,z),Vector3(.89,.63,2.38),"rest")
  for end in [-1,1]:
   solid(Vector3(x,1.17,z+1.17*end),Vector3(.89,2.34,.073),"rest")
 else:solid(Vector3(x,1,z),Vector3(.89,2,2.38),id)
 if infirmary:
  # Wall telephone at the same berth as the isolation blanket.
  var phone=Vector3(-1.416,1.329,z)
  box(phone,Vector3(.212,.513,.38),DARK)
  box(phone+Vector3(.126,0,0),Vector3(.045,.469,.342),CREAM)
  for j in 6:box(phone+Vector3(.156,.151-.031*j,.045),Vector3(.015,.013,.142),DARK)
  box(phone+Vector3(.19,0,-.116),Vector3(.069,.293,.059),BLACK)
  for end in [-1,1]:box(phone+Vector3(.197,.14*end,-.115),Vector3(.108,.077,.089),BLACK,2)
  for a in [0.,PI*.5]:box(phone+Vector3(.158,-.124,.059),Vector3(.02,.121,.043),RED,0,Vector3(a,0,0))
  solid(phone+Vector3(.059,0,0),Vector3(.35,.52,.408),"doctor")
  sign3("АННА   /   СВЯЗЬ",phone+Vector3(.071,.386,0),.087,PI*.5)
 for h in [.42,1.52]:
  if med and h>1:continue
  box(Vector3(x,h,z),Vector3(.88,.10,2.35),DARK)
  fabric(Vector3(x,h+.1,z),Vector3(.86,.14,2.31),CREAM)
  fabric(Vector3(x,h+.2,z-.83),Vector3(.72,.19,.56),"cec4a5",2)
  var col=["63433c","515c55","505665","624e44"][(i+n)%4]
  if med:col="8b9b92"
  # The blue blanket travels with Dima from this bunk to the infirmary.
  var movable=h<1 and (id=="blanket" or (n==16 and i==4 and k==-1))
  if movable:
   flush()
   col="436da1"
  fabric(Vector3(x,h+.19,z+.27),Vector3(.87,.094,1.7),col)
  for off in [-.48,-.4,.91,.98]:
   fabric(Vector3(x,h+.206,z+off),Vector3(.88,.081,.034),CREAM)
  for j in 7:
   fabric(Vector3(k*.72,h+.172,z-.488+j*.202),Vector3(.056,.118,.123),col,2)
  if movable:
   var parent=root
   root=Node3D.new()
   root.name="Blanket"
   parent.add_child(root)
   flush()
   root=parent
  box(Vector3(k*.703,h+.07,z),Vector3(.028,.12,2.32),WOOD)
  if h>1:
   box(Vector3(k*.702,h+.37,z+.4),Vector3(.035,.035,1.25),STEEL,1,Vector3(PI*.5,0,0))
   for dz in [-.22,1.02]:box(Vector3(k*.702,h+.21,z+dz),Vector3(.034,.32,.034),STEEL,1)
 for dz in [-1.17,1.17]:
  box(Vector3(k*.72,1.25,z+dz),Vector3(.06,2.48,.06),STEEL,1)
  box(Vector3(k*1.16,1.17,z+dz),Vector3(.85,2.29,.046),"635244" if not med else CREAM)
 if not med:
  box(Vector3(x,2.18,z),Vector3(.78,.045,2.22),WOOD)
  box(Vector3(x,2.32,z+.22),Vector3(.54,.24,.87),"54412f")
  for off in [-.03,.47]:box(Vector3(x,2.32,z+off),Vector3(.552,.25,.04),BLACK)
  box(Vector3(x,.19,z-.36),Vector3(.64,.33,1.01),WOOD)

func table(z,k,main):
 var x=k*1.09
 var id="table"
 if main:id="tea"
 elif root.name=="Car13":id="route" if k<0 and z==1.5 else "table"
 elif root.name=="Car5":id="fan"
 solid(Vector3(x,.414,z),Vector3(.94,.828,1.08),id)
 box(Vector3(x,.78,z),Vector3(.94,.087,1.08),"8f6c4a")
 for dz in [-.53,.53]:box(Vector3(x,.773,z+dz),Vector3(.96,.055,.025),BRASS)
 box(Vector3(x,.4,z),Vector3(.105,.78,.105),DARK,1)
 for dz in [-1,1]:
  var p=Vector3(x,.41,z+dz*.99)
  fabric(p,Vector3(.89,.18,.52),RED)
  fabric(p+Vector3(0,.35,dz*.26),Vector3(.89,.79,.127),RED)
  box(p-Vector3(0,.24,0),Vector3(.75,.34,.43),DARK)
  solid(p,Vector3(.89,.91,.56),"seat")
  for yy in [.52,.62]:box(Vector3(x,yy,z+dz*1.25),Vector3(.86,.013,.142),WOOD)
 var m=Vector3(k*.86,.834,z+.19)
 if main:
  for dz in [-.79,.79]:
   for i in 7:
    var px=Vector3(-1.465,1.54,z+dz+i*.048-.145)
    box(px,Vector3(.081,1.24+(i%3)*.035,.059),"543333" if i%2 else "783f32",1)
    box(px+Vector3(.01,-.15,0),Vector3(.09,.091,.063),BRASS)
  box(Vector3(-1.45,2.2,z),Vector3(.032,.032,2.22),BRASS,1,Vector3(PI*.5,0,0))
  for i in 4:
   box(Vector3(-1.23,.86+i*.058,z-.415),Vector3(.32,.048,.155),["6f3426","947140","385047","8c4633"][i])
  fixture(Vector3(-1.21,1.83,z),"tea")
  box(Vector3(-1.21,2.19,z),Vector3(.025,.75,.025),BLACK,1)
  var mug=solid(m+Vector3(0,.076,0),Vector3(.205,.168,.184),"cup")
  mug.name="Mug"
  make_cup(mug)
  sign3("АС–001   •   15",Vector3(-1.51,2.05,z-.21),.09,PI*.5)
  solid(Vector3(-1.22,1.85,z),Vector3(.3,.23,.3),"lamp")
  solid(Vector3(x,.85,z-.19),Vector3(.43,.05,.31),"letter")
 else:
  box(m+Vector3(0,.071,0),Vector3(.128,.14,.128),CREAM,1)
  box(m+Vector3(0,.14,0),Vector3(.112,.007,.112),WOOD,1)
 box(Vector3(x,.83,z-.19),Vector3(.39,.012,.28),"dec798",0,Vector3(0,.12,0))
 for j in 5:box(Vector3(x,.838,z-.26+j*.034),Vector3(.25,.003,.006),"807052")
 box(Vector3(k*1.34,.88,z+.35),Vector3(.16,.11,.16),STEEL,1)
 box(Vector3(k*1.34,.942,z+.35),Vector3(.17,.022,.17),BRASS,1)

func make_cup(par):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color("dfd6ba")
 var tin=StandardMaterial3D.new()
 tin.albedo_color=Color(BRASS)
 tin.metallic=.55
 var drink=StandardMaterial3D.new()
 drink.albedo_color=Color("431c0d")
 mesh(par,Vector3.ZERO,Vector3(.116,.144,.116),m,1)
 mesh(par,Vector3(0,-.02,0),Vector3(.124,.087,.124),tin,1)
 mesh(par,Vector3(0,.073,0),Vector3(.105,.004,.105),drink,1)
 for h in [-.04,.04]:mesh(par,Vector3(.076,h,0),Vector3(.054,.012,.014),tin)
 mesh(par,Vector3(.101,0,0),Vector3(.012,.087,.014),tin)

func crates(z,k,i,n):
 if n in [7,11,12,19,23] and i%3==0 and k==-1:
  lining.drums(z,k)
  return
 if n==23 and i%2==1:return
 var x=k*1.14
 var count=1+(i+n)%3
 solid(Vector3(x,.33*count,z),Vector3(.83,.66*count,1.97),"crate")
 for j in count:
  var p=Vector3(x,.332+j*.66,z)
  box(p,Vector3(.8,.63,1.95),WOOD)
  for dz in [-.9,-.51,.51,.9]:
   box(p+Vector3(0,0,dz),Vector3(.84,.655,.056),STEEL if abs(dz)<.7 else "91714b")
  for h in [-.265,.265]:
   box(p+Vector3(-k*.408,h,0),Vector3(.04,.081,1.94),"907046")
  box(p+Vector3(-k*.432,0,0),Vector3(.024,.23,.42),CREAM)
  sign3("АС  001",p+Vector3(-k*.451,0,0),.06,-k*PI/2)

func machine(z,k,n,i):
 var x=k*1.12
 var panel=n==25 and i==5 and k==1
 var p=Vector3(x,1,z)
 solid(p,Vector3(.92,2,2.1),"panel" if panel else "motor")
 box(p,Vector3(.8,2,2.06),"987339" if panel else GREEN)
 for dz in [-.85,.85]:
  box(p+Vector3(-k*.39,.18,dz),Vector3(.14,2.3,.14),DARK,1)
  for y in [-.55,.55]:box(p+Vector3(-k*.39,y,dz),Vector3(.18,.09,.18),BRASS,1)
 for j in 11:box(p+Vector3(-k*.414,-.67+j*.043,0),Vector3(.034,.024,1.12),BLACK)
 for dz in [-.4,0,.4]:
  var pt=p+Vector3(-k*.42,.36,dz)
  box(pt,Vector3(.288,.08,.288),BLACK,1,Vector3(0,0,PI/2))
  box(pt+Vector3(-k*.04,0,0),Vector3(.23,.025,.23),CREAM,1,Vector3(0,0,PI/2))
  box(pt+Vector3(-k*.065,0,0),Vector3(.011,.14,.016),RED,0,Vector3(.6+dz,0,0))
 if panel:
  var lamp_pos=p+Vector3(-.442,.567,0.)
  mesh(root,lamp_pos,Vector3(.089,.094,.094),paint("ff572d"),2).name="PowerIndicator"
  box(lamp_pos+Vector3(.024,0,0),Vector3(.044,.144,.158),DARK)
  mechanism_motion.add_panel_control(self,root,lamp_pos+Vector3(-.041,-.23,.23),power)
  for s in [-1,1]:
   for i_mark in 5:box(p+Vector3(-.412,.548,s*(.184+.106*i_mark)),Vector3(.023,.126,.06),"ebad4f",0,Vector3(.38,0,0))
 sign3("СВЕТ   /   25" if panel else "АС–001",p+Vector3(-k*.431,.75,0),.096,-k*PI/2)

func update_room(n):
 if n==29:chapter.seat_passengers(loaded[n])
 if loaded[n].has_node("PowerIndicator"):
  loaded[n].get_node("PowerIndicator").material_override=paint("78d697" if power else "ff572d")
 if loaded[n].has_node("Blanket"):loaded[n].get_node("Blanket").visible=n==blanket
 for o in loaded[n].get_children():
  if o.has_meta("mode"):
   var mode=o.get_meta("mode")
   o.visible=(power and (mode!="tea" or tea)) or (mode=="sky" and (power or n!=15))
 var m=loaded[n].get_node_or_null("Mug")
 if m:
  if m.has_node("Tea"):sleeper.level(m)
  m.visible=hands.fps_mug_on_table() if n==15 and hands.has_method("fps_mug_on_table") else not cup
  m.collision_layer=0 if cup else 1

func stream_rooms():
 for i in loaded.keys():
  if abs(i-car)>1 or i>watch.tail:
   loaded[i].queue_free()
   loaded.erase(i)
   doors.erase(i)
 for i in range(maxi(0,car-1),mini(watch.tail+1,car+2)):
  if not loaded.has(i):
   room(i)
   preload("res://Carriage.gd").build(self,i)
   watch.populate(i)

func label_at(x,y,w,h,fs):
 var l=Label.new()
 hud.add_child(l)
 l.position=Vector2(x,y)
 l.size=Vector2(w,h)
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",fs)
 l.add_theme_color_override("font_color",Color("f7ead1"))
 l.add_theme_color_override("font_outline_color",Color("0a0c0c"))
 l.add_theme_constant_override("outline_size",6)
 return l

func announce(t,seconds=4.0):
 info.text=t
 timer=seconds

func sky():
 var e=Environment.new()
 e.background_mode=Environment.BG_COLOR
 e.background_color=Color("405776")
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color=Color("b1c6dc")
 e.ambient_light_energy=.39
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 cam.environment=e
 add_child(pines)
 var tree=CylinderMesh.new()
 tree.top_radius=0
 tree.bottom_radius=1.5
 tree.height=5
 tree.radial_segments=7
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("172d3a")
 for i in 80:
  var pin=MeshInstance3D.new()
  pin.mesh=tree
  pin.material_override=mat
  pin.position=Vector3((6+i%5)*(-1 if i%2==0 else 1),.25+(i*7%5)*.34,i*.9-36)
  pin.scale=Vector3(.46,.79+(i%6)*.15,.46)
  for j in 3:
   var branch=MeshInstance3D.new()
   branch.mesh=tree
   branch.material_override=mat
   branch.position.y=-1+j*.97
   branch.scale=Vector3(1.65-j*.33,.56,1.65-j*.33)
   pin.add_child(branch)
  pines.add_child(pin)
 mesh(pines,Vector3(0,-1.7,0),Vector3(150,.12,150),paint("708698"))

func _ready():
 get_tree().auto_accept_quit=false
 initialize_control_preferences()
 if "--crew-film" in OS.get_cmdline_user_args():Engine.physics_ticks_per_second=24
 check="--test" in OS.get_cmdline_user_args()
 setup_material()
 lining=preload("res://Frames.gd").new().init(self)
 sleeper=preload("res://Fifteen.gd").new().init(self)
 metal.set_shader_parameter("atlas",sleeper.mat.get_shader_parameter("atlas"))
 add_child(player)
 var cs=CollisionShape3D.new()
 cs.shape=CapsuleShape3D.new()
 cs.shape.height=1.77
 cs.shape.radius=.29
 cs.position.y=.9
 player.add_child(cs)
 player.position=Vector3(-.02,.05,3.54)
 player.add_child(cam)
 cam.current=true
 cam.fov=68
 cam.near=.035
 cam.position.y=1.62
 cam.add_child(aim)
 aim.target_position=Vector3(0,0,-2.78)
 aim.add_exception(player)
 cam.add_child(torch)
 torch.position=Vector3(.15,-.11,0)
 torch.light_color=Color("ffeccd")
 torch.light_energy=3.0
 torch.spot_range=10
 torch.spot_angle=24
 torch.shadow_enabled=true
 torch.shadow_bias=.23
 torch.shadow_normal_bias=1.1
 torch.light_energy=2.2
 torch.visible=false
 hands.build(self)
 hands.build_torch()
 sky()
 stream_rooms()
 add_child(hud)
 top=label_at(0,15,1440,40,18)
 top.hide()
 heading=label_at(58,62,970,46,29)
 objective_line=label_at(59,109,1190,38,20)
 for l in [heading,objective_line]:
  l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  l.add_theme_constant_override("outline_size",4)
 objective_line.add_theme_color_override("font_color",Color("eadbc4"))
 tip=label_at(0,439,1440,44,19)
 info=label_at(0,718,1440,75,20)
 spoken_line=label_at(170,635,1100,72,21)
 spoken_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 spoken_line.hide()
 label_at(700,385,40,40,21).text="·"
 modal=label_at(210,130,1020,550,25)
 var bg=StyleBoxFlat.new()
 bg.bg_color=Color("101b20f5")
 bg.border_color=Color("bb9064")
 bg.set_border_width_all(2)
 modal.add_theme_stylebox_override("normal",bg)
 modal.hide()
 hud.add_child(notebook)
 add_child(voice)
 voice.bind_listener(player)
 phone_note.setup(self)
 add_child(phone_note)
 voice.volume_db=-2
 sound_start()
 add_child(watch)
 add_child(chapter)
 weather.start(self)
 roster.start(self)
 chapter.setup(self)
 add_child(journey_audio)
 journey_audio.bind(self)
 var cfg=ConfigFile.new()
 if cfg.load("user://options.cfg")==OK:
  watch.wave.low_flash=cfg.get_value("options","soft_light",false)
  character_quality=clampi(int(cfg.get_value("options","characters",1)),0,2)
  ride.enabled=cfg.get_value("options","sway",true)
  if not cfg.get_value("options","sound",true):switch_audio()
 if player_settings!=null:
  player_settings.link_game_audio(self)
  player_settings.apply_mix()
  player_settings.apply_frame_cap()
  if player_settings.has_method("apply_render"):player_settings.apply_render(get_viewport())
  player_settings.apply_window(false)
  refresh_subtitle_preferences()
 AudioServer.set_bus_mute(0,vol < -50)
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 announce("",0.)
 if "--crew" in OS.get_cmdline_user_args() or "--reel" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args() or "--portraits" in OS.get_cmdline_user_args() or "--bench" in OS.get_cmdline_user_args():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

 if "--yard" in OS.get_cmdline_user_args() or "--yard-test" in OS.get_cmdline_user_args():toggle_yard()

 var args=OS.get_cmdline_user_args()
 if "--station-rescue-test" in args or "--spoons-test" in args or "--horde-test" in args or args.is_empty() or "--menu" in args or "--chita-test" in args:
  intro=preload("res://Chita.gd").new()
  intro.build(self)
  if get_tree().has_meta("load_chita"):
   get_tree().remove_meta("load_chita")
   if 13 in intro.menu_order:intro.choose.call_deferred(13,&"chita")
  elif get_tree().has_meta("load_duty"):
   get_tree().remove_meta("load_duty")
   if 13 in intro.menu_order:intro.choose.call_deferred(13,&"rail")
  elif "--station-rescue-test" in args and not get_tree().has_meta("station_started"):
   get_tree().set_meta("station_started",true)
   debug_station.call_deferred()
  elif "--spoons-test" in args and not get_tree().has_meta("spoons_started"):
   get_tree().set_meta("spoons_started",true)
   debug_spoons.call_deferred()
  elif "--horde-test" in args and not get_tree().has_meta("horde_started"):
   get_tree().set_meta("horde_started",true)
   debug_wave.call_deferred()

func debug_station():
 debug_spoons(false)
 car=30
 player.position=Vector3(0,.04,watch.center(30)+5.9)
 yaw=-1.52
 stream_rooms()
 watch.elapsed=719.95
 watch.story.data.phase="heard"
 watch.story.data.outcome="silent"

func debug_spoons(save=true):
 intro.finish(false,true)
 voice.stop()
 watch.requests.radio=3
 watch.requests.ledger=3
 watch.mission=4
 watch.wave.done=true
 watch.story.data.flags["aftermath"]=true
 watch.story.data.reaction="end"
 watch.elapsed=685.
 watch.distance_run=watch.elapsed/144.
 watch.calm=45.
 if save:watch.checkpoint()

func debug_wave():
 intro.finish(false,true)
 voice.stop()
 watch.requests.radio=3
 watch.requests.ledger=3
 watch.mission=4
 watch.elapsed=419.
 watch.distance_run=watch.elapsed/144.
 car=27
 player.position=Vector3(.58,.04,watch.center(car)+3.)
 yaw=0.
 pitch=0.
 stream_rooms()
 update_all()

func toggle_yard():
 if not yard:
  yard=preload("res://Exterior.gd").new()
  yard.position.z=1500.
  yard.make(self)
 yard.show_yard(not yard.active)

var rail_room=AudioEffectReverb.new()
var rail_bus=""

func mix_rails(dt):
 if rail_bus=="":return
 var bus=AudioServer.get_bus_index(rail_bus)
 if bus<0:return
 var voice_active=voice.speaking() and not voice.stream_paused
 var level=-9. if voice_active else 0.
 if car==15:level-=1.5
 if car>=25:level+=1.
 var old=AudioServer.get_bus_volume_db(bus)
 AudioServer.set_bus_volume_db(bus,lerpf(old,level,1.-exp(-dt*(14. if voice_active else 3.))))
 var echo=.42 if tunnel>0 else .13 if car>=25 else .045
 rail_room.wet=lerpf(rail_room.wet,echo,1.-exp(-dt*3.))

func sound_start():
 add_child(amb)
 add_child(knock)
 if DisplayServer.get_name()=="headless":return
 rail_bus="Rails"+str(get_instance_id())
 AudioServer.add_bus()
 var idx=AudioServer.bus_count-1
 AudioServer.set_bus_name(idx,rail_bus)
 rail_room.wet=.045
 rail_room.room_size=.76
 rail_room.damping=.58
 rail_room.predelay_msec=45.
 AudioServer.add_bus_effect(idx,rail_room)
 amb.bus=rail_bus
 var wav=AudioStreamWAV.new()
 var data=PackedByteArray()
 var rate=22050
 var total=int(rate*6.4)
 data.resize(total*4)
 var low=0.
 var r=RandomNumberGenerator.new()
 r.seed=37
 for i in total:
  var t=float(i)/rate
  var w=r.randf_range(-1,1)
  low=low*.977+w*.023
  var u=fmod(t,ride.PERIOD)
  var v=low*.77+w*.012+sin(t*TAU*47.5)*.043+sin(t*TAU*95)*.018
  for d in ride.BEATS:
   var q=u-d
   if q>=0 and q<.24:
    v+=(.31*sin(q*501)*exp(-q*29)+.16*sin(q*1048)*exp(-q*34)+.18*w*exp(-q*60))*(.48 if d>.3 else 1.)
  # Short double ring from the spoon against the rim.
  for onset in [.171,.204]:
   var age=u-onset
   if age>0. and age<.12:
    v+=.025*sin(TAU*2160.*age)*exp(-age*39.)*(1. if onset<.2 else .5)
  var side=.012*r.randf_range(-1.,1.)+.022*sin(TAU*t*71.25)*sin(TAU*t*.625)
  var ring=fmod(t+.32,1.6)
  side+=.041*sin(TAU*ring*687.5)*exp(-29.*ring)
  data.encode_s16(i*4,int(clamp(v+side,-1.,1.)*29500))
  data.encode_s16(i*4+2,int(clamp(v-side,-1.,1.)*29500))
 wav.stereo=true
 wav.data=data
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate=rate
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wav.loop_end=total
 amb.stream=wav
 amb.volume_db=vol
 amb.play()
 var fx=AudioStreamWAV.new()
 fx.format=AudioStreamWAV.FORMAT_16_BITS
 fx.mix_rate=rate
 fx.stereo=true
 fx.data=data.slice(0,12000)
 knock.stream=fx
 knock.volume_db=vol

func effect(speed):
 if not knock.stream:return
 knock.pitch_scale=speed
 knock.play()

func enter_tunnel():
 if car!=15:
  announce("Вернись в вагон №15, чтобы запустить сцену тоннеля.")
  return
 if tunnel>0:return
 if not power:
  announce("Сначала верни питание в №25.")
  return
 if player.position.z< -6.9:
  announce("Отойди от перехода к чайному столу.")
  return
 breach.pending=0.
 breach.turn=0.
 breach.shutter(0.)
 result=""
 tunnel=34.
 tea=false
 update_all()
 effect(.51)
 announce("Впереди тоннель. Ложка в стакане перестаёт звенеть.",2.)

func _active_control_guide(page:String)->String:
 var re:=RegEx.new()
 # Bound labels are standalone tokens from the controls page only, not dialogue.
 re.compile("(?<![A-Za-zА-Яа-я0-9])(?:WASD|Shift|Ctrl|Пробел|E|F|R)(?=  )")
 var walk_label:="/".join([input_router.binding_label(&"move_forward"),input_router.binding_label(&"move_left"),input_router.binding_label(&"move_back"),input_router.binding_label(&"move_right")])
 var labels={"WASD":walk_label,"Shift":input_router.binding_label(&"sprint"),"Ctrl":input_router.binding_label(&"crouch"),"Пробел":input_router.binding_label(&"seat"),"E":input_router.binding_label(&"interact"),"F":input_router.binding_label(&"flashlight"),"R":input_router.binding_label(&"item_return")}
 var out:=page
 var found:=re.search_all(page)
 for i in range(found.size()-1,-1,-1):
  var m:RegExMatch=found[i]
  out=out.substr(0,m.get_start())+str(labels[m.get_string()])+out.substr(m.get_end())
 if player_settings!=null:out+=char(10)+char(10)+"F10   параметры игры"
 return out

func pause_page(title,control_guide:=false):
 cancel_live_scope()
 phone_note.letter_open=false
 hud.show()
 running=false
 voice.stream_paused=true
 modal.show()
 modal.text=_active_control_guide(str(title)) if control_guide else title
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func resume_play():
 cancel_live_scope()
 phone_note.letter_open=false
 notebook.hide()
 voice.stream_paused=false
 hud.visible=ui_on
 running=true
 modal.hide()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func save_options():
 # Apply sound setting immediately to all game streams.
 AudioServer.set_bus_mute(0,vol < -50)
 var cfg=ConfigFile.new()
 cfg.set_value("options","sound",vol>-50)
 cfg.set_value("options","sway",ride.enabled)
 cfg.set_value("options","characters",character_quality)
 cfg.set_value("options","soft_light",watch.wave.low_flash)
 cfg.save("user://options.cfg")

func switch_audio():
 vol=-80 if vol>-50 else -12
 amb.volume_db=-80 if chapter.stopped else vol
 voice.volume_db=-80 if vol<-50 else -2
 knock.volume_db=vol
 chapter.ambience.volume_db=vol+3.
 chapter.click.volume_db=vol+3.
 save_options()
 announce("Звук выключен" if vol< -50 else "Звук включён")

func main_menu():
 _release_pause()
 cancel_live_scope()
 for actor in roster.workers:actor.footfall.stop()
 running=false
 chapter.halt()
 amb.stop()
 knock.stop()
 voice.stop_voice()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 get_tree().call_deferred("reload_current_scene")

func initialize_control_preferences()->void:
 # Isolated engines without the optional preferences scripts still start with standard controls.
 if ResourceLoader.exists("res://PlayerSettings.gd","Script"):
  var prefs_source:Script=load("res://PlayerSettings.gd")
  if prefs_source!=null:
   player_settings=prefs_source.new()
   player_settings.load_from_disk()
   player_settings.ensure_mix_buses()
 input_router.configure(player_settings.export_controls() if player_settings!=null else {})

func refresh_subtitle_preferences()->void:
 if player_settings==null:return
 if is_instance_valid(spoken_line):player_settings.apply_subtitle(spoken_line,21)
 if is_instance_valid(intro) and intro.has_method("refresh_subtitle_preferences"):intro.refresh_subtitle_preferences()

func _legacy_control_preferences()->Dictionary:
 return {"sway":ride.enabled,"soft_light":watch.wave.low_flash}

func _apply_legacy_control_preferences(settings:Dictionary)->void:
 ride.enabled=bool(settings.get("sway",ride.enabled))
 watch.wave.low_flash=bool(settings.get("soft_light",watch.wave.low_flash))
 save_options()

func _settings_are_open()->bool:
 return is_instance_valid(control_panel) and control_panel.visible

func _controls_panel_allowed(from_pause:=false)->bool:
 # Once the host has frozen the scene, authored modal/phase guards are no longer needed.
 # Retain them for the separate live F10 and title entry paths.
 if from_pause:return _pause_active()
 if intro!=null:return intro.mode=="menu" and not intro.menu.browsing
 if watch.station.phase!="":return false
 if watch.sortie!=null or watch.console.mode!="" or chapter.mode!="" or tunnel>0.:return false
 if watch.active and (watch.chart.visible or watch.wave.busy() or watch.wave.pending() or not watch.lost.is_empty() or watch.finished or not watch.jobs.is_empty() or not watch.threats.is_empty()):return false
 if phone_note.letter_open or (voice.speaking() and not from_pause):return false
 return true

func open_player_settings(from_pause:=false)->bool:
 if from_pause and not _pause_active():return false
 if player_settings==null or not _controls_panel_allowed(from_pause) or not ResourceLoader.exists("res://SettingsPanel.gd","Script"):return false
 if not is_instance_valid(control_panel):
  var source:Script=load("res://SettingsPanel.gd")
  if source==null:return false
  control_panel=source.new()
  control_panel.bind(player_settings)
  control_panel.legacy_reader=Callable(self,"_legacy_control_preferences")
  control_panel.legacy_apply=Callable(self,"_apply_legacy_control_preferences")
  control_panel.settings_applied.connect(_controls_panel_applied)
  control_panel.closed.connect(_controls_panel_closed)
  add_child(control_panel)
 if control_panel.visible and not controls_restore.is_empty():return false
 controls_restore={"running":running,"mouse":Input.mouse_mode,"voice_paused":voice.stream_paused}
 cancel_live_scope()
 if intro==null:
  running=false
  voice.stream_paused=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 control_panel.present()
 return true

func _controls_panel_applied()->void:
 if player_settings==null:return
 input_router.configure(player_settings.export_controls())
 player_settings.apply_mix()
 player_settings.apply_frame_cap(true)
 if player_settings.has_method("apply_render"):player_settings.apply_render(get_viewport())
 player_settings.apply_window(false)
 refresh_subtitle_preferences()

func _controls_panel_closed()->void:
 if controls_restore.is_empty():return
 running=bool(controls_restore.running)
 voice.stream_paused=bool(controls_restore.voice_paused)
 Input.mouse_mode=int(controls_restore.mouse) as Input.MouseMode
 controls_restore.clear()
 input_router.neutral_before_move=true
 input_router.guard_next_mouse=true
 if _pause_active():pause_panel.present(pause_info(),true)

func _pause_active()->bool:
 return not pause_restore.is_empty()

func _pause_panel_is_open()->bool:
 return _pause_active() and is_instance_valid(pause_panel) and pause_panel.visible

func _pause_route()->StringName:
 if not running or _settings_are_open() or phone_note.active or phone_note.letter_open:return &""
 if intro!=null:
  return &"chita" if intro.mode=="run" and not intro.auto and not intro.pause else &""
 if watch.chart.visible or watch.console.mode!="" or watch.wave.state==watch.wave.VICTORY or watch.lost or watch.finished:return &""
 if watch.station.phase in ["arrival","ready","opening","search","epilogue"]:
  return &"station"
 if watch.sortie!=null:
  return &"sortie" if not watch.sortie.repair.visible else &""
 if chapter.mode=="walk" and is_instance_valid(chapter.platform):
  return &"platform" if not chapter.platform.slip.visible else &""
 if chapter.mode!="":return &""
 if is_instance_valid(yard) and yard.active:return &"yard"
 return &"train"

func _pause_save_allowed()->bool:
 match pause_restore.get("route",&""):
  &"chita":return _can_save_chita()
  &"train":return watch.can_manual_checkpoint() and watch.station.phase==""
  &"station":
   # The authored writer/loader handles ready, never a partial outdoor evacuation.
   return watch.station.phase=="ready" and watch.station.p==null and _ready_station_plan_valid() and watch.Save.fetch_station_result(watch.run_id)==null and watch.can_manual_checkpoint()
 return false

func _ready_station_plan_valid()->bool:
 var layout:Array=watch.station.layout
 if layout.size()!=3:return false
 var seen:Dictionary={}
 for sector in layout:
  if not (sector is int) or sector<0 or sector>=6 or seen.has(sector):return false
  seen[sector]=true
 return true

func _chita_checkpoint():
 return load("res://ChitaCheckpoint.gd") if ResourceLoader.exists("res://ChitaCheckpoint.gd","Script") else null

func _can_save_chita()->bool:
 var source=_chita_checkpoint()
 return source!=null and intro!=null and source.can_save(intro)

func _valid_chita_save():
 var source=_chita_checkpoint()
 return source.fetch() if source!=null else null

func _pause_slot_occupied()->bool:
 if pause_restore.get("route",&"")==&"chita":
  var source=_chita_checkpoint()
  return source!=null and (FileAccess.file_exists(source.path()) or FileAccess.file_exists(source.path()+".bak"))
 var target:String=watch.Save.path()
 return FileAccess.file_exists(target) or FileAccess.file_exists(target+".bak") or watch.Save.fetch_station_result()!=null

func _pause_load_slots()->Array[Dictionary]:
 var slots:Array[Dictionary]=[]
 var rail=watch.Save.fetch()
 if rail is Dictionary:
  var label:="Рейс · вагон №%02d"%int(rail.get("car",15))
  if rail.get("type","")=="station_evacuation":label="Карымская · итог эвакуации"
  elif rail.has("shelters"):label="Карымская · подготовка к эвакуации"
  slots.append({"id":&"rail","name":label})
 if _valid_chita_save()!=null:slots.append({"id":&"chita","name":"Чита II · вокзал"})
 return slots

func _pause_load_allowed()->bool:
 return not _pause_load_slots().is_empty()

func _pause_save_description(route:StringName)->String:
 match route:
  &"chita":
   if _chita_checkpoint()!=null:return "Возобнови игру и дождись паузы между репликами. Сохранись на платформе, пока рядом нет угрозы. Сейв рейса не изменится."
   return "На вокзале эту сцену нельзя восстановить. Сохрани игру после посадки, в безопасном вагоне. Твой прежний сейв не изменился."
  &"station":
   if watch.station.phase=="ready":return "Это контрольная точка перед выходом. Если результат эвакуации уже записан, он сохраняется отдельно."
   return "Игра сохраняется перед выходом на Карымской. Текущее спасение людей нельзя сохранить посередине; предыдущая точка не изменена."
  _:return "Сохраниться можно в безопасном вагоне, когда закончится текущая задача или тревога."

func _pause_empty_description()->String:
 var rail:String=watch.Save.path()
 var station=_chita_checkpoint()
 if FileAccess.file_exists(rail) or FileAccess.file_exists(rail+".bak") or (station!=null and (FileAccess.file_exists(station.path()) or FileAccess.file_exists(station.path()+".bak"))):
  return "Не удалось прочитать сохранение. Его файлы не изменены."
 if FileAccess.file_exists("user://death-train-watch-a.json") or FileAccess.file_exists("user://death-train-watch-b.json"):
  return "Рейс из старой версии хранится отдельно. Эта версия его не открывает и не изменяет."
 return "Здесь появится контрольная точка. Сохрани игру, когда окажешься в безопасном месте."

func _pause_settings_allowed()->bool:
 return player_settings!=null and ResourceLoader.exists("res://SettingsPanel.gd","Script") and _controls_panel_allowed(true)

func _pause_key_label(action:StringName)->String:
 var name_label:String=input_router.binding_label(action)
 return "Пробел" if name_label==OS.get_keycode_string(KEY_SPACE) else name_label

func _pause_row(key:String,label:String,section:String)->Dictionary:
 return {"key":key,"label":label,"section":section}

func _pause_control_rows(route:StringName)->Array[Dictionary]:
 var move:=" / ".join([_pause_key_label(&"move_forward"),_pause_key_label(&"move_left"),_pause_key_label(&"move_back"),_pause_key_label(&"move_right")])
 var rows:Array[Dictionary]=[]
 var locomotion:="Движение"
 var tasks:="Действия"
 var menus:="Меню"
 rows.append(_pause_row(move,"Движение",locomotion))
 rows.append(_pause_row(_pause_key_label(&"sprint"),"Бег",locomotion))
 if route==&"sortie":
  rows.append(_pause_row(_pause_key_label(&"interact"),"Действие у щита или двери",tasks))
 else:
  if route in [&"train",&"yard"]:rows.append(_pause_row(_pause_key_label(&"crouch"),"Пригнуться",locomotion))
  if route==&"train":rows.append(_pause_row(_pause_key_label(&"seat"),"Сесть или встать",locomotion))
  var interaction:="Действие"
  if route==&"chita":interaction="Услышать или сесть в поезд"
  if route==&"station":
   interaction="Выйти из вагона" if watch.station.phase in ["arrival","ready"] else "Позвать людей"
   if watch.station.phase=="ready":rows.append(_pause_row(_pause_key_label(&"item_return"),"Запас у двери",tasks))
  rows.append(_pause_row(_pause_key_label(&"interact"),interaction,tasks))
  if route in [&"train",&"station",&"platform",&"yard"]:
   rows.append(_pause_row(_pause_key_label(&"flashlight"),"Фонарь",tasks))
  if route==&"train":
   rows.append(_pause_row(_pause_key_label(&"item_return"),"Запас или вернуть кружку" if watch.active else "Вернуть кружку",tasks))
   rows.append(_pause_row("ЛКМ","Действие или глоток",tasks))
   rows.append(_pause_row("ПКМ","Присмотреться",tasks))
   rows.append(_pause_row("J","Блокнот",menus))
   rows.append(_pause_row("M","Маршрут",menus))
   if watch.active:
    rows.append(_pause_row("Q","Следующая цель",menus))
    rows.append(_pause_row("F5 / F9","Сохранить / загрузить доступную точку",menus))
 if route in [&"station",&"platform",&"yard"]:rows.append(_pause_row("ПКМ","Присмотреться",tasks))
 rows.append(_pause_row("Esc / Tab","Пауза / назад",menus))
 if _pause_settings_allowed():rows.append(_pause_row("F10","Настройки",menus))
 return rows

func pause_info()->Dictionary:
 var route:StringName=pause_restore.get("route",&"")
 var where:="В ПОЕЗДЕ · ВАГОН №%02d"%car
 var detail:String=TYPES[car]
 match route:
  &"chita":
   where="ЧИТА II"
   detail="Вокзал"
  &"station":
   where="КАРЫМСКАЯ"
   detail="Эвакуация · в вагоне %d из 6"%watch.station.boarded
  &"platform":
   where="КАРЫМСКАЯ"
   detail="Перрон · путь 1"
  &"yard":
   where="У СОСТАВА"
   detail="Вне вагона"
  &"sortie":
   where="ВНЕ СОСТАВА"
   detail="Текущая вылазка"
  _:
   if watch.active:detail+=" · %d пассажиров"%watch.population()
 var slots:=_pause_load_slots()
 return {"context":where,"detail":detail,"settings":_pause_settings_allowed(),"save":_pause_save_allowed(),
  "load":not slots.is_empty(),"load_slots":slots,"replace":_pause_slot_occupied(),
  "save_hint":_pause_save_description(route),"load_hint":_pause_empty_description(),
  "replace_hint":"Прежняя точка в Чите будет заменена. Сейв рейса и старой версии останется нетронутым." if route==&"chita" else "Текущая контрольная точка заменит предыдущую. Старый рейс из другой версии останется нетронутым.",
  "controls":_pause_control_rows(route)}

func _pause_stage_flag(route:StringName)->Array:
 match route:
  &"chita":return [intro,&"pause"]
  &"station":return [watch.station,&"paused"]
  &"sortie":return [watch.sortie,&"freeze"]
  &"platform":return [chapter.platform,&"paused"]
 return []

func _pause_audio_snapshot()->Array[Dictionary]:
 var sounds:Array[Dictionary]=[]
 for audio_type in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
  for emitter in find_children("*",audio_type,true,false):
   if emitter.playing or emitter.stream_paused:
    sounds.append({"player":emitter,"paused":emitter.stream_paused})
 return sounds

func _pause_hide_world_ui(route:StringName)->Array[Dictionary]:
 var controls:Array=[hud,watch.status,watch.hint,watch.requests.pin,watch.story]
 if route==&"chita":
  controls.append_array([intro.status,intro.goal,intro.subtitle,intro.station_hint,intro.station_caption])
 var states:Array[Dictionary]=[]
 for item in controls:
  if is_instance_valid(item):
   states.append({"ui":item,"visible":item.visible})
   item.hide()
 return states

func open_pause_menu()->bool:
 if _pause_active() or get_tree().paused:return false
 var route:=_pause_route()
 if route==&"":return false
 if not is_instance_valid(pause_panel):
  var source:Script=load("res://PausePanel.gd") if ResourceLoader.exists("res://PausePanel.gd","Script") else null
  if source==null:return false
  pause_panel=source.new()
  pause_panel.process_mode=Node.PROCESS_MODE_ALWAYS
  pause_panel.action_requested.connect(_pause_action)
  add_child(pause_panel)
 var stage:=_pause_stage_flag(route)
 var nodes:Array[Node]=[]
 for node in get_children():
  if node==pause_panel or node==control_panel:continue
  # The host routes events while the overlay is open. Do not let its authored
  # scene nodes inherit that temporary PROCESS_MODE_ALWAYS.
  if node.process_mode==Node.PROCESS_MODE_INHERIT:
   nodes.append(node)
   node.process_mode=Node.PROCESS_MODE_PAUSABLE
 pause_restore={"route":route,"running":running,"mouse":Input.mouse_mode,"voice_paused":voice.stream_paused,
  "node_mode":process_mode,"tree_paused":get_tree().paused,"nodes":nodes,"stage":stage,"audio":_pause_audio_snapshot(),"world_ui":_pause_hide_world_ui(route)}
 if not stage.is_empty():
  pause_restore.stage_value=stage[0].get(stage[1])
  stage[0].set(stage[1],true)
 cancel_live_scope()
 running=false
 voice.stream_paused=true
 process_mode=Node.PROCESS_MODE_ALWAYS
 get_tree().paused=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 pause_panel.present(pause_info())
 return true

func _release_pause()->void:
 if not _pause_active():return
 var state:=pause_restore
 pause_restore={}
 if is_instance_valid(pause_panel):pause_panel.suspend()
 var stage:Array=state.stage
 if not stage.is_empty() and is_instance_valid(stage[0]):stage[0].set(stage[1],state.stage_value)
 running=bool(state.running)
 process_mode=int(state.node_mode) as Node.ProcessMode
 for node in state.nodes:
  if is_instance_valid(node):node.process_mode=Node.PROCESS_MODE_INHERIT
 get_tree().paused=bool(state.tree_paused)
 for record in state.world_ui:
  if is_instance_valid(record.ui):record.ui.visible=bool(record.visible)
 # Godot sends audio pause/unpause notifications when world processing
 # changes. Reapply authored stream-specific pause states afterwards.
 for sound in state.audio:
  if is_instance_valid(sound.player):sound.player.stream_paused=bool(sound.paused)
 voice.stream_paused=bool(state.voice_paused)
 Input.mouse_mode=int(state.mouse) as Input.MouseMode
 input_router.neutral_before_move=true
 input_router.guard_next_mouse=true
 camera_turn_pending=false

func _pause_action(action:StringName)->void:
 if not _pause_panel_is_open() or _settings_are_open():return
 match action:
  &"resume":_release_pause()
  &"settings":
   if _pause_settings_allowed() and open_player_settings(true):pause_panel.suspend()
   else:pause_panel.set_status("Настройки недоступны в этом эпизоде")
  &"save",&"save_replace":
   if not _pause_save_allowed() or (action==&"save" and _pause_slot_occupied()):
    pause_panel.review_save(pause_info())
    return
   var ok:=false
   if pause_restore.get("route",&"")==&"chita":
    var source=_chita_checkpoint()
    ok=source!=null and source.save(intro)
   else:ok=watch.checkpoint(true)
   pause_panel.present(pause_info(),true)
   pause_panel.set_status(("Чита II сохранена" if pause_restore.get("route",&"")==&"chita" else "Рейс сохранён") if ok else "Не удалось записать сохранение")
  &"load",&"load_chita":
   var existing:=_valid_chita_save()!=null if action==&"load_chita" else watch.Save.fetch()!=null
   if existing:
    pause_exit_pending=true
    get_tree().set_meta("load_chita" if action==&"load_chita" else "load_duty",true)
    main_menu()
   else:
    pause_panel.present(pause_info(),true)
    pause_panel.set_status("Нет доступной контрольной точки")
  &"title":
   pause_exit_pending=true
   main_menu()

func cancel_live_scope()->void:
 input_router.cancel_scope()
 cam.fov=lerpf(68.,51.,sitmix)
 if is_instance_valid(watch.station.p):
  # The retreat cutscene owns its camera after search. Never restore its FOV from a stale release.
  if watch.station.phase=="search":watch.station.p.reset_scoped_view()
 elif is_instance_valid(yard) and yard.active and yard.has_method("reset_scoped_view"):yard.reset_scoped_view()
 if chapter!=null and chapter.mode=="walk" and is_instance_valid(chapter.platform):chapter.platform.reset_scoped_view()

func _control_focus_notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  input_router.set_focused(false)
  cancel_live_scope()
  camera_turn_pending=false
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
  input_router.set_focused(true)

func _interior_player_control()->bool:
 return running and intro==null and watch.station.p==null and not (is_instance_valid(yard) and yard.active) and chapter.mode=="" and watch.console.mode=="" and watch.sortie==null and (not watch.active or not watch.chart.visible)

func _freshen_aim_after_turn()->void:
 if not camera_turn_pending or not _interior_player_control():return
 player.rotation.y=yaw
 cam.rotation.x=pitch
 aim.force_raycast_update()
 update_aim_selection()

func update_aim_selection()->void:
 selected=""
 if aim.is_colliding() and is_instance_valid(aim.get_collider()):selected=aim.get_collider().get_meta("act","")
 if seated and absf(wrapf(yaw,-PI,PI))<.62 and pitch>-.32 and pitch<.26 and selected in ["","rest","seat"]:
  selected="sanka"
 if selected=="lamp" and not power:selected=""
 if selected=="blanket":
  if blanket!=17 or absf(aim.get_collision_point().z-watch.center(17)-1.77*watch.RATIO)>.866:selected="rest"
 if car==15 and selected=="rest" and aim.get_collision_point().z>1. and aim.get_collision_point().z<2.8 and aim.get_collision_point().x>.5 and aim.get_collision_point().y<1.38:selected="sleep"
 camera_turn_pending=false

func _input(e):
 if pause_exit_pending:return
 if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
  # Releases are global, even when the press owner is now behind pause, chart or a cut.
  cancel_live_scope()
 if _settings_are_open():
  if control_panel.consume_key(e):get_viewport().set_input_as_handled()
  return
 if _pause_panel_is_open():
  if pause_panel.consume_event(e):get_viewport().set_input_as_handled()
  return
 var raw:int=InputRouterScript.raw_key(e)
 if raw==KEY_F10 and open_player_settings():
  get_viewport().set_input_as_handled()
  return
 var pad_pause:bool=e is InputEventJoypadButton and input_router.key(e)==KEY_ESCAPE
 var legacy_pause:bool=raw==KEY_J and chapter.mode=="walk"
 if (raw in [KEY_ESCAPE,KEY_TAB] or (raw==KEY_F1 and watch.active) or pad_pause or legacy_pause) and open_pause_menu():
  get_viewport().set_input_as_handled()
  return
 if intro:
  intro.input_event(e)
  return
 if phone_note.input_event(e):return
 if not running and phone_note.letter_open and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_P:
  phone_note.open_note()
  return
 var control_key:int=input_router.key(e)
 if control_key==KEY_E or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
  _freshen_aim_after_turn()
 if watch.command(e):
  if not _interior_player_control() and not (is_instance_valid(yard) and yard.active and running):cancel_live_scope()
  return
 if weather.shortcut(e):return
 if chapter.command(e):return
 if not running:
  var menu_key:int=InputRouterScript.raw_key(e) if e is InputEventKey else control_key
  if menu_key!=KEY_NONE:
   if menu_key in [KEY_ESCAPE,KEY_TAB,KEY_J,KEY_I,KEY_M,KEY_N,KEY_ENTER,KEY_F1]:resume_play()
  if e is InputEventMouseButton and e.pressed:resume_play()
  return
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_B:
  if chapter.stopped and not (yard and yard.active):
   if car==30 and absf(player.position.z-watch.center(30)-7.53*watch.RATIO)<1.9:chapter.use("platform")
   else:announce("Выход на перрон у боковой двери вагона №30 со стороны №29.")
  else:toggle_yard()
  return
 if yard and yard.active:
  yard.input_event(e)
  return
 if e is InputEventMouseMotion:
  if "--crew" in OS.get_cmdline_user_args() or "--reel" in OS.get_cmdline_user_args() or "--portraits" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args():return
  var look:Vector2=input_router.mouse_look(e)
  yaw-=look.x
  pitch=clampf(pitch-look.y,-1.47,1.47)
  camera_turn_pending=camera_turn_pending or not look.is_zero_approx()
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_LEFT and cup:
   if sips>=3:
    announce("Кружка пуста.")
    return
   hands.sip()
  elif e.button_index==MOUSE_BUTTON_LEFT:interact()
  elif e.button_index==MOUSE_BUTTON_RIGHT:
   input_router.set_scope(&"train")
   if input_router.scope_active(&"train"):cam.fov=49.
 if control_key!=KEY_NONE:
  match control_key:
   KEY_E:interact()
   KEY_SPACE:seat()
   KEY_H:
    ui_on=not ui_on
    hud.visible=ui_on
   KEY_G:enter_tunnel()
   KEY_K:
    ride.enabled=not ride.enabled
    save_options()
    announce("Покачивание камеры включено" if ride.enabled else "Покачивание камеры выключено")

   KEY_F:
    torch.visible=not torch.visible
    effect(2.8)
   KEY_R:
    if cup:hands.release()
   KEY_V:switch_audio()
   KEY_T:
    if power and tunnel<=0:
     power=false
     tea=false
     repaired=false
     update_all()
     effect(.45)
     announce("Свет погас. Включи фонарь [F] и иди к щиту в вагоне 25.",7)
   KEY_I:letter()
   KEY_M:pause_page("АС-001     /     ВАГОН "+pad_num(car)+"\n\n00   Локомотив     •     13   Капитан     •     02–07   Экипаж и мастерская\n08–10   Жилые     •     11–14   Запасы и столовая     •     15   Чай\n16   Лазарет   •   17   Жилой     •     18   Отопление     •     19–24   Груз и пассажиры\n25   Щит     •     26   Жилой     •     27–30   Посадка\n\nНомера растут к хвосту.     Esc   закрыть")
   KEY_J:
    if chapter.enabled:chapter.journal()
    else:pause_page("ДИМА    /    ЗАПИСИ\n\n"+passage.journal()+"\n"+("Стук на крыше. У двери №16 удерживать E, чтобы опустить бронештору." if tunnel>0 else result)+"\n"+("Свет работает." if power else "Восстановить свет у щита в №25.")+"\n"+("Анна получила плед." if blanket==16 else "Отнести плед из №17 в №16." if blanket==17 else "Плед в сумке. Иду в №16.")+"\n"+("Нашёл письмо Кристины." if got_letter else "Прочитать письмо у окна в №15.")+"\n\nEsc   закрыть")

func letter():
 if chapter.got_mail():
  chapter.open_report()
  return
 got_letter=true
 chapter.save()
 pause_page("КРИСТИНА    /    ПИСЬМО\n\n«Дим, как приедешь, иди в столовую на вокзале.\nЯ тебе место займу. У батареи, как всегда».\n\nНа обороте — маяк, нарисованный красным карандашом.\n\nP   голосовое сообщение     •     Esc   закрыть")
 phone_note.set_letter(modal.text)
func swallow():
 sips+=1
 chapter.save()
 announce("На дне осталась заварка." if sips>=3 else "Сладко. Как любит Кристина." if sweet else "Горячий чай. Наконец-то можно согреть руки.")
 sleeper.level(hands.fps_mug if hands.has_method("fps_mug_on_table") else hands)
 sleeper.level(loaded[15].get_node("Mug"))
 effect(2.7)

func put_back():
 cup=false
 hands.reset()
 if loaded.has(15):update_room(15)
 announce("Кружка на столе.")
func update_all():
 sleeper.refresh()
 metal.set_shader_parameter("glow",1.0 if tea and power else 0.0)
 for i in loaded:update_room(i)
 cam.environment.ambient_light_energy=.39 if power else .062
 cam.environment.background_color=Color("405776") if power else Color("060b10")
 pines.visible=power
 amb.pitch_scale=1.0 if power else .91

func talk_to_tikhon():
 if car!=15 or not is_instance_valid(loaded.get(15)):return
 if not aim.is_colliding() or player.global_position.distance_to(aim.get_collision_point())>2.7:return
 if voice.left>.10:return
 var actor=loaded[15].get_node_or_null("Asleep")
 if not is_instance_valid(actor):return
 voice.say_at("NPC_TIKHON_01",aim.get_collision_point())
 announce("Тихон   /   Я здесь. Дайте только минуту…",3.9)

func interact():
 if watch.active and watch.requests.use(selected):return
 if selected=="":return
 if selected=="sleep":
  talk_to_tikhon()
  return
 var walker=roster.find_actor(selected)
 if walker:
  walker.talk()
  return
 if selected.begins_with("arrival"):
  chapter.talk_on_board(int(selected.right(1)))
  return
 if selected in ["receiver","intake","platform"]:
  if chapter.enabled:chapter.use(selected)
  else:announce("Для этого нужен рейс из Читы.")
  return
 effect(1.7)
 if passage.PROMPTS.has(selected):
  passage.interact(selected)
  return
 match selected:
  "sanka":talk()
  "sugar":
   if not sweet:
    cue_visible_touch("sugar")
    sweet=true
    chapter.save()
    announce("Один кусочек в чай. Второй оставлю Саньке.")
   else:announce("Последний кусочек для Саньки.")
  "frost":announce("Горелый! Он держится снаружи за поручень." if car==15 and loaded[15].get_node("Burned").visible else "В окне темно. Только отражение фонаря." if not power else "За окном бегут сосны. На внутренней стороне стекла тонкая корка льда.")
  "cup","tea":
   if cup:
    hands.release()
    return
   cup=true
   tea=power
   hands.take()
   update_all()
   announce("ЛКМ   отпить чай     •     "+input_router.binding_label(&"item_return")+"   поставить кружку" if cup else "Кружка на столе.")
  "letter":letter()
  "lamp":
   tea=not tea
   update_all()
   if not power:announce("Нет питания. Щит в №25.")
  "blanket":
   if blanket==17:
    cue_visible_touch("blanket")
    blanket=-1
    update_room(17)
    chapter.save()
    announce("Синий плед в сумке. Анна ждёт в лазарете №16.")
   else:announce("Плед уже забрали.")
  "doctor":
   if chapter.letter_car()==16:
    chapter.deliver()
    return
   if blanket==-1:
    blanket=16
    update_room(16)
    chapter.save()
   speak_near("warm" if blanket==16 else "berth","Anna",Vector3(-1.03,1.46,watch.center(car)+3.6))
   announce("Анна   /   Спасибо, Дима. Место готово. Одного возьмём отдельно." if blanket==16 else "Анна   /   Синий плед из №17 нужен для изолятора.")
  "panel":
   if power:announce("Освещение в норме.")
   else:
    cue_panel_control()
    repaired=true
    power=true
    update_all()
    chapter.save()
    announce("Вагоны снова освещены. Питание восстановлено.")
  "fan":announce("На схеме карандашом отмечен вентилятор из пятнадцатого.")
  "motor":announce("Металл дрожит. Под ногами пахнет машинным маслом.")
  "seat":
   if car==15:seat()
   else:announce("Протёртая красная обивка. Под лавкой чья-то сумка.")
  "drum":announce("Крышка в инее. На боку мелом написано «Не кантовать».")
  "crate":announce("На накладной старая печать депо Читы.")
  "rest":announce("Матрас ещё тёплый. Человек недавно встал.")
  "table":announce("Между страницами засохшая хвоя.")
  "door":
   if tunnel>0:return
   var body=aim.get_collider()
   if body:
    door_open[body.get_meta("n")]=1.7
    var grip: Node3D=body.get_node_or_null("DoorGrip")
    if is_instance_valid(grip):
     var side:=1. if grip.to_local(cam.global_position).z>=0. else -1.
     var surface:=grip.to_global(Vector3(0.,0.,.11*side))
     if hands.has_method("fps_touch"):hands.fps_touch(surface,grip.global_basis.z*side,grip,"door")
     mechanism_motion.press_grip(grip,side)

func cue_visible_touch(kind):
 if aim.is_colliding() and hands.has_method("fps_touch"):
  hands.fps_touch(aim.get_collision_point(),aim.get_collision_normal(),null,kind)

func cue_panel_control():
 var train_car: Node3D=loaded.get(25)
 if not is_instance_valid(train_car):return
 var button: Node3D=train_car.get_node_or_null("PowerControl")
 if not is_instance_valid(button):return
 var grip: Node3D=button.get_node("Toggle/TouchGrip")
 if hands.has_method("fps_touch"):
  hands.fps_touch(grip.global_position,button.global_basis.x*-1.,grip,"panel")
 mechanism_motion.press_panel(button)

func _physics_process(dt):
 if _pause_active():return
 if watch.station.p!=null:
  if input_router.scope_active(&"train"):cancel_live_scope()
  if watch.station.phase=="search":watch.station.p.walk(dt)
  return
 if watch.console.mode!="" or watch.sortie!=null or (watch.active and watch.chart.visible) or intro or not running:
  if input_router.scope_active(&"train"):cancel_live_scope()
  return
 if chapter.mode=="walk":
  if input_router.scope_active(&"train"):cancel_live_scope()
  chapter.platform.walk(dt)
  return
 if yard and yard.active:return
 if chapter.mode!="":
  if input_router.scope_active(&"train"):cancel_live_scope()
  return
 if power:passage.station_seconds=maxf(0.,passage.station_seconds-dt)
 var stick:Vector2=input_router.stick_look(dt)
 yaw-=stick.x
 pitch=clampf(pitch-stick.y,-1.47,1.47)
 player.rotation.y=yaw
 cam.rotation.x=pitch
 var v:Vector3=input_router.movement()
 crouch=input_router.held(&"crouch")
 if car==15:
  breach.advance(dt)
 if seated and v.length()>0:seat()
 sitmix=move_toward(sitmix,1. if seated else 0.,dt*2.7)
 if check:v=Vector3(0,0,-1) if frames<11000 else Vector3.ZERO
 var speed=4.8 if check else 1.55 if crouch else 4.85 if input_router.held(&"sprint") else 2.85
 var motion=roster.steer(player.position,player.basis*v*speed,dt)
 var velocity_xz=Vector2(player.velocity.x,player.velocity.z)
 var desired=Vector2(motion.x,motion.z)
 var accel=26. if desired.length_squared()<velocity_xz.length_squared() else 17.
 velocity_xz=velocity_xz.move_toward(desired,accel*dt)
 if seated or check:velocity_xz=desired
 player.velocity=Vector3(velocity_xz.x,-1.5,velocity_xz.y)
 player.move_and_slide()
 journey_audio.movement(crouch,speed>4.)
 if watch.active:player.position.z=maxf(player.position.z,watch.center(watch.tail)-6.68)
 var next=clampi(roundi(15-player.position.z/watch.LENGTH),0,30)
 if car!=next:
  if cup:put_back()
  if tunnel>0:breach.finish(false)
  car=next
  stream_rooms()
  if car==23 and not checked:
   checked=true
   announce("Сверху по обшивке что-то скребёт. Потом стихает.")
   effect(.65)
 roster.step(dt)
 for i in doors:
  var b=doors[i]
  var distance=abs(player.position.z-b.global_position.z)
  var was=b.position.x
  var left=maxf(0,door_open.get(i,0.)-dt)
  door_open[i]=left
  var target=1.81 if distance<2.26 or left>0 else 0.
  if i==15 and tunnel>0:
   # Never close the sliding panel through a crew member crossing the threshold.
   target=1.81 if roster.crossing(b.global_position.z) else 0.
  b.position.x=move_toward(was,target,dt*5.45)
  if was==0 and target>0 and distance<9.:journey_audio.panel(b.global_position,true)
  elif was>0 and b.position.x==0 and distance<9.:journey_audio.panel(b.global_position,false)
 bob+=dt*velocity_xz.length()*3.1
 standing_eye_height=lerpf(standing_eye_height,1.13 if crouch else 1.61,1.-exp(-dt*13.))
 var center=Vector3(0,standing_eye_height+(sin(bob)*.022*v.length() if ride.enabled else 0.),0)
 cam.position=center.lerp(player.to_local(Vector3(-1.72,1.282,2.415*watch.RATIO)),smoothstep(0.,1.,sitmix))
 cam.fov=49. if input_router.scope_active(&"train") else lerpf(68.,51.,sitmix)
 if not chapter.stopped:
  ride.step(self,dt)
  preload("res://Carriage.gd").sway(self)
 else:cam.rotation.z=0.
 if watch.active and watch.wave.busy() and ride.enabled:cam.position.y+=watch.wave.shake*.036*sin(watch.draw_age*57.)
 if cup:hands.advance(dt,v.length())
 hands.hold_light(dt,v.length())
 if hands.has_method("fps_tick"):hands.fps_tick(dt,v,velocity_xz.length(),crouch,speed>4.)
 mechanism_motion.step(dt,doors,loaded.get(25),power)
 pines.visible=power and car!=0
 pines.position.z=player.position.z
 for t in pines.get_children():
  if not chapter.stopped and t.mesh is CylinderMesh:t.position.z=wrapf(t.position.z+dt*13*watch.station.speed,-36,36)
 var route_header="АС–001     /     "+pad_num(car)+"    "+TYPES[car]+"       •       "+("Свет отключён" if not power else "Карымская • стоянка" if watch.active and chapter.stopped else "Курс на "+watch.next_stop() if watch.active else "Карымская • стоянка" if chapter.stopped else "Карымская — восток" if chapter.completed() else "Чита — Карымская")+"       •       "+weather.label()
 if top.text!=route_header:top.text=route_header
 if camera_turn_pending or not stick.is_zero_approx():aim.force_raycast_update()
 update_aim_selection()
 var prompts={"sleep":"Тихон  •  пассажир  /  Тихо позвать","sugar":"Сахарница","sanka":"Санька  •  попутчик  /  Поговорить","frost":"Посмотреть в окно","door":"Открыть переход","seat":"Осмотреть лавку","tea":"Поставить кружку" if cup else "Взять чай","cup":"Взять кружку","lamp":"Лампа","letter":"Письмо Кристины","rest":"Осмотреть полку","blanket":"Синий плед","doctor":"Анна  •  медик  /  Связаться","panel":"Проверить щит" if power else "Восстановить свет","drum":"Осмотреть бочку","crate":"Прочесть бирку","fan":"Осмотреть схему","motor":"Прислушаться","table":"Осмотреть листок"}
 if car==15:prompts.seat="Сесть напротив Саньки" if not seated else "Встать"
 prompts.merge(passage.PROMPTS)
 var worker=roster.find_actor(selected)
 if worker:
  prompts[selected]=roster.prompt(selected)
 if selected in ["receiver","intake","platform"]:prompts[selected]=watch.requests.prompt(selected) if watch.active else chapter.hint()
 if watch.active and selected in ["orlov","route"]:prompts[selected]=watch.requests.prompt(selected)
 if selected=="kolya":prompts[selected]="Коля  •  пассажир  /  Поговорить"
 if selected=="semen":prompts[selected]="Семён  •  пассажир  /  Поговорить"
 if selected=="driver":prompts[selected]="Михалыч  •  машинист  /  Поговорить" if car==0 else "Михалыч  •  машинист  /  Вызвать по рации"
 if selected.begins_with("arrival"):prompts[selected]="Поговорить   •   "+chapter.NAMES[int(selected.right(1))]
 if selected=="letter" and watch.active:prompts.letter="Открыть журнал рейса"
 if selected=="doctor" and chapter.letter_car()==16:prompts[selected]="Забрать письмо у Анны"
 tip.text="["+input_router.binding_label(&"interact")+"]   "+prompts[selected] if selected in prompts else ""
 if tunnel>0:breach.prompt()
 guidance(dt,"№%02d    %s"%[car,TYPES[car]],chapter.objective()[1] if chapter.enabled and not watch.active and tunnel<=0 else "")
 timer-=dt
 if timer<=0:info.text=""
 if check:test_step()
 if "--crew" in OS.get_cmdline_user_args():crew_test()
 if "--fittings" in OS.get_cmdline_user_args():
  frames+=1
  if frames in [1,32]:
   var cargo=frames==1
   player.position=Vector3(0,.05,watch.center(11)+1.5 if cargo else watch.center(0)+7.36)
   yaw=PI*.5 if cargo else -PI*.5
   pitch=-.8 if cargo else .19
  if frames in [26,58]:
   var wanted="drum" if frames==26 else "instruments"
   print("CHECK ",wanted," -> ",selected)
   if selected!=wanted:
    get_tree().quit(1)
    return
   interact()
   if frames==58:shutdown()
 if "--inside" in OS.get_cmdline_user_args():
  hud.hide()
  frames+=1
  if frames==1:
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   player.position=Vector3(0,.05,watch.center(11)+3.99)
   yaw=0.
   pitch=-.137
  if frames==44:
   capture_frame("cargo")
   player.position=Vector3(-.21,.05,watch.center(0)+6.05)
   yaw=-2.56
   pitch=.018
  if frames==94:
   capture_frame("side")
   shutdown()
 if "--interactions" in OS.get_cmdline_user_args():interaction_test()
 if "--breach" in OS.get_cmdline_user_args():breach_test()

func test_step():
 frames+=1
 if frames==1:
  print("BOOT_OK ",loaded.keys())
  var license_file:=FileAccess.open("user://godot-third-party-check.txt",FileAccess.WRITE)
  if license_file!=null:
   license_file.store_string(Engine.get_license_text()+char(10)+JSON.stringify(Engine.get_copyright_info(),"  ")+char(10))
   var licenses:=Engine.get_license_info()
   for key in licenses:license_file.store_string(key+char(10)+licenses[key]+char(10))
   license_file.close()
  else:
   push_warning("Engine license check could not write to its user data directory: %s"%FileAccess.get_open_error())
  yaw=0
  player.position.x=0
 if frames==3650:
  print("TAIL ",car," ",player.position)
  yaw=PI
 if frames==11000:
  print("WALK ",car," ",player.position)
  print("VISITED ",loaded.keys())
  print("ALL_CARS_OK")
  shutdown()
func _notification(what):
 _control_focus_notification(what)
 if what==NOTIFICATION_WM_CLOSE_REQUEST:
  shutdown()
func shutdown():
 _release_pause()
 set_process(false)
 journey_audio.stop_sounds()
 watch.stop_sounds()
 for actor in roster.workers:
  actor.footfall.stop()
  actor.footfall.stream=null
 chapter.halt()
 if intro:
  intro.pause=true
  intro.silence()
 voice.stop_voice()
 voice.stream=null
 running=false
 amb.stop()
 knock.stop()
 amb.stream=null
 knock.stream=null
 await get_tree().create_timer(.44).timeout
 get_tree().quit()

func _exit_tree():
 var idx=AudioServer.get_bus_index(rail_bus) if rail_bus!="" else -1
 if idx>0:AudioServer.remove_bus(idx)
 if is_instance_valid(chapter):chapter.halt()
 voice.stop_voice()
 voice.stream=null
 amb.stop()
 knock.stop()
 amb.stream=null
 knock.stream=null

var mood=0.
func update_spoken_line():
 if not is_instance_valid(spoken_line):return
 if intro!=null or not ui_on or voice.left<=0. or voice.stream_paused or not hud.visible:
  spoken_line.hide()
  return
 if phone_note.active or (watch.active and (watch.station.phase!="" or watch.story.visible)):
  spoken_line.hide()
  return
 var row=voice.pack.get(voice.stable_cue,{})
 if not row is Dictionary:
  spoken_line.hide()
  return
 var line=str(row.get("text",""))
 if line.is_empty() or (timer>0. and str(info.text).contains(line)):
  spoken_line.hide()
  return
 spoken_line.text=str(row.get("speaker",""))+"   /   "+line
 spoken_line.show()

func _process(_delta):
 if _pause_active():return
 if _settings_are_open() and intro==null:return
 update_spoken_line()
 mix_rails(_delta)
 weather.tick(_delta)
 journey_audio.tick(_delta)
 if intro:
  intro.advance(_delta)
  return
 watch.tick(_delta)
 if watch.station.p!=null:return
 if watch.console.mode!="" or watch.sortie!=null or (watch.active and watch.chart.visible):return
 chapter.advance(_delta)
 if chapter.mode!="":return
 if yard and yard.active:
  if running:
   yard.walk(_delta)
   journey_audio.movement(input_router.held(&"crouch"),input_router.held(&"sprint"),yard.view.global_position)
  return
 if "--crew-film" in OS.get_cmdline_user_args() and frames>0 and frames%104>=16 and frames%104<96:
  var image=get_viewport().get_texture().get_image()
  image.save_jpg(ProjectSettings.globalize_path("res://../../work/crew11/%04d.jpg"%(floori(frames/104.)*80+frames%104-16)),.96)
 if loaded.has(15):
  var npc=loaded[15].get_node_or_null("Sanka")
  if npc and running:
   npc.animate(_delta)
   loaded[15].get_node("Burned").animate(_delta)
 if "--reel" in OS.get_cmdline_user_args():
  hud.hide()
  frames+=1
  if frames==2:seat()
  if frames==372:talk()
  if frames==451:enter_tunnel()
  var follow=smoothstep(471.,509.,frames)*(1.-smoothstep(579.,603.,frames))
  yaw=.083+.753*follow
  pitch=-.119+.101*follow
  if frames>=24 and frames<600:
   var shot=get_viewport().get_texture().get_image()
   shot.save_jpg(ProjectSettings.globalize_path("res://../../work/preview07/%04d.jpg"%(frames-24)),.96)
  if frames==600:shutdown()
 if "--portraits" in OS.get_cmdline_user_args():
  hud.hide()
  frames+=1
  if frames==2:
   seat()
   tea=true
   update_all()
  if frames==62:
   capture_frame("sanka")
   enter_tunnel()
   yaw=.788
   pitch=-.023
  if frames==205:
   capture_frame("burned")
   print("OUTSIDE ",loaded[15].get_node("Burned").global_position)
   shutdown()
 if "--bench" in OS.get_cmdline_user_args():
  frames+=1
  if frames==5:
   tea=true
   update_all()
  if frames==50:bench_start=Time.get_ticks_msec()
  if frames==200:
   print("FPS AVG ",150000./(Time.get_ticks_msec()-bench_start))
   shutdown()
 if "--capture" in OS.get_cmdline_user_args():
  hud.visible=false
  frames+=1
  if frames==22:
   capture_frame("day")
  if frames==23:
   print("FOCUS ",selected)
   tea=true
   update_all()
  if frames==45:
   capture_frame("tea")
   seat()
   sitmix=1.
  if frames==60:
   print("SEATED ",selected)
   capture_frame("close")
   seat()
   sitmix=0.
   yaw=0
   pitch=-.11
   player.position=Vector3(0,.05,5.25)
  if frames==75:
   capture_frame("aisle")
   power=false
   torch.visible=true
   update_all()
  if frames==89:
   capture_frame("dark")
   player.position=Vector3(-.02,.05,3.54)
   yaw=.22
   pitch=-.11
   torch.visible=false
   power=true
   tea=true
   update_all()
  if frames==104:
   capture_frame("wide")
   print("FPS ",Engine.get_frames_per_second())
   shutdown()
func capture_frame(tag):
 var im=get_viewport().get_texture().get_image()
 im.save_png(ProjectSettings.globalize_path("res://../../work/"+tag+".png"))
 im.resize(832,468)
 im.save_png(ProjectSettings.globalize_path("res://../../work/"+tag+"-sm.png"))

func interaction_test():
 frames+=1
 if frames==2:seat()
 if frames==65:
  print("SEAT ",selected)
  interact()
  yaw=.33
  pitch=-.42
 if frames==79:
  print("CUP ",selected)
  interact()
 if frames==84:
  print("PICKED ",cup)
  put_back()
  enter_tunnel()
 if frames==279:
  print("TUNNEL ",not power)
  torch.visible=true
 if frames==350:breach.advance(35.)
 if frames==717:
  print("BLACKOUT ",not power," TALK ",talk_index," SITTING ",seated)
  seat()
  shutdown()

func simulate_key(key,down):
 var e=InputEventKey.new()
 e.physical_keycode=key
 e.pressed=down
 Input.parse_input_event(e)

func breach_test():
 frames+=1
 if frames==2:seat()
 if frames==45:
  for i in 5:talk()
  breach.advance(5.1)
 if frames==65:
  breach.advance(3.)
  simulate_key(KEY_W,true)
 if frames==69:
  yaw=0
  pitch=-.05
 if frames==159 and DisplayServer.get_name()!="headless":capture_frame("alarm")
 if frames==300:
  simulate_key(KEY_W,false)
  pitch=-.24
 if frames==316:
  print("FROM TABLE ",player.position," TARGET ",selected," DARK ",not power)
  if DisplayServer.get_name()!="headless":capture_frame("attack")
  simulate_key(KEY_E,true)
 if frames==398:
  print("TURN ",breach.turn," SLATS ",breach.slats.filter(func(o):return o.visible).size()," ROOF ",breach.roof.global_position)
  if DisplayServer.get_name()!="headless":capture_frame("lock")
 if frames==480:
  print("SUCCESS ",power," ",result)
  simulate_key(KEY_E,false)
  player.position.z=2.
  enter_tunnel()
  breach.advance(35.)
  print("FAILURE ",not power," ",result)
  selected="panel"
  interact()
  print("REPAIR ",power and repaired)
  shutdown()

func crew_test():
 var shots=[
  ["kolya",14,Vector3(.14,0,1.64),Vector3(-1.04,1.22,.84)],
  ["semen",14,Vector3(.14,0,1.42),Vector3(-1.,1.22,2.19)],
  ["orlov",1,Vector3(.17,0,1.89),Vector3(-1.,1.21,.86)],
  ["route",1,Vector3(.06,0,1.68),Vector3(-1.,.844,1.55)],
  ["orlov",1,Vector3(-.06,0,1.64),Vector3(-1.,1.24,.86)],
  ["instruments",0,Vector3(.07,0,5.61),Vector3(0,1.147,7.77)],
  ["driver",0,Vector3(.13,0,6.12),Vector3(-.71,1.22,6.99)],
  ["plate",0,Vector3(.01,0,6.54),Vector3(.841,1.326,7.665)],
  ["driver",0,Vector3(.17,0,6.24),Vector3(-.71,1.22,6.99)],
  ["drawing",0,Vector3(.09,0,6.97),Vector3(-.77,2.16,8.228)],
  ["driver",0,Vector3(.02,0,6.31),Vector3(-.71,1.22,6.99)]]
 var step=floori(frames/104.)
 if step>=shots.size():return
 var shot=shots[step]
 match frames%104:
  0:
   hud.hide()
   player.position=shot[2]+Vector3.BACK*watch.center(shot[1])
   var dir=shot[3]-shot[2]-Vector3.UP*1.61
   yaw=atan2(-dir.x,-dir.z)
   pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
  12:
   print("AIM ",shot[0]," actual ",selected)
   if selected!=shot[0]:
    push_error("Could not reach "+shot[0])
    get_tree().quit(1)
    return
   interact()
   if "--crew-film" in OS.get_cmdline_user_args():
    hud.show()
    for control in hud.get_children():control.visible=control==info
  96:hud.hide()
  22:
   if shot[0]=="instruments":pitch=-.034
  101:
   if DisplayServer.get_name()!="headless":capture_frame(shot[0])
   if step==shots.size()-1:
    print("VISITS ",passage.counts)
    if not (passage.counts.has("name") and passage.counts.has("sketch")):
     get_tree().quit(1)
     return
    shutdown()
 frames+=1
