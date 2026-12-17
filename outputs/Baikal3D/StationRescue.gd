extends Control

const LIMIT=300.
const GATE=Vector3(-3.25,0,14.25)
const TRAIN_THRESHOLD=15.08
const TRAIN_DOOR_HALF_WIDTH=.54
const NAMES=["Вера","Пётр","Лена","Вадим","Тимур","Дарья"]
const CAP=10
var w
var g
var p
var saved_torch=true
var nav=preload("res://RescuePaths.gd").new()
var phase=""
var speed=1.
var layout=[]
var people=[]
var enemies=[]
var rescued={}
var left=LIMIT
var prior_player=Vector3.ZERO
var result_saved=false
var age=0.
var paused=false
var found=0
var boarded=0
var lag=[]
var target=-1
var next_hint=3.
var since=0.
var next_wave=18.
var spawned=0
var pending=0
var finale=false
var hurt=0.
var bank
var streams={}
var queue=[]
var spoken=""
var caption=""
var voice_left=0.
var speaker=-1
var stage=0
var doors=[]
var train={}
var wheels=[]
var guest
var cup
var boarder=-1
var danger=0.
var objective=""
var last_known=""
var lag_time=0.
var cold=0.
var idle=0.
var hand
var mist

func setup(owner_watch):
 w=owner_watch
 g=w.game
 size=Vector2(1440,810)
 mouse_filter=MOUSE_FILTER_IGNORE
 bank=JSON.parse_string(FileAccess.get_file_as_string("res://station.json"))
 bank.merge(w.story.bank)
 hide()

func music(id,loop=true):
 var a=AudioStreamPlayer.new()
 add_child(a)
 streams[id]=a
 a.stream=g.voice.clip(id).duplicate()
 a.stream.loop=loop
 a.volume_db=-80.
 if DisplayServer.get_name()!="headless":a.play()
 return a

func speak(id,slot=-1):
 if id==spoken or queue.has([id,slot]):return
 queue.append([id,slot])

func dialogue(dt):
 voice_left-=dt
 if voice_left>0. or g.voice.speaking():return
 spoken=""
 caption=""
 speaker=-1
 while queue.size():
  var row=queue.pop_front()
  var id=row[0]
  if row[1]>=0 and people[row[1]].state!="hidden":continue
  if id=="Lag":
   if lag.is_empty():continue
   var lagger=NAMES.find(lag[0])
   if lagger<0 or people[lagger].state not in ["follow","cover"]:continue
   row=["RescueLag%d"%lagger,lagger]
   id=row[0]
  if id=="Board" and boarded>=6:continue
  spoken=id
  speaker=row[1]
  var line=bank[id]
  caption=line.who+"    /    "+line.text
  voice_left=line.duration+.11
  if speaker>=0:
   var a=people[speaker]
   g.voice.say_at(id,p.to_global(a.pos+Vector3.UP*1.52))
   caption=direction(a.pos)+"   •   "+line.text
  elif id in ["SOS1","SOS2","SOS3","SOS5","SOS6","SOS8","LastIn"]:g.voice.say_channel(id,"radio")
  else:g.voice.say(id)
  break

func arrive():
 if phase!="":return
 var seed_value=randi()
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--seed="):seed_value=int(arg.get_slice("=",1))
 layout=nav.layout(seed_value)
 phase="arrival"
 w.requests.pin.hide()
 w.story.hide()
 w.story.interrupt()
 w.hint.hide()
 w.status.hide()
 w.voices.stop()
 w.alarm.stop()
 g.voice.stop_voice()
 if g.cup:g.put_back()
 if g.seated:g.seat()
 show()
 for id in ["SOS1","SOS2","SOS3","SOS4"]:speak(id)
 g.voice.play_effect("radio_squelch")

func stop_train():
 g.chapter.stopped=true
 g.amb.volume_db=-80
 speed=0.

func restore(plan):
 layout=plan.duplicate()
 phase="ready"
 stop_train()
 w.requests.pin.hide()
 w.story.hide()
 w.hint.hide()
 w.status.hide()
 show()

func near_exit():
 return g.car==30 and absf(g.player.position.z-w.center(30)-7.53*w.RATIO)<1.9

