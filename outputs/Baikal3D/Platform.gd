extends "res://Counter.gd"
# Local floor coordinates. +X follows the train towards the engine, +Z faces the tracks.
const ENTRY=Vector3(-3.24,0.,15.08)
var story
var yard
var walker=CharacterBody3D.new()
var ray=RayCast3D.new()
var torch=SpotLight3D.new()
var wind=AudioStreamPlayer.new()
var foot=AudioStreamPlayer.new()
var device=AudioStreamPlayer.new()
var building
var lights=[]
var guests=[]
var saved_sun
var saved_energy
var saved_rotation
var saved_props=[]
var inside=false
var lit=true
var paused=false
var step_distance=0.
var age=0.
var bob=0.
var flash
var slip
var fade
var arrival=0.
var noise=RandomNumberGenerator.new()
var weather
var spindrift
var hazard
var hazard_lamp

var rescue=false

func open(chapter,evac=false):
 rescue=evac
 story=chapter
 game=story.g
 yard=game.yard
 car=self
 name="KarymskayaPlatform"
 position=Vector3(18.31 if rescue else 17.,.95,-538.)
 rotation.y=-PI*.5
 noise.seed=2107
 for obj in yard.platform_obstacles:
  if obj.visible:
   obj.hide()
   saved_props.append(obj)
 saved_sun=yard.sun.light_color
 saved_energy=yard.sun.light_energy
 saved_rotation=yard.sun.rotation
 yard.sun.light_color=Color("acc6f0")
 yard.sun.light_energy=.45
 yard.sun.rotation_degrees=Vector3(-37,137,0)
 yard.flakes.emitting=false
 for s in [wind,foot,device]:add_child(s)
 wind.stream=game.voice.clip("stop_wind")
 wind.stream.loop=true
 wind.volume_db=game.vol-2.
 foot.stream=game.voice.clip("step")
 if DisplayServer.get_name()!="headless":wind.play()
 build_camera()
 building=preload("res://Terminal.gd").new()
 building.build(self)
 var gate=preload("res://Karymskaya.gd").new()
 add_child(gate)
 gate.position=Vector3(-20.,-1.89,17.)
 gate.rotation.y=PI*.5
 gate.build_backdrop(game)
 if not rescue:people()
 snowfall()
 flash=CanvasLayer.new()
 flash.layer=9
 add_child(flash)
 fade=ColorRect.new()
 flash.add_child(fade)
 slip=preload("res://Receipt.gd").new()
 flash.add_child(slip)
 slip.hide()
 fade.color=Color("0a1016")
 fade.size=Vector2(1440,810)
 fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if rescue:
  fade.hide()
  walker.position.z=14.32
  for bulb in lights:bulb.hide()
  return
 arrival=.38
 game.announce("Путь 1    •    Впереди зал ожидания. К посадке вернись к жёлтой двери №30.",5.)
 game.effect(.72)
 refresh()

func build_camera():
 add_child(walker)
 walker.name="Walker"
 walker.position=Vector3(-3.24,.04,13.05)
 walker.floor_snap_length=.2
 var collider=CollisionShape3D.new()
 collider.shape=CapsuleShape3D.new()
 collider.shape.radius=.29
 collider.shape.height=1.77
 collider.position.y=.89
 walker.add_child(collider)
 walker.rotation.y=-.224
 camera=Camera3D.new()
 walker.add_child(camera)
 camera.position.y=1.635
 camera.rotation.x=.187
 camera.fov=66.
 camera.near=.038
 camera.far=245.
 var env=yard.view.environment.duplicate()
 env.background_mode=Environment.BG_SKY
 env.background_color=Color("28374b")
 env.ambient_light_color=Color("afc4db")
 env.ambient_light_energy=.39
 env.fog_density=.011
 env.fog_light_color=Color("354760")
 env.fog_light_energy=.64
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 camera.environment=env
 camera.make_current()
 camera.add_child(ray)
 ray.target_position=Vector3.FORWARD*2.83
 ray.add_exception(walker)
 camera.add_child(torch)
 torch.position=Vector3(.16,-.132,0)
 torch.light_color=Color("ffe5bf")
 torch.light_energy=3.22
 torch.spot_range=15.
 torch.spot_angle=25.
 torch.visible=story.saved_torch

