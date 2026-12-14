extends Node
var requests=preload("res://Requests.gd").new()
var calm=0.
const TASKS=["Привод шлюза","Фильтр вентиляции","Реле освещения","Заряд генератора","Наружный уплотнитель"]
const ARMS=["Бита","Пистолет","Дробовик"]
const STOPS=["Карымская","Дарасун","Могойтуй","Агинская","Оловянная","Борзя"]
const NAMES=["Лида","Артём","Вера","Максим","Глеб","Майя","Полина","Юрий"]
var game
var car
var active=false
var tail=30
var people={}
var jobs=[]
var threats=[]
var carriers=[]
var caches={}
var stage=0
var arrival=370.
var interval=randf_range(180.,300.)
var exposure=0.
var cut_from=0
var health=100
var weapon=0
var stock=[24,14,4]
var hits=0
var delay=0.
var confirm=0.
var lost=""
var queue=[]
var status
var sheet
var hint
var audio=AudioStreamPlayer.new()
var murmur=4.
var cries=[]
var voices=AudioStreamPlayer.new()
var warning=false
var next_intrusion=randf_range(105.,145.)
var marker
var walkers=[]
var cleared=0
var viewmodel
var scanned=false
var note=""
var ttl=0.

func surface(c):
 return game.paint(c)

func _ready():
 add_child(audio)
 add_child(voices)

func _exit_tree():
 audio.stop()
 voices.stop()
 audio.stream=null
 voices.stream=null

func start(g):
 if active:return
 game=g
 active=true
 for n in range(1,31):
  people[n]=6 if g.TYPES[n]=="Жилой" else 3
  if n%3==0 or n==14:caches[n]=true
 var layer=CanvasLayer.new()
 layer.layer=14
 add_child(layer)
 status=panel(layer,955,65,455,96,16)
 hint=panel(layer,415,540,610,47,18)
 sheet=panel(layer,345,195,750,390,23)
 sheet.hide()
 cries=[lament(132.,false),lament(265.,true)]
 equip()
 requests.setup(self)
 tell("J   просьбы экипажа     •     F1   управление",9.)
 for n in g.loaded:populate(n)

func panel(parent,x,y,w,h,fs):
 var label=Label.new()
 parent.add_child(label)
 label.position=Vector2(x,y)
 label.size=Vector2(w,h)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size",fs)
 label.add_theme_color_override("font_color",Color("ead8ac"))
 var bg=StyleBoxFlat.new()
 bg.bg_color=Color("101c20e8")
 bg.border_color=Color("987343")
 bg.border_width_left=3
 bg.content_margin_left=12
 bg.content_margin_right=12
 label.add_theme_stylebox_override("normal",bg)
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return label

func tell(t,d=3.):
 note=t
 ttl=d

# A pair of quiet, breathy voices, synthesized once per watch.
func lament(hz,sobs):
 var wave=AudioStreamWAV.new()
 wave.mix_rate=11025
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 var data=PackedByteArray()
 data.resize(2*wave.mix_rate*3)
 var phase=0.
 var air=0.
 var rng=RandomNumberGenerator.new()
 rng.seed=int(hz)
 for i in wave.mix_rate*3:
  var t=float(i)/wave.mix_rate
  var u=fmod(t,.75)/.75 if sobs else t/3.
  var amp=sin(PI*u)*sin(PI*t/3.)
  phase+=TAU*hz*(1.12-.24*u+.041*sin(t*34.)+.023*sin(t*17.))/wave.mix_rate
  air=.79*air+.21*rng.randf_range(-1.,1.)
  var voice=sin(phase)+.47*sin(2*phase)+.22*sin(3*phase)+.11*sin(5*phase)
  data.encode_s16(i*2,int(10500*amp*(voice+air*.52)))
 wave.data=data
 return wave

func sound(id,p=1.):
 audio.volume_db=game.vol
 audio.pitch_scale=p
 audio.stream=game.voice.clip(id)
 if DisplayServer.get_name()!="headless":audio.play()

