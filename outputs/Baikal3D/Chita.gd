extends Node3D
# The platform runs along the far side of the last carriage.
const EXIT=Vector3(2.17,.95,-16.76)
const START=Vector3(6.6,.95,17.4)
const GOLD="ffc36d"
const IRON="30363c"
const BRICK="784940"
# Roles follow the visible actor slots, not the generated character mesh.
# Slots 8–10 are infected and deliberately never offer dialogue.
const STATION_CAST=[
 ["Любовь","Мать Вити; ищет ребёнка","S01_06","Красная шапка! Кто видел девочку в красной шапке?"],
 ["Витя","Пассажир","S01_07","Она у меня! Мам, сюда, сюда!"],
 ["Галина","Дежурная по станции","ST01_02","Не задерживайтесь. Вагон с жёлтой дверью дальше по перрону."],
 ["Лида","Пассажирка","ST01_03","Я оставила чемодан у лавки. Там ничего важнее билета."],
 ["Аркадий","Носильщик на перроне","ST01_04","Край перрона не видно. Держитесь ближе к вагонам."],
 ["Степан","Пассажир","ST01_05","Соседку уже посадили. Теперь мне бы до двери дойти."],
 ["Соня","Пассажирка","",""],
 ["Анатолий","Проводник; помогает Соне","",""]]
var station_voice=AudioStreamPlayer3D.new()
var station_hint:Label
var station_caption:Label
var station_target=-1
var station_speaker=-1
var station_seconds=0.
var station_heard={}
const STORY_GESTURES=preload("res://StoryGestures.gd")
var station_gesture_mix:Dictionary={}
var station_gesture_mouth:Dictionary={}
var station_gesture_target:Dictionary={}
var game
var car
var yard
var eye=Camera3D.new()
var mode="menu"
var witnessed=false
var watched=0.
var bulletin
var crowd=[]
var background_trees=[]
var stop_index=0
const VIEWS=[
 [Vector3(4.,2.77,13.),Vector3(11.62,5.1,-3.3),"Перрон"],
 [Vector3(3.2,4.8,-8.2),Vector3(14.,7.3,-19.),"Западный корпус"],
 [Vector3(29.46,6.52,5.17),Vector3(19.4,5.02,-3.45),"Привокзальная площадь"],
 [Vector3(5.,12.45,25.9),Vector3(12.3,4.4,-5.7),"Пути и город"]]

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
var menu=preload("res://Title.gd").new()
var compartment=preload("res://Compartment.gd").new()
var layer=CanvasLayer.new()
var menu_order=[]
var status
var goal
var subtitle
var fade
var caption_time=0.
var postroll_bridge:TextureRect
var bed=AudioStreamPlayer.new()
var steps=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var title_music=AudioStreamPlayer.new()
var title_train=AudioStreamPlayer.new()
var title_music_fade: Tween
const TITLE_MUSIC_GAIN_DB=2.0
const TITLE_TRAIN_GAIN_DB=-9.0
const PLATFORM_BED_DB=-18.
const PLATFORM_DUCK_DB=-27.
const STATION_FIRE_STEADY_ENERGY=2.4
const PLATFORM_FX_TRIM_DB=-6.
const PLATFORM_STEPS_TRIM_DB=-8.
var TITLE_TRAIN=AudioStreamWAV.load_from_file("res://audio/menu_train.wav")
var TITLE_MUSIC=AudioStreamWAV.load_from_file("res://audio/menu_score.wav")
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
  up=normalize(MODEL_NORMAL_MATRIX*NORMAL);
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
  ALBEDO=mix(base*(1.-.52*smoothstep(9.,11.,abs(p.x))),vec3(.29,.34,.43)*(.65+.45*b),snow);
  ROUGHNESS=.72+.18*b;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(.19*vec3(c-.5,b-.5,a-.5)));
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
  obj.material_override=yard.glow(c.substr(1),1.15) if c.begins_with("+") else surface(c)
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
 dust.amount=55 if smoke else 186
 dust.lifetime=4.8 if smoke else 1.12
 dust.preprocess=dust.lifetime
 dust.direction=Vector3(.1,1,0)
 dust.gravity=Vector3(.55,1.,.04)
 dust.spread=24.
 dust.initial_velocity_min=.56 if not smoke else 1.6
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
 dust.scale_amount_min=2.1 if smoke else .16
 dust.scale_amount_max=4.1 if smoke else 1.16
 if not smoke:
  dust.scale_amount_curve=Curve.new()
  dust.scale_amount_curve.add_point(Vector2(0.,1.))
  dust.scale_amount_curve.add_point(Vector2(1.,.04))
  dust.mesh.size=Vector2(.94,2.9)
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
 preload("res://Station.gd").new().construct(self)
 for p in [Vector3(14,1,8.4),Vector3(13,1,-11),Vector3(8,1,-29),Vector3(-6,1,-9),Vector3(16,7.7,-1),Vector3(-7,1,-35)]:
  plume(p,false)
  plume(p+Vector3.UP*2,true)
  fires.append(lamp(p+Vector3.UP*2,"ff5d21",STATION_FIRE_STEADY_ENERGY if game.watch.wave.low_flash else 6.,12.))
 for j in 16:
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
 add_child(compartment)
 compartment.make_scene(game)
 menu.setup(self)
 status=text_at(layer,"",48,33,1250,50,24)
 goal=text_at(layer,"",48,79,1280,40,20,GOLD)
 subtitle=text_at(layer,"",0,680,1440,96,26,"ffffff",true)
 subtitle.add_theme_constant_override("outline_size",6)
 station_hint=text_at(layer,"",0,555,1440,38,19,GOLD,true)
 station_hint.add_theme_constant_override("outline_size",5)
 station_caption=text_at(layer,"",0,615,1440,48,21,"ffdda6",true)
 station_caption.add_theme_constant_override("outline_size",5)
 fade=ColorRect.new()
 fade.size=menu.size
 fade.color=Color.BLACK
 fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(fade)
 layer.move_child(fade,2)

