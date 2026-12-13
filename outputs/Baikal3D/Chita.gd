extends Node3D
# The platform runs along the far side of the last carriage.
const EXIT=Vector3(2.17,.95,-16.76)
const START=Vector3(6.6,.95,17.4)
const GOLD="ffc36d"
const IRON="30363c"
const BRICK="784940"
var game
var car
var yard
var eye=Camera3D.new()
var mode="menu"
var crowd=[]
var pos=START
var yaw=0.
var pitch=0.
var time=0.
var age=0.
var distance=0.
var foot=0.
var remaining=26.
var pause=false
var choice=0
var menu=Control.new()
var layer=CanvasLayer.new()
var choices=[]
var status
var goal
var subtitle
var fade
var caption_time=0.
var bed=AudioStreamPlayer.new()
var steps=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var warm
var fires=[]
var batches={}
var rng=RandomNumberGenerator.new()
var auto=false

var near=false
var last_call=false
var danger=0.

func box(p,d,c,rot=Vector3.ZERO):
 if not batches.has(c):batches[c]=[]
 batches[c].append(Transform3D(Basis.from_euler(rot).scaled_local(d),p))

var surface_shader=Shader.new()
func surface(c):
 var m=ShaderMaterial.new()
 m.shader=surface_shader
 m.set_shader_parameter("tint",Color(c))
 m.set_shader_parameter("pat",yard.pat)
 return m