func equip():
 if viewmodel:viewmodel.queue_free()
 viewmodel=Node3D.new()
 game.cam.add_child(viewmodel)
 var length=[.59,.23,.55][weapon]
 if weapon==0:
  var wood=CylinderMesh.new()
  wood.top_radius=.042
  wood.bottom_radius=.019
  wood.height=.66
  wood.radial_segments=16
  var bat=MeshInstance3D.new()
  viewmodel.add_child(bat)
  bat.mesh=wood
  bat.material_override=surface("794731")
  bat.rotation.x=-PI/2
  for i in 3:
   game.mesh(viewmodel,Vector3(0,0,-.26+i*.026),Vector3(.084,.013,.084),surface("3b3028"),1).rotation.x=-PI/2
 else:
  game.mesh(viewmodel,Vector3.ZERO,Vector3(.052,.058,length),surface("313738"))
  game.mesh(viewmodel,Vector3(0,-.066,length*.36),Vector3(.046,.13,.07),surface("503628"))
  game.mesh(viewmodel,Vector3(0,.034,-length*.42),Vector3(.008,.015,.013),surface("ba995b"))
  if weapon==2:game.mesh(viewmodel,Vector3(0,-.038,-.055),Vector3(.063,.05,.22),surface("785038"))
 pose()

func pose():
 var kick=sin(PI*clampf(delay/[.65,.32,1.05][weapon],0,1))
 viewmodel.position=Vector3(.25-kick*(.32 if weapon==0 else 0.),-.24+.05*kick,-.50+.09*kick)
 viewmodel.rotation=Vector3(.64-kick if weapon==0 else kick*.19,.16,.09)
 viewmodel.visible=not game.cup and not outside() and queue.is_empty() and lost=="" and not game.seated

func outside():
 return active and game.yard and game.yard.active

func person(parent,i,enemy):
 car=parent
 var a=preload("res://Runner.gd").new()
 a.spawn(self,i,enemy)
 return a

func populate(n):
 if not active or not people.has(n):return
 var room=game.loaded[n]
 if room.has_node("Refugees"):return
 var group=Node3D.new()
 group.name="Refugees"
 room.add_child(group)
 for i in mini(people[n],6):
  var a=person(group,n+i,false)
  var side=1 if i%2 else -1
  var p=Vector3(side*.69,0,[-6.85,6.85,-5.7,5.7,-4.55,4.55][i])
  a.scale.x/=room.scale.x
  a.move_runner(0.,p,Vector3(-side,0,.4),Vector3.ONE*100,false)
 if caches.has(n):
  game.mesh(group,Vector3(.55,.17,3.),Vector3(.38,.34,.45),surface("65532f"))
  game.mesh(group,Vector3(.55,.35,3.),Vector3(.09,.025,.44),surface("e3b75b"))
 if n==tail:
  game.mesh(group,Vector3(0,1.25,-8.88),Vector3(2.,2.5,.1),surface("343e3b"))

func refresh(n):
 if not game.loaded.has(n):return
 var group=game.loaded[n].get_node_or_null("Refugees")
 if group:
  game.loaded[n].remove_child(group)
  group.queue_free()
 populate(n)

func center(n):
 return (15-n)*18.

func breach(n):
 if n>tail:return
 threats.append({"n":n,"z":center(n)-5.,"hp":100,"bite":1.5,"spread":27.,"actor":null})
 sound("growl")
 tell("Прорыв в №%02d    /    Доберись до вагона или отцепи хвост"%n)

func next_stop():
 return STOPS[stage%STOPS.size()]

func dispatch(kind=randi_range(0,4),n=0):
 if n==0:n=clampi(game.car+randi_range(-3,3),1,tail)
 if jobs.size()>=2:return
 if jobs.size():
  if jobs[0].kind>=3 or jobs[0].left<32.:return
  n=clampi(jobs[0].n+1 if jobs[0].n<tail else jobs[0].n-1,1,tail)
  if n==jobs[0].n:return
  kind=randi_range(0,2)
  jobs[0].left+=12.
 jobs.append({"n":n,"kind":kind,"left":maxf(75.,100.-stage*3.)+(20. if requests.repair==2 else 0.)+absf(game.player.position.z-center(n))/3.5,"work":0.})
 sound("alert")
 if kind>=3:
  exposure=24.
  marker=Node3D.new()
  game.yard.add_child(marker)
  marker.position=Vector3(2.22,1.4,-18*n-9)
  game.mesh(marker,Vector3.ZERO,Vector3(.4,.96,.8),surface("343c38"))
  game.mesh(marker,Vector3(.22,.15,0),Vector3(.05,.12,.58),surface("ffbb65"))
  var lamp=OmniLight3D.new()
  marker.add_child(lamp)
  lamp.position.x=.6
  lamp.light_color=Color("ffa336")
  lamp.omni_range=3.

func exit_yard():
 game.yard.show_yard(false)
 for a in walkers:a.queue_free()
 walkers.clear()