func select(i):
 choice=i
 menu.queue_redraw()

func leave_front():
 stop_title_mix()
 menu.reel.clear()
 menu.reel.release_cast()
 menu.hide()
 compartment.noise.stop()
 compartment.hide()
 yard.sun.show()
 eye.make_current()
 game.amb.volume_db=-80

func refresh_subtitle_preferences()->void:
 if game.player_settings==null:return
 if is_instance_valid(subtitle):game.player_settings.apply_subtitle(subtitle,26)
 if is_instance_valid(station_caption):game.player_settings.apply_subtitle(station_caption,21)

func open_about_page()->void:
 menu.open(16)

func choose(i, slot: StringName=&"auto"):
 if mode!="menu":return
 if i==15:
  game.open_player_settings()
  return
 if i not in menu_order:return
 if i!=choice:select(i)
 match i:
  13:
   var rail_source=preload("res://Checkpoint.gd")
   var station_source=preload("res://ChitaCheckpoint.gd")
   var saved=rail_source.fetch()
   var station_saved=station_source.fetch()
   if slot==&"chita":
    if station_saved!=null:resume_station_checkpoint(station_saved)
    return
   if slot==&"auto" and station_saved!=null:
    var rail_time:int=rail_source.newest_valid_mtime() if saved!=null else 0
    var station_time:int=station_source.newest_valid_mtime()
    if saved==null or station_time>rail_time:
     if resume_station_checkpoint(station_saved):return
   if saved!=null:
    get_tree().set_meta("bulletin_seen",true)
    finish(false,true)
    rail_source.restore(game.watch,saved)
  0:prologue()
  8:menu.open(i)
  9:menu.back()
  16:open_about_page()
  10:
   var toggle=InputEventKey.new()
   toggle.physical_keycode=KEY_V
   toggle.pressed=true
   input_event(toggle)
  14:
   game.character_quality=(game.character_quality+1)%3
   game.save_options()
   menu.queue_redraw()
  11:
   game.ride.enabled=not game.ride.enabled
   game.save_options()
   menu.queue_redraw()
  6:game.shutdown()