func prepare(dt):
 if phase=="arrival":
  g.info.text=""
  if spoken=="SOS2" and not streams.has("braking"):
   music("braking",false).volume_db=g.vol+1.
   g.voice.play_effect("radio_squelch")
  if streams.has("braking"):
   speed=move_toward(speed,0.,dt/8.5)
   g.amb.volume_db=g.vol-50.*(1.-speed)
   if speed==0.:stop_train()
  if spoken=="" and queue.is_empty():
   stop_train()
   phase="ready"
   w.checkpoint()
 var title="КАРЫМСКАЯ    /    "+("Экстренная остановка" if phase=="arrival" else "Эвакуация   •   6 человек")
 w.requests.title=title
 w.requests.prompt_line="Вагон №%02d    →    №30    /    к жёлтой двери со стороны №29"%g.car
 if near_exit():w.requests.prompt_line="Дождись приказа" if phase=="arrival" else g.input_router.binding_label(&"interact")+"    Выйти     •     05:00 с выхода, в зале тоже холодно"
 g.top.text=title
 g.heading.text=title
 g.objective_line.text=w.requests.prompt_line
 w.status.visible=g.ui_on
 w.status.text="Здоровье  %d     •     %s  %d\n%s"%[w.health,w.ARMS[w.weapon],w.stock[w.weapon],g.input_router.binding_label(&"item_return")+"    взять резерв у двери" if near_exit() and phase=="ready" else "Тайники у ящиков    •    "+g.input_router.binding_label(&"item_return")]
 w.delay=maxf(0.,w.delay-dt)
 w.switch_age=maxf(0.,w.switch_age-dt)
 w.pose()

func embark():
 if phase!="ready" or not near_exit():return
 if not g.yard:g.toggle_yard()
 w.checkpoint()
 phase="opening"
 age=0.
 g.yard.show_yard(true)
 g.timer=0.
 g.info.text=""
 g.amb.volume_db=-80
 g.hud.hide()
 w.status.hide()
 w.hint.hide()
 p=preload("res://Platform.gd").new()
 g.yard.add_child(p)
 p.open(self,true)
 nav.build(p.building.obstacles)
 p.camera.environment.ambient_light_energy=.41
 p.camera.environment.fog_density=.018
 p.camera.environment.fog_light_color=Color("51647a")
 p.camera.rotation.x=.21
 p.hazard_lamp.light_energy=.77
 objective="Найди шестерых в зале под часами"
 w.mood.flash.reparent(p.camera,false)
 w.viewmodel.reparent(p.camera,false)
 w.viewmodel.hide()
 w.mood.bed.stop()
 hand=g.hands.left.duplicate()
 p.camera.add_child(hand)
 hand.hide()
 mist=CPUParticles3D.new()
 p.camera.add_child(mist)
 mist.position=Vector3(0,-.116,-.18)
 mist.direction=Vector3(0,.24,-1)
 mist.spread=14.
 mist.initial_velocity_min=.48
 mist.initial_velocity_max=.83
 mist.lifetime=.65
 mist.amount=19
 mist.gravity=Vector3(.41,.36,0)
 mist.mesh=SphereMesh.new()
 mist.mesh.radius=.048
 mist.mesh.height=.086
 mist.mesh.radial_segments=7
 mist.mesh.rings=4
 var vapour=StandardMaterial3D.new()
 vapour.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 vapour.albedo_color=Color(.7,.82,.92,.026)
 mist.material_override=vapour
 mist.emitting=false
 for id in ["platform_hush","platform_pulse","platform_breath"]:music(id)
 for i in 3:
  var slot=layout[i]
  for j in i+1:
   var a=unit(nav.seat(slot,j),people.size(),false)
   a.slot=slot
   a.state="hidden"
   people.append(a)
  for j in 7:
   var pt=nav.SPOTS[slot].lerp(Vector3(0,0,-3),j*.096)
   p.building.b(pt.x+.1*(j%2),.023,pt.z,.106,.01,.235,"403935",0,Vector3.UP*1.24)
 p.building.bake()
 pending=3
 spawn()
 g.voice.bind_listener(p.walker)
 g.voice.near.unit_size=5.