func try_exit():
 if outside():
  exit_yard()
  return
 for j in jobs:
  if j.kind>=3:
   if game.seated:
    game.seat()
    game.sitmix=0.
   if game.cup:game.put_back()
   enter_yard()
   return
 if jobs.size():tell("Ремонт внутри №%02d   /   Ищи красную лампу"%jobs[0].n,5.)
 else:tell("Поезд на ходу. Выход откроется при наружной аварии.")

func enter_yard():
 game.yard.show_yard(true)
 var v=game.yard.view
 v.position=marker.position+Vector3(1.1,.28,10.)
 v.rotation=Vector3(0,.08,0)
 for i in 3:
  var a=person(game.yard,i,true)
  a.move_runner(0.,marker.position+Vector3(1+i,-1.4,-19-i*3),Vector3.BACK,v.position,false)
  walkers.append(a)

func fail(reason):
 lost=reason
 sheet.show()
 sheet.text="АС–001     /     СВЯЗЬ ПОТЕРЯНА\n\n"+reason+"\n\nОстановок  %d     •     Ремонтов  %d\n\nTab    главное меню"%[stage,cleared]
 sound("growl",.74)
 game.running=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func station():
 stage+=1
 arrival=maxf(285.,390.-stage*12.)
 requests.isolation=requests.clinic and tail>=27
 var names=NAMES.duplicate()
 names.shuffle()
 for i in mini(5,2+stage):
  var ill=randf()<minf(.52,.14+.045*stage)
  queue.append([names[i],ill,randf() < (.86 if ill else .12)])
 scanned=false
 game.running=false
 stock[1]+=4
 if stage%2:stock[2]+=1
 health=mini(100,health+18)
 manifest()

func manifest():
 var who=queue.front()
 sheet.show()
 sheet.text="СТОЯНКА  %02d    /    %s\n\n%s    •    В очереди  %d\n%s\n\nR   сканировать     •     Точность ≈ 87 %%\nE   впустить в №%02d       X   отказать\n\nПеревязка  •  +4 патрона, ещё +1 за посадку"%[stage,STOPS[(stage-1)%STOPS.size()],who[0],queue.size(),("Высокий риск" if who[2] else "Признаков нет") if scanned else "Проба не взята",maxi(1,game.car)]

 if requests.isolation:sheet.text+="\nQ    отправить в изолятор Анны"

func admit(yes,isolated=false):
 var who=queue.pop_front()
 if yes:
  var n=27 if isolated else maxi(1,game.car)
  people[n]+=1
  health=mini(100,health+4)
  stock[1]+=1
  if isolated:requests.isolation=false
  elif who[1]:carriers.append([n,randf_range(14.,42.)])
  refresh(n)
 scanned=false
 if queue.is_empty():
  sheet.hide()
  game.running=true
  calm=60.
  tell("Отправление   /   Пассажиров  %d"%population())
 else:manifest()

func population():
 var count=0
 for n in people:count+=people[n]
 return count

func cut():
 var n=game.car
 if n<1 or n>=tail:
  tell("Для отцепки встань в последнем сохраняемом вагоне")
  return
 if confirm<=0.:
  confirm=4.
  cut_from=n
  tell("Повтори X   /   Оставить №%02d–%02d вместе с людьми?"%[n+1,tail],4.)
  return
 if cut_from!=n:
  confirm=0.
  return
 confirm=0.
 tail=n
 if tail<27:requests.isolation=false
 if tail<25 and not game.power:
  game.power=true
  game.update_all()
 for i in people.keys():
  if i>tail:people.erase(i)
 for t in threats.duplicate():
  if t.n>tail:remove_enemy(t)
 for j in jobs.duplicate():
  if j.n>tail:
   if j.kind>=3:marker.queue_free()
   jobs.erase(j)
 carriers=carriers.filter(func(c):return c[0]<=tail)
 for obj in game.yard.get_children():
  if obj.get_meta("wagon",-1)>tail:obj.hide()
 for worker in game.roster.workers:
  worker.low=maxf(worker.low,center(tail)-4.)
  if worker.high<worker.low:
   worker.hide()
   worker.footfall.stop()
  else:worker.position.z=maxf(worker.position.z,worker.low)
 game.stream_rooms()
 refresh(n)
 sound("slam")
 tell("Расцепка   /   Осталось людей  %d"%population())

func remove_enemy(t):
 if is_instance_valid(t.actor):t.actor.queue_free()
 threats.erase(t)