func build(g):
 game=g
 game.toggle_yard()
 yard=game.yard
 for prop in yard.get_children():
  if prop is MultiMeshInstance3D and prop.visibility_range_end in [156.,161.]:
   background_trees.append(prop)
   prop.hide()
 car=self
 yard.add_child(self)
 position.x=-.71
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
  if i<STATION_CAST.size():actor.set_meta("station_role",STATION_CAST[i][0])
 for player_node in [bed,steps,fx,title_music,title_train,station_voice]:add_child(player_node)
 station_voice.name="StationConversation"
 station_voice.unit_size=3.
 station_voice.max_distance=12.
 station_voice.attenuation_filter_cutoff_hz=4000.
 if game.voice.has_method("route_bus"):station_voice.bus=game.voice.route_bus("near")
 if game.player_settings!=null:game.player_settings.link_intro_audio(self)
 title_music.name="TitleMusic"
 title_train.name="TitleTrain"
 title_music.stream=whole_pcm16_loop(TITLE_MUSIC)
 title_train.stream=whole_pcm16_loop(TITLE_TRAIN)
 bed.stream=game.voice.clip("platform")
 bed.stream.loop=true
 steps.stream=game.voice.clip("step")
 ui()
 refresh_subtitle_preferences()
 front()

func whole_pcm16_loop(source: AudioStreamWAV) -> AudioStreamWAV:
 var score: AudioStreamWAV=source.duplicate()
 score.loop_mode=AudioStreamWAV.LOOP_FORWARD
 score.loop_begin=0
 score.loop_end=score.data.size() >> (2 if score.stereo else 1)
 return score

func stop_title_mix():
 if title_music_fade and title_music_fade.is_valid():title_music_fade.kill()
 title_music.stop()
 title_train.stop()
 title_music.volume_db=-60.
 title_train.volume_db=-60.

func sync_title_mix():
 if mode!="menu" or game.vol<-50:
  stop_title_mix()
  return
 if DisplayServer.get_name()=="headless" or (title_music.playing and title_train.playing):return
 title_music.volume_db=-46.
 title_train.volume_db=-48.
 title_music.play()
 title_train.play()
 title_music_fade=create_tween()
 title_music_fade.tween_property(title_music,"volume_db",TITLE_MUSIC_GAIN_DB,.75)
 title_music_fade.parallel().tween_property(title_train,"volume_db",TITLE_TRAIN_GAIN_DB,.75)

func stop_dialogue():
 clear_station_speech()
 if game.voice.has_method("stop_voice"):game.voice.stop_voice()
 else:game.voice.stop()

func silence():
 stop_title_mix()
 menu.reel.release_cast()
 compartment.noise.stop()
 for audio in [bed,steps,fx,title_music,title_train]:
  audio.stop()
  audio.stream=null

func front():
 remove_postroll_bridge()
 clear_station_speech()
 mode="menu"
 age=0.
 pause=false
 menu.show()
 menu.open(0)
 menu.reel.display(menu.reel.current)
 yard.sun.hide()
 game.amb.volume_db=-80.
 status.text=""
 goal.text=""
 subtitle.text=""
 stop_dialogue()
 fx.stop()
 steps.stop()
 game.knock.stop()
 compartment.noise.stop()
 bed.stop()
 bed.stream_paused=false
 sync_title_mix()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for actor in crowd:actor.hide()

func prologue():
 # The scene reloads on return to the title. SceneTree survives until quit.
 if get_tree().has_meta("bulletin_seen"):
  start()
  return
 get_tree().set_meta("bulletin_seen",true)
 mode="news"
 stop_title_mix()
 menu.hide()
 fade.color.a=0.
 age=0.
 bed.volume_db=-80
 game.amb.volume_db=-80
 bulletin=preload("res://Bulletin.gd").new()
 bulletin.begin(self)

func remove_postroll_bridge():
 if postroll_bridge!=null:
  postroll_bridge.hide()
  postroll_bridge.queue_free()
  postroll_bridge=null