func unit(pos,id,enemy):
 var actor=w.person(p,id+32 if not enemy else id+120,enemy)
 actor.move_runner(0.,pos,Vector3.BACK,p.walker.position,false)
 return {"pos":pos,"actor":actor,"id":id,"route":[],"route_cursor":0,"plan":0.,"hp":92,"stun":0.,"bite":.6}

func direction(pos):
 var to=p.walker.basis.inverse()*(pos-p.walker.position)
 var side="справа" if to.x>0 else "слева"
 if absf(to.z)>absf(to.x)*1.6:side="сзади" if to.z>0 else "впереди"
 return ("Голос "+side if p.inside else "Голос за стеной, "+side)

func clear_line(a,b,h=1.28):
 var up=Vector3.UP*h
 var ray=PhysicsRayQueryParameters3D.create(p.to_global(a+up),p.to_global(b+up),1,[p.walker.get_rid()])
 return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func scan(dt):
 target=-1
 var best=INF
 var closest=-1
 var here=p.walker.position
 since+=dt
 next_hint-=dt
 for a in people:
  if a.state!="hidden":continue
  var d=here.distance_to(a.pos)
  if d<best:
   best=d
   closest=a.id
  if d<2.23 and (target<0 or d<here.distance_to(people[target].pos)) and clear_line(here,a.pos):target=a.id
 if closest>=0 and next_hint<=0. and best<19. and spoken=="":
  next_hint=8.5
  var a=people[closest]
  speak("RescueHint%d"%a.id,a.id)
  w.mood.nearby("step",p.to_global(a.pos),3.,.69)
 if since>24. and closest>=0:last_known="Голос   /   "+nav.SECTORS[people[closest].slot]

func interact():
 scan(0.)
 if target>=0:
  var slot=people[target].slot
  speak("Call%d"%layout.find(slot))
  for a in people:
   if a.slot==slot and a.state=="hidden":
    a.state="found"
    a.wait=.25+.12*a.id
    found+=1
  pending+=3
  since=0.
  last_known=""
  next_hint=4.
  target=-1
 elif p.walker.position.distance_to(GATE)<1.62:
  if boarded==6:objective="Пройди через жёлтую дверь"
  else:objective="Ждём у двери   •   ещё %d"%(6-boarded)

func command(e,k):
 if phase in ["arrival","ready"]:
  if not g.running:return false
  if k==KEY_M:return false
  if k==KEY_TAB:
   g.main_menu()
   return true
  if k==KEY_R and phase=="ready" and near_exit():
   for i in 3:w.stock[i]=maxi(w.stock[i],[24,40,9][i])
   w.hits=0
   w.sound("relay")
   w.checkpoint()
   return true
  if k==KEY_E and near_exit():
   embark()
   return true
  if k==KEY_E and g.selected!="door":return true
  return k in [KEY_B,KEY_F2,KEY_J,KEY_Q,KEY_C,KEY_I,KEY_SPACE,KEY_T,KEY_F5,KEY_P] or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)
 if k==KEY_TAB:
  g.main_menu()
  return true
 if k in [KEY_ESCAPE,KEY_F1]:
  paused=not paused
  if paused:g.pause_page("КАРЫМСКАЯ    /    ПАУЗА\n\n%s   позвать группу     •     %s   фонарь\nКогда все на борту — пройди через жёлтую дверь\n1–3   снаряжение    •    %s   бег\n\nEsc   продолжить    •    F9   заново    •    Tab   меню"%[g.input_router.binding_label(&"interact"),g.input_router.binding_label(&"flashlight"),g.input_router.binding_label(&"sprint")])
  else:
   g.resume_play()
   g.hud.hide()
  for a in streams.values()+[p.wind,p.foot,p.device,w.mood.impact,w.mood.knock,w.mood.pulse,g.voice.near]:
   if a:a.stream_paused=paused
  mist.speed_scale=0. if paused else 1.
  p.weather.speed_scale=0. if paused else 1.
  p.spindrift.speed_scale=p.weather.speed_scale
  visible=not paused
  return true
 if paused:return true
 if phase=="epilogue" and k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
  finish()
  return true
 if phase!="search":return true
 if k==KEY_E:interact()
 elif k==KEY_V:g.switch_audio()
 elif k==KEY_F:p.torch.visible=not p.torch.visible
 elif k in [KEY_1,KEY_2,KEY_3] and w.windup<=0.:
  w.weapon=k-KEY_1
  w.equip()
 elif e is InputEventMouseMotion:
  var look:Vector2=g.input_router.mouse_look(e)
  p.walker.rotation.y-=look.x
  p.camera.rotation.x=clampf(p.camera.rotation.x-look.y,-1.47,1.47)
 elif e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_RIGHT:p.camera.fov=43. if e.pressed else 66.
  elif e.button_index==MOUSE_BUTTON_LEFT and e.pressed:w.attack()
 return true