func snowfall():
 weather=CPUParticles3D.new()
 add_child(weather)
 weather.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 weather.emission_box_extents=Vector3(35.,6.5,12.)
 weather.position=Vector3(4.,6.,13.97)
 weather.amount=5400
 weather.lifetime=5.
 weather.preprocess=4.
 weather.direction=Vector3(.62,-1.,0.)
 weather.spread=10.
 weather.gravity=Vector3(.02,-.48,0.)
 weather.initial_velocity_min=.68
 weather.initial_velocity_max=1.62
 weather.scale_amount_min=.5
 weather.scale_amount_max=1.48
 weather.mesh=BoxMesh.new()
 weather.mesh.size=Vector3(.019,.024,.016)
 weather.material_override=yard.glow("d4e5f7",.57)
 weather.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

 spindrift=CPUParticles3D.new()
 add_child(spindrift)
 spindrift.amount=1500
 spindrift.position=Vector3(-7.,.84,8.)
 spindrift.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 spindrift.emission_box_extents=Vector3(32.,.8,6.45)
 spindrift.direction=Vector3.RIGHT
 spindrift.gravity=Vector3(1.,-.24,0.)
 spindrift.spread=3.5
 spindrift.lifetime=2.2
 spindrift.initial_velocity_min=4.5
 spindrift.initial_velocity_max=9.
 spindrift.mesh=BoxMesh.new()
 spindrift.mesh.size=Vector3(.115,.009,.009)
 spindrift.material_override=yard.glow("aec3db",.42)
 spindrift.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func people():
 for i in range(story.verdicts.size(),3):
  var id=story.order[i]
  var a=preload("res://Arrival.gd").new()
  a.arrive(self,id)
  a.waiting=true
  a.position=Vector3(-7.51+1.24*i,.0,-3.39)
  a.rotation.y=.192-.152*i
  a.react(0.,0.,false,false)
  guests.append(a)
  game.solid(a.position+Y*1.17,Vector3(.62,.95,.62),"ask"+str(id),self)

func prompt(id):
 if id.begins_with("ask"):return story.NAMES[int(id.right(1))]+"    •    спросить про сахар"
 match id:
  "board":return "Войти в вагон №30"
  "ticket":return "Осмотреть квитанцию" if not story.receipt else "Перечитать квитанцию"
  "tea":return "Согреть руки у самовара"
  "station_radio":return "Послушать запись Кристины"
  "breaker":return "Выключить люстры" if lit else "Включить люстры"
  "times":return "Посмотреть расписание"
  "cases":return "Прочесть бирку"
  "phone":return "Снять трубку"
  "notice":return "Прочитать объявление"
  "barrier":return "Осмотреть заграждение"
 return ""

func nearby():
 var p=walker.position
 if p.distance_to(ENTRY)<1.88 and absf(p.x-ENTRY.x)<1.33:return "board"
 if ray.is_colliding():return ray.get_collider().get_meta("act","")
 return ""

func interact():
 var id=nearby()
 if id=="board":
  story.board_train()
  return
 if id.begins_with("ask"):
  var person=int(id.right(1))
  story.asked_outside|=1<<person
  if story.order[story.verdicts.size()]==person:story.questioned=true
  story.save()
  game.voice.say(id)
  game.announce(story.NAMES[person]+"    /    "+story.ANSWERS[person],7.)
  return
 match id:
  "ticket":
   story.receipt=true
   story.save()
   game.voice.say("receipt21")
   slip.show()
   game.timer=0.
   game.hud.hide()
  "tea":
   game.voice.say("kettle21")
   game.announce("Дима    /    Наконец-то пальцы отогрелись. И сахар есть. Как раз два кусочка.",5.)
   story.start_sound(device,"teapot")
  "station_radio":
   game.voice.say("air1")
   game.announce("Кристина    /    Передала конверт в Карымской. Спроси, сколько ложек сахара.",8.)
  "breaker":
   lit=not lit
   for bulb in lights:bulb.visible=lit
   story.start_sound(device,"relay")
   game.announce("В зале горят люстры." if lit else "Осталось только дежурное освещение.",2.)
  "times":game.announce("Дежурный изменил расписание. С первого пути уходит только АС-001. Отправление после досмотра.",6.)
  "cases":game.announce("На бирке ручкой написано «Если найдёте, передайте Марку». Угол чемодана вмерз в снег.",5.)
  "phone":
   story.start_sound(device,"phone_line")
   game.announce("В трубке короткие гудки. Связи с городом нет.",4.)
  "notice":game.announce("Объявление    /    Обогрев в зале ожидания. Посадка через хвостовой вагон. Не выходить на пути.",6.)
  "barrier":game.announce("За оградой скребут по металлу. Лучше держаться ближе к составу.",4.)