func start(bridge_texture:Texture2D=null):
 remove_postroll_bridge()
 if bulletin:
  bulletin.stop()
  bulletin=null
 goal.text=""
 mode="run"
 witnessed=false
 watched=0.
 leave_front()
 age=0.
 pos=START
 yaw=.112
 pitch=-.078
 # The current camera is painted immediately, even when the video finishes mid-frame.
 eye.position=pos+Vector3(0,1.61,0)
 eye.rotation=Vector3(pitch,yaw,0)
 yard.flakes.position=yard.to_local(eye.global_position)+Vector3.UP*3.
 fade.color.a=1. if bridge_texture==null else 0.
 if bridge_texture!=null:
  postroll_bridge=TextureRect.new()
  postroll_bridge.texture=bridge_texture
  postroll_bridge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  postroll_bridge.size=menu.size
  postroll_bridge.mouse_filter=Control.MOUSE_FILTER_IGNORE
  layer.add_child(postroll_bridge)
  # Draw over the 3D world, below gameplay captions and prompts.
  layer.move_child(postroll_bridge,3)
 distance=0.
 foot=0.
 pause=false
 last_call=false
 near=false
 clear_station_speech()
 station_heard.clear()
 station_gesture_mix.clear()
 station_gesture_mouth.clear()
 station_gesture_target.clear()
 remaining=26.
 danger=0.
 bed.volume_db=PLATFORM_DUCK_DB if game.vol>-50 else -80.0
 if not bed.playing and DisplayServer.get_name()!="headless":bed.play()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if auto else Input.MOUSE_MODE_CAPTURED
 for actor in crowd:actor.show()
 walkers(0.)
 say("alert","Диктор вокзала   /   Внимание! В Чите прорван периметр. Эвакуация с первого пути!",4.40)

func say(id,line,seconds):
 if id=="alert" and game.voice.has_method("say_channel"):
  game.voice.say_channel("CHITA_PA_ALERT","station_pa")
 elif id=="last" and game.voice.has_method("say_at"):
  game.voice.say_at(id,to_global(EXIT+Vector3.UP*1.47))
 elif id in ["S01_02","S01_03","S01_05"] and crowd.size()>7 and game.voice.has_method("say_at"):
  var actor= crowd[6] if id=="S01_02" else crowd[7]
  game.voice.say_at(id,actor.global_position+Vector3.UP*1.05)
 else:
  game.voice.say(id)
 subtitle.text=line
 caption_time=seconds

func sound(id):
 fx.stream=game.voice.clip(id)
 fx.volume_db=game.vol+PLATFORM_FX_TRIM_DB
 if DisplayServer.get_name()!="headless":fx.play()

func board():
 if not near or mode!="run":return
 clear_station_speech()
 mode="boarding"
 age=0.
 goal.text=""
 status.text=""
 say("last","Проводник   /   Давай руку! Всё, закрываю!",2.3)

func _clue_key(action:StringName, default_label:String)->String:
 var configured:String=game.input_router.binding_label(action)
 if configured.is_empty():return default_label
 return "Пробел" if configured==OS.get_keycode_string(KEY_SPACE) else configured

func finish(outside,story=false):
 remove_postroll_bridge()
 leave_front()
 mode="end"
 stop_dialogue()
 game.voice.stream_paused=false
 silence()
 for prop in background_trees:prop.show()
 yard.show_yard(false)
 yard.home()
 game.intro=null
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if outside:game.toggle_yard()
 elif story:
  game.tea=true
  game.update_all()
  game.watch.start(game)
  game.watch.story.data.seen=witnessed
  game.watch.story.data.flags["rescued"]=true
  game.voice.say("tea")
  game.announce("Санька    /    Дим, ты как? Дыши. Чаю налить?    ["+_clue_key(&"seat","Пробел")+"]   сесть",8.)
 hide()
 layer.hide()
 queue_free()