func spawn():
 var here=p.walker.position
 for i in 12:
  if pending<=0 or enemies.size()>=CAP or spawned>=60:return
  var pos=Vector3((-1 if (spawned+i)%2 else 1)*(17.+(spawned+i)%8),0,6.+(i*5+spawned)%6)
  if not nav.clear(nav.cell(pos)) or here.distance_to(pos)<10.:continue
  if phase!="opening" and p.camera.is_position_in_frustum(p.to_global(pos+Vector3.UP)) and clear_line(here,pos):continue
  var near=false
  for a in people+enemies:
   if a.pos.distance_to(pos)<1.32:near=true
  if near:continue
  var mob=unit(pos,spawned,true)
  enemies.append(mob)
  spawned+=1
  pending-=1

func hit(a,impulse):
 w.mood.nearby("growl",a.actor.global_position,-3.,1.24)
 if a.hp>0:return
 enemies.erase(a)
 var corpse=a.actor
 var fall=preload("res://Fall.gd").new()
 fall.begin(corpse,impulse.normalized()*1.23)
 corpse.create_tween().tween_interval(2.5).finished.connect(corpse.queue_free)

func separate(a,others):
 var pos=a.pos
 for other in others:
  if other==a or other.get("state","")=="aboard":continue
  var diff=pos-other.pos
  var gap=diff.length()
  if gap>=.65 or gap<.0001:continue
  var test=pos+diff.normalized()*(.65-gap)*.64
  if nav.clear(nav.cell(test)):pos=test
 a.pos=pos

func escort(dt,here):
 lag.clear()
 var at_train=here.distance_to(GATE)<3.15
 var index=0
 for a in people:
  if a.state=="aboard":continue
  var d=here.distance_to(a.pos)
  var heading=here-a.pos
  if a.state=="found":
   a.wait-=dt
   if a.wait<=0.:a.state="follow"
  if a.state in ["follow","cover"]:
   a.cover_cooldown=maxf(0.,a.get("cover_cooldown",0.)-dt)
   var threatened=false
   if a.state=="cover" or (a.cover_cooldown<=0. and d>2.65 and a.pos.distance_to(GATE)>2.0):
    for enemy in enemies:
     if enemy.stun<=0. and a.pos.distance_squared_to(enemy.pos)<9.0 and clear_line(a.pos,enemy.pos):
      threatened=true
      break
   if a.state=="follow" and threatened:
    a.state="cover"
    a.cover_left=5.
    lag_time=0.
   if a.state=="cover":
    a.cover_left-=dt
    if not threatened or a.cover_left<=0. or (d<=2.65 and clear_line(a.pos,here)):
     a.state="follow"
     a.cover_cooldown=10.
     a.route.clear()
     a.plan=0.
    else:
     lag.append(NAMES[a.id])
  if a.state=="follow":
   var goal=GATE if at_train else here
   var gap=.19 if at_train else 1.14+.23*index
   index+=1
   if d>7.:lag.append(NAMES[a.id])
   if a.pos.distance_to(goal)>gap or not clear_line(a.pos,goal):
    nav.advance(a,goal,dt,4.35 if d>5. else 3.18)
   separate(a,people)
   if at_train and boarder<0 and a.pos.distance_to(GATE)<.88:
    boarder=a.id
    a.state="boarding"
    if boarded==0:speak("Board")
  if a.state=="boarding":
   heading=Vector3.BACK
   var goal=GATE if a.pos.z<GATE.z-.03 or absf(a.pos.x-GATE.x)>.08 else GATE+Vector3.BACK*1.08
   a.pos=a.pos.move_toward(goal,dt*1.78)
   if a.pos.z>=15.19:
    a.state="aboard"
    a.actor.hide()
    boarded+=1
    boarder=-1
    if boarded==6:speak("LastIn")
    continue
  var pt=a.pos+Vector3.UP*(.15*smoothstep(14.1,15.,a.pos.z))
  a.actor.move_runner(dt,pt,heading,here,false,.30 if a.state=="cover" else 0.)
  a.actor.position.y+=pt.y
  if a.state=="hidden" and p.torch.visible and d<4. and p.camera.is_position_in_frustum(p.to_global(a.pos+Vector3.UP)):
   a.actor.reach_arm(".L",Vector3(.26,1.19,.25),Vector3(.48,.83,.03),Quaternion.from_euler(Vector3(-.4,.15,0)))
  if a.id==speaker:a.actor.face(dt,Vector3(.1,0,0),g.voice.mouth(),.1)
 lag_time-=dt
 if lag.size() and lag_time<=0.:
  lag_time=18.
  speak("Lag")