func attack():
 if delay>0 or game.cup or game.seated:return
 if stock[weapon]<=0:
  tell("Бита сломана   /   M   найти мастерскую" if weapon==0 else "Нет патронов")
  return
 delay=[.65,.32,1.05][weapon]
 stock[weapon]-=1
 sound("slam" if weapon else "step",[.74,1.58,.88][weapon])
 if weapon==0:
  hits+=1
  if randf()<.07/(1.+.32*hits):stock[0]=0
 var best=null
 var range_left=[2.45,15.,10.][weapon]
 var part=""
 for t in threats:
  if t.n!=game.car:continue
  var offset=Vector3(0,0,t.z)-game.cam.global_position
  var aim=-game.cam.global_basis.z
  var d=offset.dot(Vector3(aim.x,0,aim.z))/maxf(.01,1.-aim.y*aim.y)
  var miss=aim*d-offset
  if d<0 or d>range_left or absf(miss.x)>(.55 if weapon!=1 else .37) or miss.y<.05 or miss.y>2.:continue
  best=t
  range_left=d
  part="Head" if miss.y>1.47 else ("UpperArm.L" if miss.x>0 else "UpperArm.R") if absf(miss.x)>.23 else ""
 if best==null:return
 best.hp-=[35,52,115][weapon]*(2 if part=="Head" else 1)
 best.bite+=.35
 if best.hp<=0:
  if is_instance_valid(best.actor):
   var a=best.actor
   best.actor=null
   if weapon==2 and part!="":fragment(a,part)
   var tween=a.create_tween()
   tween.tween_property(a,"rotation:x",-1.48,.35)
   tween.parallel().tween_property(a,"position:y",.15,.35)
   tween.tween_callback(a.queue_free)
  threats.erase(best)
  tell("Сектор чист" if threats.is_empty() else "Осталось заражённых  %d"%threats.size())
 else:tell("Попадание    /    %d"%best.hp,1.)