func bake():
 surface_shader.code="""shader_type spatial;
 uniform vec4 tint:source_color;
 uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
 varying vec3 p;
 varying vec3 up;
 void vertex(){
  p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  up=normalize(mat3(MODEL_MATRIX)*NORMAL);
 }
 void fragment(){
  vec2 uv=vec2(p.x+p.z*.61,p.y-p.z*.47+p.x*.15);
  float a=texture(pat,uv*.17).r;
  float b=texture(pat,uv*1.9).r;
  float c=texture(pat,uv*13.).r;
  vec3 base=pow(tint.rgb,vec3(1.48))*(.21+.53*a+.61*b+.47*c);
  float snow=smoothstep(.43,.71,a*.56+b*.31+c*.19)*smoothstep(.85,1.,up.y);
  if(p.y<1.01 && p.y>.91){
   float path=smoothstep(2.4,4.6,abs(p.x+5.9)+a+b);
   base*=.43+.75*path;
   snow*=.14+.69*path;
  }
  ALBEDO=mix(base,vec3(.29,.34,.43)*(.65+.45*b),snow);
  ROUGHNESS=.72+.18*b;
  NORMAL=normalize(NORMAL+.19*vec3(c-.5,b-.5,a-.5));
 }
 """
 for c in batches:
  var mm=MultiMesh.new()
  mm.mesh=game.proto[0]
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.instance_count=batches[c].size()
  for i in mm.instance_count:mm.set_instance_transform(i,batches[c][i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=yard.glow(c.substr(1),1.8) if c.begins_with("+") else surface(c)
  add_child(obj)

func signboard(text,p,angle,sz,color="ffe5b9"):
 var label=Label3D.new()
 label.text=text
 label.position=p
 label.rotation.y=angle
 label.font_size=96
 label.pixel_size=sz/96.
 label.outline_size=3
 label.modulate=Color(color)
 add_child(label)

func lamp(p,c,e,r):
 var bulb=OmniLight3D.new()
 bulb.position=p
 bulb.light_color=Color(c)
 bulb.light_energy=e
 bulb.omni_range=r
 add_child(bulb)
 return bulb

func plume(p,smoke):
 var dust=CPUParticles3D.new()
 dust.position=p
 dust.amount=43 if smoke else 125
 dust.lifetime=4.8 if smoke else 1.65
 dust.preprocess=dust.lifetime
 dust.direction=Vector3(.1,1,0)
 dust.gravity=Vector3(.55,1.,.04)
 dust.spread=24.
 dust.initial_velocity_min=1.6
 dust.initial_velocity_max=3.
 dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents=Vector3(1,.32,1)
 dust.mesh=QuadMesh.new()
 var mat=StandardMaterial3D.new()
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 var tex=GradientTexture2D.new()
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
 tex.gradient=Gradient.new()
 tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 mat.albedo_texture=tex
 dust.mesh.material=mat
 dust.scale_amount_min=2.1 if smoke else .32
 dust.scale_amount_max=4.1 if smoke else 1.65
 dust.color_ramp=Gradient.new()
 dust.color_ramp.colors=PackedColorArray([Color("422e2ae1"),Color("19192300")]) if smoke else PackedColorArray([Color("fff09e"),Color("ff5215"),Color("96251100")])
 dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(dust)

func station():
 box(Vector3(7,.42,-5),Vector3(10,.99,64),"545862")
 for j in 32:
  var z=25.-2.*j
  box(Vector3(7,.93,z),Vector3(9.92,.04,1.982),"818493" if j%3 else "767b85")
  box(Vector3(2.61,.952,z),Vector3(.12,.009,1.89),"c7a263")
  box(Vector3(9.8,.93,z),Vector3(1.34,.14,1.99),"aab6c6")
  for i in 4:
   box(Vector3(9.3+rng.randf(),1.,z+rng.randf()),Vector3(rng.randf_range(.2,1.3),.12,.33),"aab5bf",Vector3(0,rng.randf(),.09))
 # Island station, ticket hall and platform canopy.
 for j in 10:
  var z=19.-5.*j
  var h=8. if j!=4 else 11.
  if j not in [2,3,6]:
   box(Vector3(15,h*.5,z),Vector3(7,h,4.99),BRICK)
   for y in [1.32,4.78,h-.18]:
    box(Vector3(11.45,y,z),Vector3(.42,.27,5.02),"a28c78")
   for k in [-1,1]:
    for y in [3.1,6.27]:
     box(Vector3(11.47,y,z+1.12*k),Vector3(.14,2.38,1.69),"bd9678")
     box(Vector3(11.36,y,z+1.12*k),Vector3(.09,2.19,1.47),"+b46129" if (j+k+int(y))%4==0 else "1c252b")
     for side in [-1,0,1]:
      box(Vector3(11.25,y,z+1.12*k+side*.716),Vector3(.13,2.27,.065),IRON)
     box(Vector3(11.23,y+.31,z+1.12*k),Vector3(.1,.08,1.57),IRON)
  box(Vector3(9.7,3.35,z),Vector3(.2,4.85,.21),IRON)
  box(Vector3(9.7,1.33,z),Vector3(.43,.87,.49),"575756")
  for k in [-1,1]:
   box(Vector3(9.7,4.96,z+k*.84),Vector3(.14,.14,2.32),IRON,Vector3(k*-.71,0,0))
  box(Vector3(9.51,5.81,z),Vector3(4.5,.19,5.),IRON)
  box(Vector3(9.51,5.95,z),Vector3(4.6,.11,5.),"bac9cf")
  box(Vector3(8.43,5.61,z),Vector3(.24,.09,1.48),"+ffba65" if j%3 else IRON)
  if j%3:lamp(Vector3(8.43,5.36,z),"ffbe79",1.24,6.8)
 for z in [8.,-10.,-26.]:
  box(Vector3(8.21,4.62,z),Vector3(3.21,1.04,.15),"192634")
  for x in [7.05,9.37]:box(Vector3(x,5.36,z),Vector3(.05,.73,.06),IRON)
  signboard("Ч И Т А   II",Vector3(8.21,4.62,z+.085),0,.46)
 for i in 32:
  var h=rng.randf_range(8.,29.)
  var p=Vector3(rng.randf_range(22.,44.),0,rng.randf_range(-48.,42.))
  if i%2:p=Vector3(rng.randf_range(-34.,18.),0,-47.-rng.randf()*23.)
  box(p+Vector3.UP*h*.5,Vector3(7,h,7),"33323a")
  for j in int(h/2.5):
   for k in [-1,0,1]:
    var c="+ed6122" if rng.randf()<.17 else "131c26"
    box(p+Vector3(-3.52,2.5*j+1.4,k*2),Vector3(.1,1.,.92),c)
    box(p+Vector3(k*2,2.5*j+1.4,3.52),Vector3(.92,1.,.1),c)
 for p in [Vector3(13,1,7),Vector3(13,1,-11),Vector3(8,1,-29),Vector3(-6,1,-9),Vector3(17,9,-2),Vector3(0,9,-44)]:
  plume(p,false)
  plume(p+Vector3.UP*2,true)
  fires.append(lamp(p+Vector3.UP*2,"ff5d21",6.,12.))
 for j in 38:
  var p=Vector3(rng.randf_range(10,14),1.13,rng.randf_range(-24,17))
  box(p,Vector3(.68,.4,.96),IRON,Vector3(.11,j,.25))
 for k in [-1,1]:
  box(EXIT+Vector3(-.14,1.14,k*.71),Vector3(.23,2.32,.128),"e7a12d")
  box(EXIT+Vector3(.006,1.15,k*.66),Vector3(.044,2.25,.04),"+ffb436")
 box(EXIT+Vector3(-.149,1.14,0),Vector3(.134,2.26,1.39),"100f0e")
 box(EXIT+Vector3(-.08,2.42,0),Vector3(.29,.32,1.73),"c9801e")
 box(EXIT+Vector3(.38,.083,0),Vector3(1.19,.18,1.55),IRON)
 box(EXIT+Vector3(.07,.22,0),Vector3(.67,.14,1.55),"b88239")
 box(EXIT+Vector3(.47,3.,0),Vector3(1.78,.65,.16),"33251a")
 signboard("↓  30",EXIT+Vector3(.47,3.,.1),0,.39,GOLD)
 warm=lamp(EXIT+Vector3(.9,2,0),GOLD,3.1,4.66)
 bake()

func text_at(parent,txt,x,y,w,h,size,color="f1ede4",center=false):
 var l=Label.new()
 l.text=txt
 l.position=Vector2(x,y)
 l.size=Vector2(w,h)
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",Color(color))
 l.add_theme_color_override("font_shadow_color",Color("000000cb"))
 l.add_theme_constant_override("shadow_offset_y",2)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(l)
 return l

func ui():
 add_child(layer)
 layer.layer=7
 layer.add_child(menu)
 menu.size=Vector2(1440,810)
 var shade=TextureRect.new()
 shade.size=menu.size
 shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var grad=GradientTexture2D.new()
 grad.gradient=Gradient.new()
 grad.gradient.colors=PackedColorArray([Color("080e16fd"),Color("080e16df"),Color("080e1600")])
 grad.gradient.offsets=PackedFloat32Array([0.,.29,.81])
 grad.fill_to=Vector2(1,0)
 shade.texture=grad
 menu.add_child(shade)
 text_at(menu,"А С – 0 0 1     /     З А Б А Й К А Л Ь Е",91,119,554,38,19,GOLD)
 var title=text_at(menu,"БАЙКАЛ",83,177,651,149,116)
 var font=SystemFont.new()
 font.font_names=PackedStringArray(["Bahnschrift","Arial"])
 font.font_weight=800
 title.add_theme_font_override("font",font)
 text_at(menu,"ЧИТА   —   КАРЫМСКАЯ",94,316,560,39,20,"b6c1cb")
 for i in 4:
  var btn=Button.new()
  btn.position=Vector2(86,419+57*i)
  btn.size=Vector2(414,51)
  btn.text=["Начать эвакуацию","Вагон №15","Осмотреть поезд","Выйти"][i]
  btn.flat=true
  btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
  btn.focus_mode=Control.FOCUS_NONE
  btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
  btn.add_theme_font_size_override("font_size",25)
  btn.mouse_entered.connect(select.bind(i))
  btn.pressed.connect(choose.bind(i))
  choices.append(btn)
  menu.add_child(btn)
 text_at(menu,"↑ ↓   ВЫБОР         ENTER   ПОДТВЕРДИТЬ",94,735,620,36,16,"9aa6b2")
 text_at(menu,"ПРОБНАЯ СБОРКА    /    18",1123,735,325,36,16,"c7ccd1")
 select(0)
 status=text_at(layer,"",48,33,1250,50,24)
 goal=text_at(layer,"",48,79,1280,40,20,GOLD)
 subtitle=text_at(layer,"",0,680,1440,96,26,"ffffff",true)
 subtitle.add_theme_constant_override("outline_size",6)
 fade=ColorRect.new()
 fade.size=menu.size
 fade.color=Color.BLACK
 fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(fade)
 layer.move_child(fade,1)

func select(i):
 choice=wrapi(i,0,4)
 for j in 4:
  choices[j].add_theme_color_override("font_color",Color(GOLD if j==choice else "d3d9df"))
  choices[j].text=("  ▸   " if j==choice else "       ")+["Начать эвакуацию","Вагон №15","Осмотреть поезд","Выйти"][j]

func choose(i):
 if mode!="menu":return
 match i:
  0:start()
  1:finish(false)
  2:finish(true)
  3:game.shutdown()

func build(g):
 game=g
 game.toggle_yard()
 yard=game.yard
 car=self
 yard.add_child(self)
 position.z=-558.
 rotation.y=PI
 rng.seed=3018
 add_child(eye)
 eye.environment=yard.view.environment.duplicate()
 eye.environment.fog_density=.015
 eye.environment.fog_light_color=Color("36445c")
 eye.near=.04
 eye.far=240.
 eye.fov=67.
 eye.make_current()
 game.hud.hide()
 game.amb.volume_db=-80.
 auto="--chita-test" in OS.get_cmdline_user_args()
 station()
 for i in 11:
  var actor=preload("res://Runner.gd").new()
  actor.spawn(self,i,i>=8)
  crowd.append(actor)
 for sound in [bed,steps,fx]:add_child(sound)
 bed.stream=game.voice.clip("platform")
 bed.stream.loop=true
 steps.stream=game.voice.clip("step")
 if DisplayServer.get_name()!="headless":bed.play()
 ui()
 front()

func silence():
 for audio in [bed,steps,fx]:
  audio.stop()
  audio.stream=null

func front():
 mode="menu"
 age=0.
 pause=false
 menu.show()
 status.text=""
 goal.text=""
 subtitle.text=""
 game.voice.stop()
 fx.stop()
 bed.stream_paused=false
 bed.volume_db=-22 if game.vol>-50 else -80
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for actor in crowd:actor.hide()

func start():
 mode="run"
 menu.hide()
 age=0.
 pos=START
 yaw=.112
 pitch=-.078
 distance=0.
 foot=0.
 pause=false
 last_call=false
 near=false
 remaining=26.
 danger=0.
 bed.volume_db=-9 if game.vol>-50 else -80
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if auto else Input.MOUSE_MODE_CAPTURED
 for actor in crowd:actor.show()
 walkers(0.)
 say("alert","Диспетчер   /   Внимание! В Чите прорван периметр. Эвакуация с первого пути!",4.45)

func say(id,line,seconds):
 game.voice.say(id)
 subtitle.text=line
 caption_time=seconds

func sound(id):
 fx.stream=game.voice.clip(id)
 fx.volume_db=game.vol+5.
 if DisplayServer.get_name()!="headless":fx.play()

func board():
 if not near or mode!="run":return
 mode="boarding"
 age=0.
 goal.text=""
 status.text=""
 say("last","Проводник   /   Давай руку! Всё, закрываю!",2.3)

func finish(outside,story=false):
 mode="end"
 game.voice.stop()
 game.voice.stream_paused=false
 silence()
 yard.show_yard(false)
 yard.home()
 game.intro=null
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if outside:game.toggle_yard()
 elif story:
  game.tea=true
  game.update_all()
  game.seat()
  game.sitmix=1.
  game.voice.say("safe")
  game.announce("Санька    /    Дим, ты как? Дыши. Чаю налить?     [E]   ответить",6.)
 hide()
 layer.hide()
 queue_free()

func input_event(e):
 if mode=="run" and not pause and e is InputEventMouseMotion and not auto:
  yaw-=e.relative.x*.0022
  pitch=clampf(pitch-e.relative.y*.0022,-1.34,1.34)
 if not (e is InputEventKey and e.pressed and not e.echo):return
 var k=e.physical_keycode
 if k==KEY_V:
  game.vol=-80 if game.vol>-50 else -12
  game.voice.volume_db=-80 if game.vol<-50 else -2
  game.knock.volume_db=game.vol
  bed.volume_db=-80 if game.vol<-50 else -22 if mode=="menu" else -9
  fx.volume_db=game.vol+5.
  steps.volume_db=game.vol
 if mode=="menu":
  if k in [KEY_UP,KEY_W]:select(choice-1)
  if k in [KEY_DOWN,KEY_S]:select(choice+1)
  if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:choose(choice)
 elif mode=="lost":
  if k==KEY_ESCAPE:front()
  elif k in [KEY_R,KEY_ENTER]:start()
 elif mode=="run":
  if k==KEY_ESCAPE:
   pause=not pause
   game.voice.stream_paused=pause
   bed.stream_paused=pause
   fx.stream_paused=pause
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if pause else Input.MOUSE_MODE_CAPTURED
   if pause:
    status.text="ПАУЗА    /    ЧИТА II"
    goal.text="Esc   продолжить       M   главное меню"
  elif pause:
   if k==KEY_M:
    game.voice.stream_paused=false
    fx.stream_paused=false
    front()
  elif k==KEY_E:board()

func walkers(dt):
 for i in crowd.size():
  var actor=crowd[i]
  var rate=3.64+.16*(i%4)
  var z=18.7-(i%4)*2.11-4.1*floori(i/4.)-rate*age
  var x=3.47+fmod(i*2.137,5.32)
  var dir=Vector3.FORWARD
  if i<8:
   var bend=smoothstep(0.,6.,EXIT.z+6.-z)
   x=lerpf(x,2.,bend)
   dir.x=-bend*2.
   actor.visible=z>EXIT.z-.05
  else:
   var start_at=[Vector3(14,.95,-10),Vector3(13,.95,6),Vector3(6,.95,23)][i-8]
   var chase=smoothstep(0.,1.,maxf(age-1.,0.)/4.)
   var target=Vector3(7.7,.95,start_at.z-3)
   if i==10:
    target=Vector3(5.1,.95,21.-age*1.52)
    chase=1.
   var p=start_at.lerp(target,chase)
   if i==8:
    p.x=lerpf(13.,6.15,smoothstep(2.,6.,age))
    p.z=-11.+clampf(age-4.,0.,4.7)*2.1
   elif i==9:
    p.x=lerpf(14.,8.,smoothstep(.5,3.8,age))
    p.z=4.8+clampf(age-2.8,0.,4.)*2.7
   if i!=10 and age>8.8:
    p=p.lerp(Vector3(8.76,.95,-16.),smoothstep(8.8,17.,age))
   if age>6. and i==10:
    var trail=Vector3(actor.position.x,.95,actor.position.z)
    p=trail.move_toward(pos,dt*2.08)
   x=p.x
   z=p.z
   dir=(pos-p).normalized() if age<8.8 or i==10 else Vector3.FORWARD
  if not actor.visible:continue
  actor.position=Vector3(x,0,z)
  if i<8 and actor.position.distance_to(Vector3(pos.x,0,pos.z))<.64:
   actor.position.x+=.56 if x>=pos.x else -.56
  actor.rotation.y=atan2(dir.x,dir.z)
  actor.stride(dt if i<8 or i==10 or age<17. else dt*.2,rate)

func lose(reason):
 mode="lost"
 game.voice.stop()
 status.text=reason
 goal.text="R   повторить посадку       Esc   главное меню"
 subtitle.text=""
 bed.volume_db=-22 if game.vol>-50 else -80
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func run(dt):
 var previous=age-dt
 if previous<4.6 and age>=4.6:say("run","Санька   /   Димка! За мной! К жёлтой двери!",2.9)
 if previous<7.8 and age>=7.8:say("hurry","Пассажирка   /   Они на площади! Скорее, скорее!",2.9)
 if previous<5.4 and age>=5.4:sound("growl")
 var v=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
 v=v.rotated(Vector3.UP,yaw)
 var speed=5.35 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.25
 if auto:
  v=(EXIT-pos).normalized() if age>1.3 else Vector3.ZERO
  yaw=lerp_angle(yaw,atan2(pos.x-EXIT.x,pos.z-EXIT.z),dt*4.)
 var old=pos
 pos+=v*dt*speed
 pos.x=clampf(pos.x,2.52,9.11)
 pos.z=clampf(pos.z,-19.9,20.)
 var moved=pos.distance_to(old)
 distance+=moved
 foot-=moved
 if foot<0.:
  foot=.87 if speed>4 else .73
  steps.pitch_scale=rng.randf_range(.91,1.09)
  steps.volume_db=game.vol+3.
  if DisplayServer.get_name()!="headless":steps.play()
 eye.position=pos+Vector3(0,1.61+sin(distance*4.1)*minf(.042,moved*1.2),0)
 eye.rotation=Vector3(pitch,yaw,0)
 var d=pos.distance_to(EXIT)
 near=d<2.32
 remaining=26.-age
 status.text="ЧИТА II     /     ПУТЬ 1                                     ДО ОТПРАВЛЕНИЯ    00:%02d"%maxi(0,ceili(remaining))
 goal.text="E    Сесть в вагон №30" if near else "К жёлтой двери    •    %d м       WASD   идти     Shift   бежать"%ceili(d)
 var gap=100.
 for i in [8,9,10]:
  var p=crowd[i].position
  gap=minf(gap,Vector2(p.x-pos.x,p.z-pos.z).length())
 if gap<2.1 and not near:
  goal.text="Заражённый рядом!     Shift   бежать вдоль поезда"
 if gap<.97:
  if danger==0.:sound("growl")
  danger+=dt
 else:danger=maxf(0.,danger-dt*3.)
 if near and auto:board()
 elif remaining<=0.:lose("ЧИТА II    /    ПОЕЗД УШЁЛ")
 elif danger>.48:lose("ЧИТА II    /    ЗАРАЖЁННЫЙ ДОГНАЛ ДИМУ")

func advance(dt):
 if pause or mode=="end":return
 time+=dt
 age+=dt
 caption_time-=dt
 if caption_time<=0.:subtitle.text=""
 for j in fires.size():fires[j].light_energy=5.3+1.6*sin(time*13.+j)+.66*cos(time*26.)
 if mode=="menu":
  eye.position=Vector3(8.7,2.38+.084*sin(time*.45),8.7)
  eye.look_at(to_global(Vector3(-3.2,2.9,-1.7)),Vector3.UP)
  fade.color.a=1.-smoothstep(0.,.65,age)
  if auto and age>2.5:start()
 elif mode=="run":
  fade.color.a=1.-smoothstep(0.,.26,age)
  walkers(dt)
  run(dt)
 elif mode=="lost":fade.color.a=.66
 elif mode=="boarding":
  for actor in crowd:actor.hide()
  eye.position=eye.position.lerp(EXIT+Vector3(.26,1.65,0),1.-exp(-dt*2.1))
  eye.rotation.y=lerp_angle(eye.rotation.y,PI*.5,dt*4.)
  fade.color.a=smoothstep(.32,1.17,age)
  if age>1.18 and not last_call:
   last_call=true
   sound("depart")
   bed.stop()
  if age>2.38 and status.text=="":
   status.text="ЗА ЧИТОЙ    /    ВАГОН 15"
   say("go","Орлов   /   Михалыч, все внутри. Отправляйся!",3.)
  if age>5.6:
   finish(false,true)
   return
 yard.flakes.position=yard.to_local(eye.global_position)+Vector3.UP*3.