func battle(dt,here):
 next_wave-=dt
 if next_wave<=0.:
  pending+=3 if found else 1
  next_wave=18.+spawned%5
 if not finale and found==6 and here.z> -2.:
  finale=true
  pending+=8
  speak("Danger")
 if pending:spawn()
 var blockers=enemies+people
 hurt=maxf(0.,hurt-dt)
 danger=0.
 for a in enemies:
  var d=a.pos.distance_to(here)
  var heading=here-a.pos
  a.stun=maxf(0.,a.stun-dt)
  a.bite=maxf(0.,a.bite-dt)
  var chasing=found>0 or here.z>0.
  var dest=here if chasing else Vector3((1 if a.id%2 else -1)*13,0,8.)
  if d<6.:danger=1.
  if d>1.08 and a.stun<=0.:
   nav.advance(a,dest,dt,(2.43 if finale else 1.74 if found else 1.26)+.14*(a.id%4))
   separate(a,blockers)
  elif d<1.38 and a.bite<=0. and hurt<=0. and clear_line(a.pos,here):
   w.health=maxi(0,w.health-12)
   hurt=.85
   a.bite=1.54
   w.mood.wound=.53
   w.mood.nearby("growl",a.actor.global_position,2.,.95)
   if w.health==0:
    lose(false)
    return
  a.actor.move_runner(dt,a.pos,heading,here,false)
  a.actor.strike_pose(smoothstep(1.05,1.54,a.bite),a.stun/.38)

func inside_train(pos):
 return pos.z>=TRAIN_THRESHOLD and pos.z<15.45 and absf(pos.x-GATE.x)<TRAIN_DOOR_HALF_WIDTH and absf(pos.y)<.5