func input_event(e):
 if mode=="news":
  if e is InputEventKey and e.pressed and not e.echo:
   if e.physical_keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:start()
   elif e.physical_keycode==KEY_ESCAPE:
    bulletin.stop()
    bulletin=null
    front()
   elif e.physical_keycode==KEY_V:
    game.switch_audio()
    game.amb.volume_db=-80
    bulletin.audio.volume_db=0 if game.vol>-50 else -80
    bulletin.set_film_muted(game.vol<-50)
  return
 if mode=="menu" and menu.browsing:
  menu.browse_input(e)
  return
 if mode=="menu" and e is InputEventMouse:
  menu.pointer(e)
  return
 if mode=="run" and not pause and e is InputEventMouseMotion and not auto:
  var look:Vector2=game.input_router.mouse_look(e)
  yaw-=look.x
  pitch=clampf(pitch-look.y,-1.34,1.34)
 var k:int=game.input_router.key(e) if mode=="run" and not pause else game.input_router.raw_key(e)
 if pause and e is InputEventJoypadButton:k=game.input_router.key(e)
 if k==KEY_NONE:return
 if k==KEY_V:
  game.vol=-80 if game.vol>-50 else -12
  game.voice.volume_db=-80 if game.vol<-50 else -2
  game.knock.volume_db=game.vol
  game.save_options()
  if mode in ["run","boarding","lost"]:
   bed.volume_db=-80. if game.vol<-50 else (-29. if mode=="lost" else PLATFORM_DUCK_DB if game.voice.left>.04 else PLATFORM_BED_DB)
  else:bed.volume_db=-80.
  fx.volume_db=game.vol+PLATFORM_FX_TRIM_DB
  steps.volume_db=game.vol+PLATFORM_STEPS_TRIM_DB
 if mode=="menu":
  if k==KEY_V:
   game.amb.volume_db=-80.
   sync_title_mix()
   menu.queue_redraw()
  if k==KEY_ESCAPE:menu.back()
  if k in [KEY_UP,KEY_W]:select(menu_order[wrapi(menu_order.find(choice)-1,0,menu_order.size())])
  if k in [KEY_DOWN,KEY_S]:select(menu_order[wrapi(menu_order.find(choice)+1,0,menu_order.size())])
  if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:choose(choice)
 elif mode=="visit":
  if k in [KEY_ESCAPE,KEY_ENTER]:front()
  elif k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_SPACE]:
   stop_index=wrapi(stop_index+(-1 if k in [KEY_LEFT,KEY_A] else 1),0,VIEWS.size())
   age=0.
 elif mode=="lost":
  if k==KEY_ESCAPE:front()
  elif k in [KEY_R,KEY_ENTER]:start()
 elif mode=="run":
  if k==KEY_ESCAPE:
   pause=not pause
   game.voice.stream_paused=pause
   bed.stream_paused=pause
   fx.stream_paused=pause
   station_voice.stream_paused=pause
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if pause else Input.MOUSE_MODE_CAPTURED
   if pause:
    status.text="ПАУЗА    /    ЧИТА II"
    goal.text="Esc   продолжить       M   главное меню"
  elif pause:
   if k==KEY_M:
    game.voice.stream_paused=false
    fx.stream_paused=false
    front()
  elif k in [KEY_ENTER,KEY_KP_ENTER]:finish(false,true)
  elif k==KEY_E:
   if near:board()
   else:hear_station_actor()

func clear_station_speech():
 station_target=-1
 station_speaker=-1
 station_seconds=0.
 station_voice.stop()
 station_voice.stream_paused=false
 station_voice.stream=null
 if station_hint!=null:station_hint.text=""
 if station_caption!=null:station_caption.text=""

func focused_station_actor() -> int:
 if mode!="run" or pause or near or danger>0. or auto:return -1
 var chosen=-1
 var best=.35
 var forward:Vector3=-eye.global_basis.z
 for i in mini(STATION_CAST.size(),crowd.size()):
  var actor=crowd[i]
  if not actor.visible:continue
  var focus:Vector3=actor.global_position+Vector3.UP*1.25
  var offset:Vector3=focus-eye.global_position
  var dist=offset.length()
  if dist>4.6 or dist<.1 or not eye.is_position_in_frustum(focus):continue
  var score=forward.dot(offset/dist)-dist*.062
  if score>best:
   chosen=i
   best=score
 return chosen

func hear_station_actor() -> bool:
 var i=focused_station_actor()
 if i<0 or station_seconds>0. or STATION_CAST[i][2]=="" or station_heard.has(i):return false
 var role=STATION_CAST[i]
 station_heard[i]=true
 station_speaker=i
 station_voice.stop()
 station_voice.global_position=crowd[i].global_position+Vector3.UP*1.3
 station_voice.stream=game.voice.clip(role[2])
 station_seconds=clampf(station_voice.stream.get_length()+.15 if station_voice.stream!=null else 3.2,1.7,8.)
 station_caption.text="%s  /  %s"%[role[0],role[3]]
 # Independent local emitter: never interrupts the station alert, Sonya,
 # conductor, or boarding cue in the main dialogue player.
 if station_voice.stream!=null and DisplayServer.get_name()!="headless":station_voice.play()
 return true