func command(e):
 if not game.running and not paused:return
 if slip.visible:
  if e is InputEventKey and e.pressed and not e.echo or e is InputEventMouseButton and e.pressed:
   slip.hide()
   game.hud.visible=game.ui_on
   if e is InputEventKey and e.physical_keycode==KEY_TAB:game.main_menu()
  return
 if e is InputEventKey and e.pressed and not e.echo:
  var k=e.physical_keycode
  if k==KEY_TAB:
   game.main_menu()
   return
  if k==KEY_ESCAPE or k==KEY_J:
   paused=not paused
   if paused:
    game.pause_page("КАРЫМСКАЯ     /     ПУТЬ 1\n\nWASD    идти      Shift    бег      ПКМ    присмотреться\nE   действие      F   фонарь      H   интерфейс      V   звук\n\nВокзал открыт. Кассы и обогрев в зале ожидания.\n"+("Квитанция из кассы №2 с рисунком маяка. Кристина была здесь." if story.receipt else "Проверить, остались ли у кассы следы Кристины.")+"\n\nДля посадки подойди к жёлтой двери вагона №30.\n\nEsc    продолжить      Tab    меню      Q    выход")
   else:game.resume_play()
   for sound in [wind,foot,device]:sound.stream_paused=paused
   return
  if paused:
   if k==KEY_Q:game.shutdown()
   return
  match k:
   KEY_E:interact()
   KEY_F:torch.visible=not torch.visible
   KEY_H:
    game.ui_on=not game.ui_on
    game.hud.visible=game.ui_on
   KEY_V:
    game.switch_audio()
    device.volume_db=game.vol+3.
    foot.volume_db=game.vol
   KEY_B:game.announce("К жёлтой двери №30 на первом пути. Нажми E у ступеней.",3.)
 if paused:return
 if e is InputEventMouseMotion:
  walker.rotation.y-=e.relative.x*.0022
  camera.rotation.x=clampf(camera.rotation.x-e.relative.y*.0022,-1.47,1.47)
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_RIGHT:camera.fov=41. if e.pressed else 66.
  elif e.button_index==MOUSE_BUTTON_LEFT and e.pressed:interact()

func walk(dt):
 if paused or slip.visible or not game.running:return
 var v=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0.,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
 move(dt,v,Input.is_physical_key_pressed(KEY_SHIFT))

func move(dt,v,sprint):
 var speed=5.1 if sprint else 2.96
 var start=walker.position
 walker.velocity=walker.global_basis*v*speed-Y*1.8
 walker.move_and_slide()
 var p=walker.position
 if p.y< -1.5:
  walker.position=Vector3(0,.06,4.)
  return
 var stride=Vector2(p.x-start.x,p.z-start.z).length()
 bob+=stride*3.48
 step_distance+=stride
 inside=p.z<.22
 camera.position.y=1.635+(.027*sin(bob*2.)*v.length() if game.ride.enabled else 0.)
 if step_distance>.783:
  step_distance=0.
  foot.volume_db=game.vol-2.
  foot.pitch_scale=noise.randf_range(1.11,1.27) if inside else noise.randf_range(.8,.96)
  if DisplayServer.get_name()!="headless":foot.play()

func refresh(dt=0.):
 var along=ENTRY-walker.position
 var dist=roundi(along.length())
 var aim=walker.basis.inverse()*along
 var direction="прямо" if -aim.z>absf(aim.x) else "позади" if aim.z>absf(aim.x) else "справа" if aim.x>0 else "слева"
 var zone="ЗАЛ ОЖИДАНИЯ" if inside else "ВОСТОЧНЫЕ ВОРОТА" if walker.position.x< -16 else "ПУТЬ 1"
 game.top.text="КАРЫМСКАЯ     /     "+zone+"       •       "+("Выход к поезду у часов" if inside else "Вагон №30    "+direction+"     "+str(dist)+" м" if dist>2 else "Посадка в №30")
 var action=prompt(nearby())
 game.guidance(dt,"Карымская    /    "+zone.capitalize(),"К поезду — через выход у часов" if inside else "Посадка в №30")
 game.tip.text="" if action=="" else "[E]    "+action

func advance(dt):
 if paused or not game.running:return
 age+=dt
 for hand in building.hands:hand[0].rotation.z=-TAU*game.weather.hour*hand[1]
 arrival=maxf(0.,arrival-dt)
 fade.visible=arrival>0.
 fade.color.a=arrival/.38
 refresh(dt)
 game.timer=maxf(0.,game.timer-dt)
 if game.timer==0.:game.info.text=""
 camera.environment.ambient_light_color=camera.environment.ambient_light_color.lerp(Color("ecceb3") if inside else game.weather.tint,1.-exp(-dt*5.))
 camera.environment.ambient_light_energy=lerpf(camera.environment.ambient_light_energy,(.72 if lit else .26) if inside else .32+.39*game.weather.light,1.-exp(-dt*3.))
 var target=-80. if game.vol< -50 else game.vol-19. if inside else game.vol-9.+game.weather.wind*10.
 wind.volume_db=lerpf(wind.volume_db,target,1.-exp(-dt*5.))
 game.top.text+="      •      "+game.weather.label()
 hazard_lamp.light_energy=.23+1.85*pow(maxf(0.,cos(age*3.6)),4.)
 hazard.visible=cos(age*3.6)>.3
 for actor in guests:
  var d=actor.to_local(camera.global_position)
  actor.attention=lerpf(actor.attention,clampf(atan2(d.x,maxf(.19,d.z)),-.62,.62) if d.z>.09 and d.length()<3.68 else 0.,1.-exp(-3.74*dt))
  actor.react(dt,0.,false,game.voice.cue=="ask"+str(actor.identity))

func silence():
 for sound in [wind,foot,device]:
  sound.stop()
  sound.stream=null

func close():
 silence()
 game.voice.stop()
 game.ui_on=yard.saved_ui
 yard.sun.light_energy=saved_energy
 yard.sun.light_color=saved_sun
 yard.sun.rotation=saved_rotation
 for obj in saved_props:obj.show()