func search(dt):
 var current:Vector3=p.walker.position
 var prior=prior_player
 prior_player=current
 var before=left
 if boarded==6 and inside_train(current) and not inside_train(prior) and prior.z<TRAIN_THRESHOLD:
  var fraction=(TRAIN_THRESHOLD-prior.z)/(current.z-prior.z)
  var crossing=prior.lerp(current,fraction)
  if absf(crossing.x-GATE.x)<TRAIN_DOOR_HALF_WIDTH and absf(crossing.y)<.5 and before>dt*fraction:
   left=before-dt*fraction
   win()
   if phase!="search":return
 left=maxf(0.,left-dt)
 if left<=.000001:
  left=0.
  lose(true)
  return
 for t in [60,30]:
  if before>t and left<=t:
   queue.clear()
   speak("SOS5" if t==60 else "SOS6")
 if left<=30 and ceili(before)!=ceili(left):w.sound("relay",1.17)
 var here=p.walker.position
 here.y=0.
 scan(dt)
 var sub=dt
 while sub>0. and phase=="search":
  var step=minf(sub,.08)
  escort(step,here)
  battle(step,here)
  sub-=step
 if phase!="search":return
 if boarded==6 and inside_train(current):
  win()
  if phase!="search":return
 objective="Ищи людей в зале под часами" if found==0 else "Ищи остальных или веди группу к №30" if found<6 else "К жёлтой двери №30" if boarded<6 else "Вернись в вагон №30"
 if last_known!="" and found<6:objective=last_known
 var needing_help=[]
 for a in people:
  if a.state=="cover":needing_help.append(NAMES[a.id])
 if needing_help.size():objective="Подойди и прикрой: "+", ".join(needing_help)
 if target>=0:objective=g.input_router.binding_label(&"interact")+"    Позвать за собой"
 elif here.distance_to(GATE)<1.62:
  if boarded==6:objective="Пройди через жёлтую дверь"
  elif found>boarded:
   var names=[]
   for a in people:
    if a.state not in ["hidden","aboard"]:names.append(NAMES[a.id])
   objective="Ждём   /   "+", ".join(names)
  elif boarded:objective="Вернись за остальными в зал"
 p.hazard_lamp.light_energy=.3+1.6*pow(maxf(0.,cos(age*3.6)),4.)
 p.hazard.visible=cos(age*3.6)>.3
 w.mood.tick(dt)
 w.delay=maxf(0.,w.delay-dt)
 w.draw_age+=dt
 w.switch_age=maxf(0.,w.switch_age-dt)
 if w.windup>0.:
  w.windup=maxf(0.,w.windup-dt)
  if w.windup==0.:w.resolve_attack()
 w.zoom=move_toward(w.zoom,.71 if p.camera.fov<50. else 0.,dt*5.)
 w.pose()
 w.viewmodel.show()
 cold=smoothstep(190.,35.,left)*(.57 if p.inside else 1.)
 w.viewmodel.position.y-=.088 if not w.weapon else 0.
 w.viewmodel.position.x+=cold*.006*sin(age*34.)
 mist.emitting=fmod(age,3.8 if left>60 else 2.2)<.68
 mist.scale_amount_max=1.2+cold
 idle=idle+dt if p.walker.velocity.length()<2. and w.delay==0. else 0.
 var rub=cold*smoothstep(1.,2.,idle)*pow(maxf(0.,sin(age*1.61)),3.)
 w.viewmodel.rotation.z+=rub*.28
 hand.visible=rub>.03 and w.weapon!=2
 hand.position=Vector3(-.14+.24*rub,-.42+.26*rub,-.42)
 hand.rotation=Vector3(1.05,.29,.12+sin(age*23.)*.09)
 var dip=6. if spoken!="" else 0.
 p.wind.volume_db=g.vol-(16. if p.inside else 3.)-dip
 streams.platform_hush.volume_db=g.vol-5.-dip
 streams.platform_breath.volume_db=g.vol-8.+cold*10.-dip
 streams.platform_breath.pitch_scale=1.+cold*.54
 streams.platform_pulse.pitch_scale=1.26 if left<=60. else 1.
 var pulse=streams.platform_pulse
 pulse.volume_db=move_toward(pulse.volume_db,g.vol-dip+(1. if finale else -4. if danger else -13. if found else -36.),dt*24.)

func tick(dt):
 if phase in ["lost","done"]:return
 if paused or w.chart.visible or not g.running:
  g.voice.stream_paused=paused or w.chart.visible or not g.running
  if streams.has("braking"):streams.braking.stream_paused=true
  return
 g.voice.stream_paused=false
 if streams.has("braking"):streams.braking.stream_paused=false
 age+=dt
 dialogue(dt)
 match phase:
  "arrival","ready":prepare(dt)
  "opening":
   if age>=1.8:
    phase="search"
    age=0.
    left=LIMIT
    prior_player=p.walker.position
    w.viewmodel.show()
  "search":search(dt)
  "epilogue":movie(dt)
 queue_redraw()

func quiet():
 for a in streams.values():a.stop()
 g.voice.stop_voice()
 w.mood.silence()
 queue.clear()
 caption=""
 spoken=""
 voice_left=0.
 p.silence()
 w.viewmodel.hide()
 mist.emitting=false
 hand.hide()
 w.mood.hide()

func lose(frost):
 phase="lost"
 quiet()
 hide()
 w.fail("Переохлаждение   /   В поезде %d из 6"%boarded if frost else "Заражённые настигли Диму на станции")
 g.voice.say("SOS7" if frost else "SOS8")