func update_station_actor(dt):
 station_seconds=maxf(0.,station_seconds-dt)
 if station_speaker>=0:
  var actor=crowd[station_speaker]
  if station_seconds<=0. or not actor.visible:
   station_voice.stop()
   station_voice.stream=null
   station_speaker=-1
   station_seconds=0.
   station_caption.text=""
  else:
   station_voice.global_position=actor.global_position+Vector3.UP*1.3
   var main_busy=game.voice.speaking() if game.voice.has_method("speaking") else game.voice.playing
   station_voice.volume_db=-80. if game.vol< -50. else -14. if main_busy else -3.
 station_target=focused_station_actor()
 if station_target<0:
  station_hint.text=""
  return
 var role=STATION_CAST[station_target]
 var hint="    •    "+_clue_key(&"interact","E")+"  услышать" if role[2]!="" and not station_heard.has(station_target) and station_seconds<=0. else ""
 station_hint.text="%s    ·    %s%s"%[role[0],role[1],hint]

func update_story_gesture(i:int,actor:Node3D,dt:float)->void:
 if i>=STATION_CAST.size():return
 var live_local:bool=station_speaker==i and station_seconds>0.
 # Only exact point-source platform cues; PA/boarding and out-of-frame Sanka have no mouth on these actors.
 var cue:=str(game.voice.cue)
 var live_script:bool=game.voice.left>0. and game.voice.stream!=null and not game.voice.stream_paused and ((i==6 and cue=="S01_02") or (i==7 and cue in ["S01_03","S01_05"]))
 var weight:=float(station_gesture_mix.get(i,0.0))
 if not live_local and not live_script and weight<=.0001:return
 var voice_move:=0.
 if live_local:
  voice_move=STORY_GESTURES.local_voice_movement(station_voice)
 elif live_script:
  voice_move=float(game.voice.mouth())
 if live_local or live_script:station_gesture_target[i]=eye.global_position
 weight=lerpf(weight,1.0 if live_local or live_script else 0.,1.-exp(-dt*(6.2 if live_local or live_script else 4.5)))
 station_gesture_mix[i]=weight
 var phoneme:=lerpf(float(station_gesture_mouth.get(i,0.)),voice_move,1.-exp(-dt*12.))
 station_gesture_mouth[i]=phoneme
 var focus:Vector3=station_gesture_target.get(i,eye.global_position)
 STORY_GESTURES.station_listener(actor,focus,weight,phoneme,sin(float(actor.clock)*1.76+float(i)*.97))

func walkers(dt):
 for i in crowd.size():
  var actor=crowd[i]
  var z=18.7-(i%4)*2.11-4.1*floori(i/4.)
  var x=3.47+fmod(i*2.137,5.32)
  var dir=Vector3.FORWARD
  if i<8:
   # Straight approach, quarter circle, then one step up at the threshold.
   var radius=x-2.09
   var straight=z-EXIT.z-radius
   var total=straight+radius*PI*.5
   var slot=[6,5,4,2,7,3,1,0][i]
   var travelled=age*total/(6.67+slot*.51)
   if travelled<straight:z-=travelled
   else:
    var angle=minf(PI*.5,(travelled-straight)/radius)
    x=2.09+radius*cos(angle)
    z=EXIT.z+radius*(1.-sin(angle))
   actor.visible=travelled<total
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
  if i in [6,7]:
   var pull=smoothstep(9.4,11.8,age)
   var run_to=smoothstep(0.,7.6,age)
   x=lerpf(4.3 if i==6 else 3.55,2.1,pull)
   z=lerpf(16.2 if i==6 else 14.8,EXIT.z+(1.45 if i==6 else .85),run_to)
   actor.visible=age<11.8
   dir=Vector3(-1,0,-1) if i==6 else Vector3(1,0,1)
  if not actor.visible:continue
  var reach:=0.0
  if i in [6,7] and age>=7.6:
   reach=smoothstep(7.6,8.4,age)*(1.-smoothstep(9.8,11.1,age))
  actor.move_runner(dt,Vector3(x,0,z),dir,pos,true,reach*(.52 if i==6 else .18))
  if i in [6,7] and age>=7.6:
   STORY_GESTURES.station_reach(actor,reach,i==6)
   if i==6 and age<11.1:
    var focus=actor.global_position+Vector3.UP
    if eye.is_position_in_frustum(focus) and eye.global_position.distance_to(focus)<8.:
     watched+=dt
     witnessed=watched>=.42
  update_story_gesture(i,actor,dt)