func fragment(a,part):
 var bone=a.joints.get(part,-1)
 if bone<0:return
 var pos=a.skeleton.global_transform*a.skeleton.get_bone_global_pose(bone).origin
 a.skeleton.set_bone_pose_scale(bone,Vector3.ONE*.001)
 var piece=game.mesh(game,pos,Vector3(.22,.26 if part=="Head" else .45,.22),surface("5b4038"),2)
 var t=piece.create_tween()
 t.tween_property(piece,"position",pos+Vector3(.34,.28,.18),.16)
 t.tween_property(piece,"position",Vector3(.75,.13,pos.z+.5),.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 t.parallel().tween_property(piece,"rotation:z",4.,.38)
 t.tween_interval(1.)
 t.tween_callback(piece.queue_free)

func command(e):
 if not active:return false
 var key=e.physical_keycode if e is InputEventKey and e.pressed and not e.echo else 0
 if lost:
  if key==KEY_TAB:game.main_menu()
  return true
 if queue.size():
  if key==KEY_R:
   if not scanned and requests.ledger in [0,1]:requests.ledger+=1
   scanned=true
   manifest()
  if key==KEY_Q and requests.isolation:admit(true,true)
  elif key in [KEY_E,KEY_X]:admit(key==KEY_E)
  return true
 if not game.running or game.chapter.mode!="":return false
 if key in [KEY_B,KEY_F2]:
  try_exit()
  return true
 if outside():
  return key!=0 and key not in [KEY_ESCAPE,KEY_F]
 if key==KEY_J:
  requests.journal()
  return true
 if key==KEY_T and tail<25:
  tell("Щит отцеплен. Работает резервная сеть.")
  return true
 if key==KEY_M:
  var places=[]
  for i in range(1,tail+1):
   if caches.has(i):places.append("%02d"%i)
  game.pause_page("АС-001     /     ВАГОН №%02d     /     ХВОСТ №%02d\n\nНомера растут к хвосту. Ремонт биты в №%02d.\n\nТайники    %s\n\nEsc    вернуться"%[game.car,tail,mini(5,tail),"   ".join(places)])
  return true
 if key in [KEY_ESCAPE,KEY_F1]:
  game.pause_page("БАЙКАЛ    /    "+str(population())+" пассажиров\n\nShift   бег     •     E удерживать у метки ремонта\nB или F2   наружная авария / возврат     •     J   просьбы\n1 / 2 / 3    бита / пистолет / дробовик     •     ЛКМ   удар\nR   тайник в каждом третьем вагоне, M   список тайников и мастерская\nX дважды    отцепить всё позади текущего вагона\n\nEsc    вернуться     •     Tab    меню     •     Q    выйти")
  return true
 if key==KEY_X:cut()
 elif key in [KEY_1,KEY_2,KEY_3]:
  weapon=key-KEY_1
  equip()
 elif key==KEY_R:
  if game.cup:return false
  if near_cache():
   caches.erase(game.car)
   stock[1]+=randi_range(3,6)
   if randf()<.35:stock[2]+=2
   stock[0]=24
   hits=0
   refresh(game.car)
   tell("Новая бита и боезапас")
  elif game.car==mini(5,tail):
   stock[0]=24
   hits=0
   tell("Бита восстановлена")
  else:tell("Ищи ящик с латунной полосой в каждом третьем вагоне")
 elif key==KEY_E and near_job()!=null:return true
 elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not game.cup:
  attack()
 elif key==KEY_G:return true
 else:return false
 return true

func near_cache():
 return caches.has(game.car) and absf(game.player.position.z-center(game.car)-3.)<1.6

func near_job():
 for j in jobs:
  if j.kind>=3:
   if outside() and game.yard.view.position.distance_to(marker.position)<2.4:return j
  elif j.n==game.car and not outside() and absf(game.player.position.z-center(j.n))<1.9:return j
 return null

func advance_enemies(dt):
 for t in threats.duplicate():
  t.spread-=dt
  if t.spread<=0:
   if people[t.n]>0:
    people[t.n]-=1
    refresh(t.n)
    breach(t.n)
   elif t.n>1:breach(t.n-1)
   else:
    fail("Заражённые добрались до кабины")
    return
   t.spread=35.
  if threats.size()>=8:
   fail("Восемь заражённых прорвали оцепление")
   return
  if not game.loaded.has(t.n):
   if is_instance_valid(t.actor):t.actor.queue_free()
   t.actor=null
   continue
  var here=game.car==t.n and not outside()
  var target=game.player.position if here else Vector3(0,0,center(t.n))
  var z=target.z
  if here and absf(z-t.z)<1.15:
   t.bite-=dt
   if t.bite<=0:
    t.bite=1.6
    health-=14
    sound("growl")
    if health<=0:
     fail("Дежурный не вышел на связь")
     return
  else:t.z=move_toward(t.z,z,dt*minf(2.6,1.3+stage*.12))
  var p=Vector3(0,0,t.z)
  var fresh=not is_instance_valid(t.actor)
  if fresh:t.actor=person(game,t.n,true)
  t.actor.move_runner(0. if fresh else dt,p,Vector3(0,0,1 if z>=p.z else -1),target,false)

func tick(dt):
 if not active:return
 voices.stream_paused=not game.running
 voices.volume_db=game.vol-12
 status.visible=game.running and game.chapter.mode=="" and game.ui_on
 hint.visible=status.visible
 audio.stream_paused=not game.running and not lost
 audio.volume_db=game.vol
 if not game.running or game.chapter.mode!="" or game.tunnel>0:
  viewmodel.hide()
  return
 dt=minf(dt,.15)
 requests.quiet=maxf(0.,requests.quiet-dt)
 var free=jobs.is_empty() and threats.is_empty() and not outside() and requests.quiet<=0. and not game.seated
 if free:
  arrival-=dt
  calm=maxf(0.,calm-dt)
  if calm<=0.:
   interval-=dt
   next_intrusion-=dt
 else:calm=maxf(calm,40.)
 ttl-=dt
 confirm-=dt
 delay=maxf(0.,delay-dt)
 pose()
 murmur-=dt
 if murmur<=0:
  murmur=randf_range(8.,18.)
  if threats.size() or outside():sound("growl",.85)
  elif people.get(game.car,0)>0:
   voices.pitch_scale=randf_range(.85,1.08)
   voices.stream=cries.pick_random()
   if DisplayServer.get_name()!="headless":voices.play()
 if game.loaded.has(game.car) and people.has(game.car):
  var group=game.loaded[game.car].get_node_or_null("Refugees")
  if group:
   for actor in group.get_children():
    if actor.has_method("move_runner"):
     actor.clock+=dt
     var phase=actor.clock+actor.runner_id*1.7
     actor.pose("Spine",Vector3(.17+.07*sin(2.*phase),0,.05*sin(phase)))
     actor.face(dt,Vector3(.24+.08*sin(phase*3.),.14*cos(phase),.06),.25,0.)
 if free and calm<=0. and next_intrusion<15. and not warning and arrival>35.:
  warning=true
  sound("roof",.82)
  tell("Над головой скребёт металл. Шаги останавливаются.",5.)
 if free and calm<=0. and next_intrusion<=0 and arrival>35.:
  warning=false
  breach(clampi(game.car+randi_range(-1,1),1,tail))
  next_intrusion=maxf(130.,210.-stage*10.)+randf_range(0.,45.)
 for c in carriers.duplicate():
  if jobs.size() or outside() or requests.quiet>0.:continue
  c[1]-=dt
  if c[1]<=0:
   carriers.erase(c)
   people[c[0]]-=1
   refresh(c[0])
   breach(c[0])
 advance_enemies(dt)
 if lost:return
 if arrival<=0 and free and threats.is_empty():
  station()
  return
 if free and calm<=0. and interval<=0 and arrival>35. and threats.is_empty():
  dispatch()
  if stage>=3 and randf()<.12:dispatch()
  interval=randf_range(maxf(180.,240.-stage*6.),maxf(270.,360.-stage*9.))
 var msg=note if ttl>0 else ""
 var lines=["♥ %d    /    %s  %d    /    №01–%02d    /    F1"%[health,ARMS[weapon],stock[weapon],tail]]
 if outside():
  exposure-=dt
  var eye=game.yard.view.position
  for a in walkers:
   var p=a.position
   p.y=0
   var dest=Vector3(eye.x,0,eye.z)
   a.move_runner(dt,p.move_toward(dest,dt*1.52),dest-p,eye,false)
   if p.distance_to(dest)<1.1:exposure-=dt*4.
  if exposure<=0:
   fail("Бригада не вернулась с перегона")
   return
  game.tip.text=""
  msg="К щиту   •   %d м     /     B   обратно   %d с"%[ceili(eye.distance_to(marker.position)),ceili(exposure)]
 elif near_cache() and ttl<=0:msg="R    /    Открыть тайник"
 for j in jobs.duplicate():
  j.left-=dt
  if j.left<=0:
   fail("Отказ узла №%02d. Через шлюз прорвались заражённые."%j.n)
   return
  var distance=center(j.n)-game.player.position.z
  var direction="к хвосту" if distance<0 else "к носу"
  if j.kind>=3:direction="B / F2 наружу" if not outside() else "%d с снаружи"%ceili(exposure)
  elif j.n==game.car:direction+=" %d м"%ceili(absf(distance))
  if not outside() and ttl<=0:
   msg="Снаружи   •   B или F2   выйти к №%02d"%j.n if j.kind>=3 else "Внутри №%02d   •   Красная лампа в центре   /   E"%j.n
  lines.append("№%02d   %s   %d с   %s"%[j.n,TASKS[j.kind],ceili(j.left),direction])
  if j.kind<3 and game.loaded.has(j.n):
   var room=game.loaded[j.n]
   if not room.has_node("Fault"):
    var fault=Node3D.new()
    fault.name="Fault"
    room.add_child(fault)
    fault.position=Vector3(0,2.18,0)
    game.mesh(fault,Vector3.ZERO,Vector3(.48,.16,.29),surface("333533"))
    for side in [-1,1]:
     game.mesh(fault,Vector3(0,0,.15*side),Vector3(.32,.048,.02),surface("ff572d"))
    var red=OmniLight3D.new()
    fault.add_child(red)
    red.light_color=Color("ff682e")
    red.omni_range=2.2
   room.get_node("Fault").get_child(3).light_energy=1.+.68*sin(j.left*6.)
  if near_job()==j:
   if Input.is_physical_key_pressed(KEY_E):j.work+=dt
   msg="Удерживай E   /   %s   %d %%"%[TASKS[j.kind],mini(100,int(100*j.work/3.))]
   if j.work>=3.:
    if j.kind<3:game.loaded[j.n].get_node("Fault").queue_free()
    jobs.erase(j)
    cleared+=1
    if requests.repair==0:requests.repair=1
    if outside():
     exit_yard()
     marker.queue_free()
     stock[1]+=3
     if randf()<.42:stock[2]+=1
    sound("relay")
    tell("Контур восстановлен")
 if threats.size():
  var sectors=[]
  for t in threats:
   if not sectors.has(str(t.n)):sectors.append(str(t.n))
  lines.append("ЗАРАЖЕНИЕ   № "+", ".join(sectors)+"   /   %d из 8"%threats.size())
 elif jobs.is_empty():lines.append("%s   •   Людей  %d   /   J   просьбы"%[next_stop(),population()])
 status.text="\n".join(lines)
 hint.text=msg
 hint.visible=hint.visible and msg!=""