func win():
 if phase!="search" or left<=0. or w.health<=0 or boarded!=6 or not inside_train(p.walker.position):return
 phase="epilogue"
 age=0.
 quiet()
 for a in people:
  for n in range(30,0,-1):
   if w.people[n]+rescued.values().count(n)<6:
    rescued["K%02d"%a.id]=n
    break
 result_saved=w.commit_station_rescue(layout,rescued,left)
 music("platform_breath",false).volume_db=g.vol
 p.torch.hide()
 p.walker.rotation=Vector3.ZERO
 p.camera.rotation=Vector3.ZERO
 p.camera.fov=65.
 p.camera.position=Vector3.ZERO
 p.camera.reparent(p,false)
 p.camera.position=Vector3(GATE.x,1.51,15.28)
 for s in [-1,1]:
  var door=Node3D.new()
  p.add_child(door)
  doors.append(door)
  for part in [[1.,.04,2.52],[.56,.12,1.12],[2.25,.12,.58]]:
   g.mesh(door,Vector3(0,part[0],0),Vector3(.79,part[2],.062),g.paint("b48039" if part[1]>.05 else "28383e"))
  for edge in [-1,1]:g.mesh(door,Vector3(edge*.36,1.54,0),Vector3(.067,1.,.09),g.paint("d8a84b"))
  door.position=Vector3(GATE.x+s*1.12,0,14.61)
 for obj in g.yard.get_children():
  if not obj.has_meta("wagon"):continue
  train[obj]=obj.position.z
  if obj.get_meta("wagon")<27 or not obj is MultiMeshInstance3D:continue
  var mm=obj.multimesh
  if not mm.mesh is CylinderMesh:continue
  for i in mm.instance_count:
   var wheel_transform=mm.get_instance_transform(i)
   if absf(wheel_transform.origin.y-.492)<.001:wheels.append([mm,i,wheel_transform])
 movie(0.)

func movie(dt):
 if age<3.6:
  if age>2.42 and not streams.has("slam"):music("slam",false).volume_db=g.vol-4.
  for i in 2:doors[i].position.x=GATE.x+(2*i-1)*lerpf(1.12,.39,smoothstep(.35,2.47,age))
 elif age<10.:
  if stage==0:
   stage=1
   guest=people[3].actor
   guest.show()
   p.light(Vector3(GATE.x-.58,1.88,13.6),"ffcc90",.87,2.4)
   guest.move_runner(0.,Vector3(GATE.x,.11,14.19),Vector3.FORWARD,GATE,false)
   cup=Node3D.new()
   guest.add_child(cup)
   g.make_cup(cup)
   p.camera.position=Vector3(GATE.x+.14,1.58,13.07)
   p.camera.look_at(p.to_global(Vector3(GATE.x,1.5,14.19)))
   speak("RescueTea")
   music("platform_home").volume_db=g.vol-3.
  guest.move_runner(dt,Vector3(GATE.x,.11,14.19),Vector3.FORWARD,GATE,false)
  guest.position.y+=.08
  guest.face(dt,Vector3(.16,.11,0),g.voice.mouth(),.18)
  cup.position=Vector3(0,.92+.008*sin(age*5.),.39)
  for s in [-1,1]:guest.reach_arm(".L" if s>0 else ".R",cup.position+Vector3(.119*s,0,0),Vector3(.39*s,.67,.08),Quaternion.from_euler(Vector3(.26,-s*.34,s*.14)))
  if age>7. and stage==1:
   stage=2
   music("spoons",false).volume_db=g.vol
 else:
  if stage<3:
   stage=3
   for mob in enemies:mob.actor.hide()
   if guest:guest.hide()
   for door in doors:door.hide()
   for id in w.story.departure_lines():speak(id)
   g.chapter.stopped=false
   speed=1.
   g.amb.volume_db=g.vol-6.
  var t=age-10.
  var shift=.244*t*t
  for obj in train:obj.position.z=train[obj]+shift
  for row in wheels:
   var wheel_transform=row[2]
   wheel_transform.basis=Basis(Vector3.RIGHT,shift/.498)*wheel_transform.basis
   row[0].set_instance_transform(row[1],wheel_transform)
  for obj in p.building.moving:obj.visible=false
  if t<6.:
   p.camera.position=Vector3(-8.+shift,2.08,13.57)
   p.camera.look_at(p.to_global(Vector3(shift,3.8,0)))
  else:
   p.camera.position=Vector3(-22.,1.82,13.01)
   p.camera.look_at(p.to_global(Vector3(shift-18.,1.29,17.)))
   p.camera.environment.fog_density=.021+maxf(0.,t-7.)*.005
  if age>=27. and queue.is_empty() and spoken=="":finish()