func lose(reason):
 mode="lost"
 stop_dialogue()
 status.text=reason
 goal.text="R   повторить посадку       Esc   главное меню"
 subtitle.text=""
 bed.volume_db=-29 if game.vol>-50 else -80
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func update_platform_mix(dt):
 # PA first; after dialogue, fade ambience back without changing title or Master.
 if game.vol<-50:
  bed.volume_db=-80.
  return
 var duck=game.voice.left>.04 and not game.voice.stream_paused
 var target=PLATFORM_DUCK_DB if duck else PLATFORM_BED_DB
 bed.volume_db=lerpf(bed.volume_db,target,1.-exp(-dt*(15. if duck else 2.8)))

func run(dt):
 update_platform_mix(dt)
 var previous=age-dt
 if previous<4.6 and age>=4.6:say("S01_08","Санька   /   Димка! Жёлтая дверь! Да справа от тебя!",3.)
 if previous<7.8 and age>=7.8:say("S01_02","Соня   /   Нога… У меня ботинок застрял!",2.36)
 if previous<10.25 and age>=10.25:say("S01_03","Проводник   /   Оставь ботинок. Руку давай. Вот так!",3.68)
 if previous<14.1 and age>=14.1 and witnessed:say("S01_04","Дима   /   Держу её. Сами-то как?",2.4)
 if previous<16.75 and age>=16.75 and witnessed:say("S01_05","Проводник   /   Потом посмотрю. Пошёл!",2.)
 if previous<5.4 and age>=5.4:sound("growl")
 if not auto:
  var look:Vector2=game.input_router.stick_look(dt)
  yaw-=look.x
  pitch=clampf(pitch-look.y,-1.34,1.34)
 var v:Vector3=game.input_router.movement().rotated(Vector3.UP,yaw)
 var speed=5.35 if game.input_router.held(&"sprint") else 3.25
 if auto:
  v=(EXIT-pos).normalized() if age>1.3 else Vector3.ZERO
  yaw=lerp_angle(yaw,atan2(pos.x-EXIT.x,pos.z-EXIT.z),dt*4.)
 var old=pos
 pos+=v*dt*speed
 # A 29 cm body radius leaves the posts, luggage and benches outside the lane.
 pos.x=clampf(pos.x,2.52,8.74)
 pos.z=clampf(pos.z,-19.9,20.)
 # Climb the two boarding steps instead of walking through their faces.
 var step_z=1.-smoothstep(.66,.93,absf(pos.z-EXIT.z))
 pos.y=.95+step_z*(.173*(1.-smoothstep(2.94,3.31,pos.x))+.117*(1.-smoothstep(2.48,2.74,pos.x)))
 var moved=pos.distance_to(old)
 distance+=moved
 foot-=moved
 if foot<0.:
  foot=.87 if speed>4 else .73
  steps.pitch_scale=rng.randf_range(.91,1.09)
  steps.volume_db=game.vol+PLATFORM_STEPS_TRIM_DB
  if DisplayServer.get_name()!="headless":steps.play()
 eye.position=pos+Vector3(0,1.61+(sin(distance*4.1)*minf(.042,moved*1.2) if game.ride.enabled else 0.),0)
 eye.rotation=Vector3(pitch,yaw,0)
 var d=pos.distance_to(EXIT)
 near=d<2.32
 remaining=26.-age
 status.text=("ТАЛОН НА ДВОИХ     /     ЧИТА    •    " if age<6. else "")+"До отправления    00:%02d     •     Enter   пропустить посадку"%maxi(0,ceili(remaining))
 goal.text=_clue_key(&"interact","E")+"    Сесть в вагон №30" if near else "К жёлтой двери    ·    %d м"%ceili(d) if age<5. or d<9. or Input.is_key_pressed(KEY_ALT) else ""
 var gap=100.
 for i in [8,9,10]:
  var p=crowd[i].position
  gap=minf(gap,Vector2(p.x-pos.x,p.z-pos.z).length())
 if gap<2.1 and not near:
  goal.text="Заражённый рядом!     "+_clue_key(&"sprint","Shift")+"   бежать вдоль поезда"
 if gap<.97:
  if danger==0.:sound("growl")
  danger+=dt
 else:danger=maxf(0.,danger-dt*3.)
 update_station_actor(dt)
 if near and auto:board()
 elif remaining<=0.:lose("ЧИТА II    /    ПОЕЗД УШЁЛ")
 elif danger>.48:lose("ЧИТА II    /    ЗАРАЖЁННЫЙ ДОГНАЛ ДИМУ")

func advance(dt):
 if pause or mode=="end":return
 time+=dt
 age+=dt
 caption_time-=dt
 if caption_time<=0.:subtitle.text=""
 if game.watch.wave.low_flash:
  # Keep the location and diffuse light, but remove fast high-amplitude pulses.
  for fire in fires:fire.light_energy=STATION_FIRE_STEADY_ENERGY
 else:
  for j in fires.size():fires[j].light_energy=2.4+.84*sin(time*13.+j)+.66*cos(time*26.)
 if mode=="news":
  bulletin.advance(dt)
  return
 if mode=="menu":
  menu.reel.animate(dt,menu.cursor)
  fade.color.a=1.-smoothstep(0.,.65,age)
  if auto and age>2.5:start()
 elif mode=="visit":
  var view=VIEWS[stop_index]
  eye.position=view[0]+Vector3(0,.12*sin(age*.41),.61*sin(age*.28))
  eye.look_at(to_global(view[1]),Vector3.UP)
  fade.color.a=1.-smoothstep(0.,.29,age)
  status.text="ЧИТА II    /    "+view[2]
  goal.text="←  →   сменить вид      Esc   меню"
 elif mode=="run":
  if postroll_bridge!=null:
   postroll_bridge.modulate.a=1.-smoothstep(0.,.24,age)
   if age>=.24:remove_postroll_bridge()
  else:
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
   say("outro","Орлов   /   Михалыч, все внутри. Отправляйся!",3.)
  if age>5.6:
   finish(false,true)
   return
 yard.flakes.position=yard.to_local(eye.global_position)+Vector3.UP*3.

func resume_station_checkpoint(data)->bool:
 var checkpoint=preload("res://ChitaCheckpoint.gd")
 if mode!="menu" or auto or game.intro!=self or game.watch.active or not checkpoint.compatible(self,data):return false
 # Restore a quiet moment without calling start(): it would replay the PA,
 # reset the deadline and escort, and emit the opening video/dialogue triggers.
 remove_postroll_bridge()
 leave_front()
 stop_dialogue()
 game.voice.stream_paused=false
 mode="run"
 age=data.age
 time=data.time
 pos=data.pos
 yaw=data.yaw
 pitch=data.pitch
 eye.transform=data.eye
 distance=data.distance
 foot=data.foot
 remaining=26.-age
 near=pos.distance_to(EXIT)<2.32
 danger=0.
 pause=false
 last_call=false
 bed.stream_paused=false
 steps.stop()
 steps.stream_paused=false
 fx.stop()
 fx.stream_paused=false
 watched=data.watched
 witnessed=data.witnessed
 station_heard.clear()
 for id in data.heard:station_heard[id]=true
 station_gesture_mix=data.gesture_mix.duplicate()
 station_gesture_mouth=data.gesture_mouth.duplicate()
 station_gesture_target=data.gesture_target.duplicate()
 rng.state=data.rng
 checkpoint.restore_crowd(self,data)
 status.text=data.status
 goal.text=data.goal
 subtitle.text=""
 caption_time=0.
 fade.color.a=0.
 if game.watch.wave.low_flash:
  for fire in fires:fire.light_energy=STATION_FIRE_STEADY_ENERGY
 else:
  for j in fires.size():fires[j].light_energy=2.4+.84*sin(time*13.+j)+.66*cos(time*26.)
 yard.flakes.position=yard.to_local(eye.global_position)+Vector3.UP*3.
 update_station_actor(0.)
 if bed.stream!=null and bed.stream.get_length()>0.:
  bed.volume_db=-80. if game.vol<-50. else (data.bed_db if data.bed_db>-79. else PLATFORM_BED_DB)
  if DisplayServer.get_name()!="headless":
   bed.play(fposmod(data.bed_time,bed.stream.get_length()))
 game.input_router.neutral_before_move=true
 game.input_router.guard_next_mouse=true
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 get_tree().set_meta("bulletin_seen",true)
 return true