func finish():
 if phase!="epilogue":return
 if not result_saved:result_saved=w.commit_station_rescue(layout,rescued,left)
 phase="done"
 w.finished=true
 w.story.data.phase="finished"
 quiet()
 for obj in train:obj.position.z=train[obj]
 for row in wheels:row[0].set_instance_transform(row[1],row[2])
 w.mood.flash.reparent(g.cam,false)
 w.viewmodel.reparent(g.cam,false)
 p.close()
 p.queue_free()
 p=null
 g.yard.show_yard(false)
 g.amb.stop()
 g.hud.hide()
 g.chapter.stopped=false
 g.voice.bind_listener(g.player)
 g.voice.near.unit_size=2.1
 g.running=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 w.sheet.text="ПРОДОЛЖЕНИЕ СЛЕДУЕТ\n\nКарымская    →    Кайдалово    →    Урульга\nСпасены   6 / 6     •     Осталось   %02d:%02d     •     В составе   %d\n%s\n%s\n\nM   карта    •    F9   повтор    •    Tab   меню"%[int(int(left)/60.0),int(left)%60,w.population(),w.story.OUTCOMES.get(w.story.data.outcome,""),"Список   /   "+w.story.data.writer if w.story.data.writer!="" else "Ремонтов   %d"%w.cleared]
 if not result_saved:w.sheet.text+="\nРезультат не удалось записать"
 w.sheet.show()
 hide()

func label_at(line,y,fs,color=Color("f7ead1")):
 var font=ThemeDB.fallback_font
 var width=minf(1380.,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+46.)
 var rect=Rect2((1440.-width)*.5,y-fs-6,width,fs+21)
 draw_rect(rect,Color("07141edc"))
 draw_string(font,Vector2(rect.position.x,y),line,HORIZONTAL_ALIGNMENT_CENTER,width,fs,color)

func _draw():
 if not g:return
 if phase=="search":
  for i in 12:
   var a=cold*(1.-i/12.)*.58
   draw_rect(Rect2(i*5,i*5,1440-10*i,810-10*i),Color(.74,.87,1.,a),false,5.1)
  var secs=ceili(left)
  label_at("%02d:%02d     /     Найдено  %d/6     •     В поезде  %d/6"%[int(secs/60.0),secs%60,found,boarded],54,25,Color("ff976b" if secs<=60 else "a4e6d9"))
  label_at(objective,103,21)
  label_at("Здоровье  %d     /     %s   %d     •     1   2   3     /     %s   фонарь%s"%[w.health,w.ARMS[w.weapon],w.stock[w.weapon],g.input_router.binding_label(&"flashlight"),"    •    Отстали  %d"%lag.size() if lag.size() else ""],772,19)
  draw_circle(Vector2(720,405),2.6,Color.WHITE)
 elif phase=="opening":
  draw_rect(Rect2(0,0,1440,810),Color(0,0,0,1.-smoothstep(.0,.85,age)))
  label_at("КАРЫМСКАЯ     /     −45 °C      •      ВЫХОД №30",708,24)
 elif phase=="epilogue":
  draw_rect(Rect2(0,0,1440,810),Color(0,0,0,smoothstep(22.,25.,age)))
  if age>24.:label_at("ПРОДОЛЖЕНИЕ СЛЕДУЕТ",413,42)
  else:label_at("Пробел   •   пропустить",775,15)
 if caption!="":
  draw_rect(Rect2(108,626,1224,83),Color("0a141ee6"))
  draw_multiline_string(ThemeDB.fallback_font,Vector2(128,659),caption,HORIZONTAL_ALIGNMENT_CENTER,1184,20,2,Color("f9e3bb"))
