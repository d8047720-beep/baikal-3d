extends Node
# Chapter one. Keep only story state in the checkpoint, never streamed nodes.
const NAMES=["Марк Левин","Виктор Серов","Павел Юдин"]
const ANSWERS=[
 "«Две ложки. Даже если одна осталась. Дим, она про тебя весь вечер рассказывала».",
 "«Сахар? Ты серьёзно? У меня сын на другом берегу, мне туда надо».",
 "«Одну, наверно. Парень, у меня пальцы не гнутся. Пустишь к печке?»"]
const CALLS=[
 "Карымская   /   На перроне трое. Среди них заражённый.\nНа холоде проступят трещины.",
 "Кристина   /   Димка, я жива! Передала конверт в Карымской.\nСпроси, сколько ложек сахара. Тот, кто знает, отдаст письмо."]
const SLOT="user://baikal-chapter1.json"
const STATION_Z=-4.5
var g
var ui=preload("res://Dispatch.gd").new()
var enabled=false
var writing=false
var save_error=false
var saved_for=0.
var mode=""
var incident=0
var heard=0
var order=[0,1,2]
var sick=1
var verdicts=[]
var questioned=false
var envelope=false
var cooled=false
var stopped=false
var platform
var visited=false
var receipt=false
var asked_outside=0
var escaped=false
var escape_view
var station
var frequency=508.
var peaks=[568.,691.]
var chosen=0
var ice=0.
var cold_hold=false
var transition=0.
var notice=""
var notice_time=0.
var playing=0.
var pending_call=0.
var report_delay=0.
var noise=AudioStreamPlayer.new()
var click=AudioStreamPlayer.new()
var ambience=AudioStreamPlayer.new()
var saved_torch=false
var pressed_left=false
var pressed_right=false
var adjustment=0.

func setup(train):
 g=train
 add_child(ui)
 ui.make(self)
 for node in [noise,click,ambience]:add_child(node)
 noise.stream=g.voice.clip("hiss")
 noise.stream.loop=true

func begin(allow_save):
 enabled=true
 order.shuffle()
 sick=randi_range(0,2)
 peaks=[float(randi_range(542,591)),float(randi_range(655,718))]
 writing=allow_save
 ui.show_mode("")
 save()

func completed():
 return escaped

func infected_inside():
 return completed() and verdicts[order.find(sick)]==1

func got_mail():
 return completed() and envelope

func letter_car():
 if not completed() or envelope:return -1
 var seat=verdicts[order.find(0)]
 if seat==3:return -1
 return 29 if seat==1 and sick!=0 else 16

func deliver():
 envelope=true
 save()
 g.voice.say("letter20")
 g.announce("Письмо Кристины    /    «Дим, помнишь наш маяк? Если столовая закроется, ищи меня в старом доме связи».    [J]",8.)

func seat_passengers(room):
 if not completed() or room.has_node("Passengers"):return
 var group=preload("res://Counter.gd").new()
 group.name="Passengers"
 room.add_child(group)
 group.game=g
 group.car=group
 var seat=0
 for i in 3:
  if verdicts[i]!=1 or order[i]==sick:continue
  var person=preload("res://Arrival.gd").new()
  person.arrive(group,order[i])
  person.sit_down(seat)
  seat+=1

func talk_on_board(id):
 if id==0 and letter_car()==29:
  deliver()
 else:
  g.announce(NAMES[id]+"    /    "+ANSWERS[id],6.)
  g.voice.say("ask"+str(id))

func valid(data):
 if typeof(data)!=TYPE_DICTIONARY or data.get("schema")!=1:return false
 for k in ["order","peaks","verdicts"]:
  if typeof(data.get(k))!=TYPE_ARRAY:return false
 for k in ["car","sips","talk","blanket","sick","incident","heard","frequency","minutes"]:
  if typeof(data.get(k)) not in [TYPE_FLOAT,TYPE_INT]:return false
 for k in ["sweet","letter","repaired","power","stopped","asked","cold","tea","envelope","escaped"]:
  if typeof(data.get(k))!=TYPE_BOOL:return false
 if data.order.size()!=3 or data.peaks.size()!=2 or data.verdicts.size()>3:return false
 # Godot parses all JSON numbers as floats. Normalise before Array.has.
 for k in ["sick","incident","heard","blanket","car","sips","talk"]:
  if int(data[k])!=data[k]:return false
  data[k]=int(data[k])
 for seq in [data.order,data.verdicts]:
  for i in seq.size():
   if typeof(seq[i]) not in [TYPE_FLOAT,TYPE_INT] or seq[i]!=int(seq[i]):return false
   seq[i]=int(seq[i])
 for i in 3:
  if not i in data.order:return false
 for p in data.peaks:
  if typeof(p) not in [TYPE_FLOAT,TYPE_INT] or p<500 or p>750:return false
 if absf(data.peaks[0]-data.peaks[1])<30:return false
 for v in data.verdicts:
  if not v in [1,2,3]:return false
 if data.verdicts.count(1)>2 or data.verdicts.count(2)>1 or (2 in data.verdicts and data.blanket!=16):return false
 if data.escaped and data.verdicts.size()!=3:return false
 var asked=data.get("asked_outside",0)
 if typeof(asked) not in [TYPE_FLOAT,TYPE_INT] or int(asked)!=asked or asked<0 or asked>7:return false
 for key in ["visited","receipt"]:
  if typeof(data.get(key,false))!=TYPE_BOOL:return false
 if data.verdicts.size()==3 and not data.escaped and (not data.stopped or data.car!=30):return false
 return data.car>=0 and data.car<=30 and data.sips>=0 and data.sips<=3 and data.talk>=0 and data.sick in [0,1,2] and data.incident in [0,1,2] and data.heard in [0,1,2,3] and data.blanket in [-1,17,16,27]

func read():
 for path in [SLOT,SLOT+".old"]:
  if FileAccess.file_exists(path):
   var data=JSON.parse_string(FileAccess.get_file_as_string(path))
   if valid(data):return data
 return {}

func save():
 if not enabled or not writing or g.tunnel>0:return
 var data={"elapsed":g.weather.elapsed,"shift":g.roster.snapshot(),"schema":1,"car":g.car,"sips":g.sips,"talk":g.talk_index,"blanket":g.blanket,
  "letter":g.got_letter,"tea":g.tea,"power":g.power,"repaired":g.repaired,"sweet":g.sweet,
  "minutes":g.passage.station_seconds,"order":order,"sick":sick,"incident":incident,
  "peaks":peaks,"heard":heard,"verdicts":verdicts,"frequency":frequency,"stopped":stopped,
  "asked":questioned,"cold":cooled,"envelope":envelope,"escaped":escaped,"visited":visited,"receipt":receipt,"asked_outside":asked_outside}
 var file=FileAccess.open(SLOT+".next",FileAccess.WRITE)
 saved_for=2.
 save_error=true
 if file==null:return
 file.store_string(JSON.stringify(data))
 file.flush()
 var ok=file.get_error()==OK
 file.close()
 if not ok:return
 if FileAccess.file_exists(SLOT) and valid(JSON.parse_string(FileAccess.get_file_as_string(SLOT))):
  if DirAccess.rename_absolute(SLOT,SLOT+".old")!=OK:return
 save_error=DirAccess.rename_absolute(SLOT+".next",SLOT)!=OK

func restore(data):
 if not valid(data):return
 enabled=true
 writing=true
 order=data.order.map(func(i):return int(i))
 verdicts=data.verdicts.map(func(i):return int(i))
 peaks=data.peaks
 sick=int(data.sick)
 heard=int(data.heard)
 incident=int(data.incident)
 frequency=clampf(data.frequency,500.,750.)
 questioned=data.asked
 envelope=data.envelope
 cooled=data.cold
 stopped=data.stopped
 escaped=data.escaped
 visited=data.get("visited",false)
 receipt=data.get("receipt",false)
 asked_outside=int(data.get("asked_outside",0))
 g.got_letter=data.letter
 g.sweet=data.sweet
 g.sips=int(data.sips)
 g.blanket=int(data.blanket)
 g.talk_index=int(data.talk)
 g.repaired=data.repaired
 g.power=data.power
 g.tea=data.tea
 var epoch=data.get("elapsed",0.)
 if (epoch is int or epoch is float) and is_finite(epoch):
  g.weather.elapsed=clampf(epoch,0.,10000000.)
  g.weather.sample_light()
 g.roster.restore(data.get("shift",[]))
 g.passage.station_seconds=data.minutes
 g.car=int(data.car)
 g.stream_rooms()
 g.update_all()
 g.player.position=Vector3(0,.04,g.watch.center(g.car)+(3.54 if g.car==15 else -3.4 if g.car in [14,30] else .03))
 g.yaw=-.88 if g.car in [14,30] else PI if g.power and heard!=3 and incident else 0.
 if not g.power:g.yaw=0. if g.car<25 else PI
 g.pitch=-.13
 if incident:
  g.result="Бронештора закрыта вовремя." if incident==1 else "Резервная заслонка выдержала удар."
 elif g.car==15:
  if g.talk_index>=5 and g.power:g.breach.pending=5.
  else:
   g.seat()
   g.sitmix=1.
 g.amb.volume_db=-80 if stopped else g.vol
 ui.show_mode("")
 g.announce("Рейс продолжен    •    J   записи Димы",3.)
 if completed():open_report()
 elif verdicts.size()==3:begin_escape()

func preview_stop():
 # Isolated from the story slot. Starts on the inside of the actual exit.
 begin(false)
 incident=1
 heard=3
 g.talk_index=5
 g.car=30
 g.stream_rooms()
 g.player.position=Vector3(.02,.04,g.watch.center(30)+7.53*g.watch.RATIO)
 g.yaw=-PI*.5
 g.pitch=-.078
 arrive()
 g.announce("Прогулка без сохранения    •    E   выйти    •    F6   время    •    F7   погода",6.)

func arrive():
 if stopped or escaped:return
 stopped=true
 g.passage.station_seconds=0.
 g.amb.volume_db=-80
 pending_call=0.
 start_sound(ambience,"stop30")
 g.announce("Карымская    /    Боковая дверь у перехода из №29. До отправления можно выйти.",6.)
 save()

func leave_train():
 if escaped:
  g.announce("Поезд уже отошёл от Карымской.")
  return
 if not incident or heard!=3:
  g.announce("На ходу дверь заблокирована. Сначала прими обе передачи в столовой №14.")
  return
 arrive()
 g.voice.stop()
 saved_torch=g.torch.visible
 g.torch.hide()
 ui.hide()
 mode="walk"
 var first_visit=not visited
 visited=true
 if not g.yard:g.toggle_yard()
 else:g.yard.show_yard(true)
 g.amb.volume_db=-80
 platform=preload("res://Platform.gd").new()
 g.yard.add_child(platform)
 platform.open(self)
 if first_visit:g.voice.say("station21")
 save()

func board_train():
 platform.close()
 platform.queue_free()
 platform=null
 g.yard.show_yard(false)
 g.amb.volume_db=-80
 g.torch.visible=saved_torch
 g.pitch=-.07
 g.yaw=0.
 g.player.position=Vector3(0,.04,g.watch.center(30)+7.31*g.watch.RATIO)
 g.selected=""
 g.tip.text=""
 g.info.text=""
 g.announce("Вагон №30    /    Досмотр у стойки в конце вагона.",4.)
 mode=""
 ui.show_mode("")
 save()

func after_breach(ok):
 if not enabled or completed():return
 if not incident:incident=1 if ok else 2
 if not heard:pending_call=6.4
 save()

func route_to(car,z=0.,side=0):
 var dz=g.watch.center(car)+z*g.watch.RATIO-g.player.position.z
 var m=ceili(absf(dz))
 if m<2:
  if side and absf(cos(g.yaw))>.5:
   return ("Справа" if side*cos(g.yaw)>0 else "Слева")+"    •    наведи точку и нажми E"
  if side*sin(g.yaw)>.5:return "За спиной    •    развернись и нажми E"
  return "На месте    •    наведи точку и нажми E"
 var target=-1. if dz<0. else 1.
 var facing=-cos(g.yaw)*target
 var direction="Вперёд" if facing>.5 else "Развернись" if facing<-.5 else "Налево" if -sin(g.yaw)*target>0. else "Направо"
 return "%s   •   %d м   •   %s"%[direction,m,"к хвосту" if dz<0. else "к голове"]

func objective():
 if g.tunnel>0:return ["НА КРЫШЕ","Закрой штору у двери в №16",route_to(15,-9.)]
 if not g.power:return ["АВАРИЙНОЕ ПИТАНИЕ","№25    Верни свет у щита   •   F фонарь",route_to(25,7.5,1)]
 if letter_car()==29:return ["КОНВЕРТ","№29    Спроси Марка про сахар",route_to(29,1.5,-1)]
 if letter_car()==16:return ["КОНВЕРТ","№16    Забери у Анны письмо Марка",route_to(16,4.5,-1)]
 if completed():return ["КАРЫМСКАЯ","Рейс продолжается","J   итоги     •     Tab   меню"]
 if not incident:
  if g.talk_index<5:
   return ["01   /   ДВЕ ЛОЖКИ","Поговорить с Санькой в №15", "Наведи взгляд на Саньку и нажми E" if g.seated else route_to(15,1.96)]
  return ["01   /   ДВЕ ЛОЖКИ","Вернись в середину №15 до тоннеля" if g.car!=15 or g.player.position.z< -6.9 else "Слушай, что происходит на крыше",route_to(15,1.5)]
 if heard!=3:return ["02   /   ЭФИР     •     %d / 2"%heard_count(),"№14    Настрой приёмник в столовой",route_to(14,STATION_Z,1)]
 if g.blanket==17 and g.car<=17 and (g.car<17 or g.player.position.z>g.watch.center(17)-.56):
  return ["03   /   ПО ПУТИ В №30","№17    Синий плед для Анны на нижней полке",route_to(17,1.5,-1)]
 if g.blanket==-1 and g.car<=17:
  return ["03   /   ПО ПУТИ В №30","№16    Передай плед Анне в лазарете",route_to(16,4.5,-1)]
 if stopped and g.car==30 and not visited and g.player.position.z> -265.:
  return ["04   /   КАРЫМСКАЯ     •     СТОЯНКА","Выйди на перрон или иди к стойке",route_to(30,7.53,1)]
 return ["04   /   КАРЫМСКАЯ","№30    Проверь людей у стойки",route_to(30,STATION_Z,1)]

func journal():
 if completed():
  open_report()
  return
 var a=objective()
 var notes=a[1]+"\n"+a[2]+"\n\n"
 if incident:
  notes+="Радио в №14. Из столовой иди к хвосту, в №30.\n"
  if heard&1:notes+="На перроне трое. У заражённого на холоде светятся трещины.\n"
  if heard&2:notes+="Кристина передала конверт. Спроси про сахар. Ответ — две ложки.\n"
  notes+="Плед передан. Готово место в изоляторе." if g.blanket==16 else "Плед в сумке. Отнеси Анне в №16." if g.blanket==-1 else "Синий плед в №17 нужен Анне в №16 для изолятора."
 else:notes+="Санька за чайным столом. Он видел письмо Кристины.\n"+g.passage.journal()
 if receipt:notes+="\nКасса №2. На квитанции Кристины нарисован маяк."
 g.notebook.display(g,a[0],notes)

func heard_count():
 return int((heard&1)!=0)+int((heard&2)!=0)

func hint():
 if g.selected=="platform":return "Выйти на перрон Карымской" if not escaped and heard==3 else "Дверь заблокирована"
 if g.selected=="receiver":return "Настроить приёмник" if heard!=3 else "Открыть записи Димы"
 if g.selected=="intake":return "Итоги остановки" if completed() else "Открыть пост приёма"
 return ""

func start_sound(player,id):
 player.stop()
 player.stream=g.voice.clip(id)
 player.volume_db=g.vol+3.
 if DisplayServer.get_name()!="headless":player.play()

func use(id):
 if id=="platform":
  leave_train()
  return
 if id=="intake" and completed():
  open_report()
  return
 if not g.power:
  g.announce("Нет питания. Сначала к щиту в №25.")
  return
 if not incident:
  g.announce("Пока тихо. Санька ждёт меня у чайного стола в №15.")
  return
 if id=="intake" and heard!=3:
  g.announce("Нужна сводка из Карымской. Приёмник в столовой №14.")
  return
 if id=="receiver" and heard==3:
  journal()
  return
 mode="radio" if id=="receiver" else "post"
 station=g.loaded[g.car].get_node("Receiver" if mode=="radio" else "Checkpoint")
 station.camera.make_current()
 saved_torch=g.torch.visible
 g.torch.hide()
 g.hud.hide()
 g.voice.stop()
 notice=""
 notice_time=0.
 playing=0.
 pending_call=0.
 ui.show_mode(mode)
 ui.show()
 if mode=="radio":
  pressed_left=false
  pressed_right=false
  adjustment=0.
  if DisplayServer.get_name()!="headless":noise.play()
  advance_radio(0.)
 else:
  arrive()
  if verdicts.is_empty() and not questioned and not cooled:
   g.voice.say("platform30")
   message("Орлов    /    Карымская. Дежурный, проверь всех троих. Только после этого отправляемся.",6.)
   save()
  next_visitor()

func message(text,seconds):
 notice=text
 notice_time=seconds

func leave():
 if mode=="post":
  station.shutter(1.)
  station.blue.light_energy=0.
  if is_instance_valid(station.visitor):station.visitor.hide()
 if mode!="report":g.torch.visible=saved_torch
 g.cam.make_current()
 g.hud.visible=g.ui_on
 g.info.text=""
 g.timer=0.
 g.voice.stop()
 noise.stop()
 mode=""
 station=null
 ui.show_mode("")
 if not completed():save()

func open_report():
 mode="report"
 g.hud.hide()
 ui.show()
 ui.show_mode(mode)
 ui.outcome()
 report_delay=0.

func set_frequency(delta):
 if playing>0. or heard==3:return
 frequency=clampf(frequency+delta,500.,750.)

func advance_radio(dt):
 var rate=float(pressed_right)-float(pressed_left)
 if rate!=0.:
  adjustment+=dt
  if adjustment>.16:set_frequency(rate*dt*42.)
 else:adjustment=0.
 var i=nearest()
 var delta=absf(frequency-peaks[i])
 var strength=1.-smoothstep(0.,54.,delta)
 var locked=delta<=3.5
 station.radio_pose(frequency,strength,heard)
 noise.volume_db=-80.0 if g.vol<-50 or heard==3 else -38.0 if playing>0. else -14.-strength*17.
 var msg="Вращай ручку. Чем ближе передатчик, тем сильнее сигнал."
 if locked:msg="Передача уже записана. Найди второй сигнал." if heard&(1<<i) else "Сигнал чистый. Нажми E, чтобы записать передачу."
 elif heard!=0:msg="Ищи второй голос "+("справа по шкале." if heard==1 else "слева по шкале.")
 if heard==3:msg="Карымская ждёт. Вагон №30 находится в хвосте.\nПо пути можно отнести синий плед из №17 в лазарет №16."
 ui.tune(frequency,strength,heard_count(),notice if notice_time>0. else msg,locked,playing>0.)

func nearest():
 return 0 if absf(frequency-peaks[0])<absf(frequency-peaks[1]) else 1

func receive():
 if playing>0.:return
 if heard==3:
  leave()
  if g.blanket==17:
   g.voice.say("berth")
   g.announce("Анна   /   Дим, принеси синий плед из №17. Тогда я согрею изолятор.",6.)
  return
 var i=nearest()
 if absf(frequency-peaks[i])>3.5:
  message("Помехи. Настройся точнее, пока шкала не станет зелёной.",1.4)
  return
 frequency=peaks[i]
 heard|=1<<i
 g.voice.say("air"+str(i))
 playing=g.voice.stream.get_length()/g.voice.pitch_scale
 message(CALLS[i],playing)
 if heard==3:g.passage.station_seconds=minf(g.passage.station_seconds,150.)
 save()

func next_visitor():
 if asked_outside&(1<<order[verdicts.size()]):questioned=true
 chosen=0
 cold_hold=false
 ice=1. if cooled else 0.
 station.admit(order[verdicts.size()])
 station.shutter(0.)
 advance_post(0.)

func advance_post(dt):
 if transition>0.:
  transition=maxf(transition-dt,0.)
  station.shutter(1.-smoothstep(.27,.75,transition))
  if transition==0.:
   if verdicts.size()==3:
    leave()
    begin_escape()
   else:next_visitor()
  return
 if not cooled:
  ice=move_toward(ice,1. if cold_hold else 0.,dt*(.53 if cold_hold else .92))
  if ice>=1.:
   cooled=true
   start_sound(click,"relay")
   save()
 var id=order[verdicts.size()]
 station.cold(dt,ice,sick==id,playing>0.)
 ui.inspection(id,questioned,ice,chosen,notice if notice_time>0. else "",playing>0.)

func pick(value):
 if value==1 and verdicts.count(1)>=2:
  chosen=0
  message("Оба места в вагоне заняты.",3.)
  return
 if value==2 and (g.blanket!=16 or 2 in verdicts):
  chosen=0
  message("Изолятор уже занят." if 2 in verdicts else "Нужен синий плед из №17. Отнеси его Анне в №16. Esc    отойти.",5.)
  return
 chosen=value
 start_sound(click,"relay")
 if not cooled:message("Проба не завершена. Можно проверить пассажира или подтвердить на свой риск.",3.5)
 elif value==1 and sick==order[verdicts.size()]:message("Есть свечение! Подтвердить допуск в общий вагон?",4.)
 else:message(["","Пустить в общий вагон?","Занять единственное место в изоляторе?","Оставить на перроне? Отправление без этого пассажира."][chosen],4.)

func decide():
 if not chosen:return
 if order[verdicts.size()]==0 and questioned and chosen!=3:envelope=true
 verdicts.append(chosen)
 transition=.76
 chosen=0
 questioned=false
 cooled=false
 playing=0.
 notice_time=0.
 g.voice.stop()
 start_sound(click,"relay")
 save()

func begin_escape():
 mode="gate"
 g.hud.hide()
 ui.hide()
 escape_view=preload("res://Karymskaya.gd").new()
 add_child(escape_view)
 escape_view.build(self)

func depart():
 escaped=true
 stopped=false
 g.cam.make_current()
 escape_view.queue_free()
 escape_view=null
 if infected_inside():
  g.power=false
  g.tea=false
  g.repaired=false
 g.update_all()
 g.amb.volume_db=g.vol
 save()
 open_report()
 g.voice.say("arrive0" if infected_inside() else "arrive1")
 if got_mail():report_delay=maxf(4.4,g.voice.stream.get_length()+.4)

func command(e):
 if mode=="walk":
  platform.command(e)
  return true
 if mode=="":return false
 if mode=="gate":
  if e is InputEventKey and not e.echo:escape_view.input_key(e.physical_keycode,e.pressed)
  return true
 if e is InputEventMouseButton and e.pressed and mode=="radio":
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:set_frequency(2.)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:set_frequency(-2.)
  if e.button_index==MOUSE_BUTTON_LEFT:receive()
 if not e is InputEventKey or e.echo:return true
 var k=e.physical_keycode
 if mode=="radio":
  if k in [KEY_A,KEY_LEFT]:pressed_left=e.pressed
  if k in [KEY_D,KEY_RIGHT]:pressed_right=e.pressed
  if e.pressed and k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
   adjustment=0.
   set_frequency(-1. if k in [KEY_A,KEY_LEFT] else 1.)
 if not e.pressed:
  if k==KEY_SPACE:cold_hold=false
  return true
 if k==KEY_V:
  g.switch_audio()
  return true
 if transition>0.:return true
 if mode=="report":
  if k in [KEY_ENTER,KEY_ESCAPE,KEY_J]:
   report_delay=0.
   leave()
  elif k==KEY_M:g.main_menu()
 elif k==KEY_ESCAPE:
  if mode=="post" and chosen:
   chosen=0
   notice_time=0.
  else:leave()
 elif mode=="radio":
  if k in [KEY_E,KEY_ENTER]:receive()
 elif mode=="post":
  match k:
   KEY_E:
    var id=order[verdicts.size()]
    g.voice.say("ask"+str(id))
    playing=g.voice.stream.get_length()/g.voice.pitch_scale
    questioned=true
    notice_time=0.
    save()
   KEY_SPACE:
    if not cooled and not cold_hold:
     cold_hold=true
     start_sound(click,"vent")
   KEY_1,KEY_2,KEY_3:pick(k-KEY_1+1)
   KEY_ENTER,KEY_KP_ENTER:decide()
 return true

func advance(dt):
 if not enabled:return
 if mode=="walk":
  platform.advance(dt)
  return
 if mode=="" and g.car==30 and incident and heard==3 and not stopped and not escaped:arrive()
 if mode=="gate":
  escape_view.advance(dt)
  return
 ui.visible=g.running and not (g.yard and g.yard.active) and (mode!="" or g.ui_on)
 if not g.running or g.yard and g.yard.active:return
 notice_time=maxf(0.,notice_time-dt)
 playing=maxf(0.,playing-dt)
 if mode=="radio":advance_radio(dt)
 elif mode=="post":advance_post(dt)
 elif mode=="report":
  if report_delay>0.:
   report_delay=maxf(0.,report_delay-dt)
   if report_delay==0.:g.voice.say("letter20")
 else:
  if pending_call>0. and g.power:
   pending_call=maxf(0.,pending_call-dt)
   if pending_call==0.:
    g.voice.say("air2")
    g.announce("Орлов   /   В столовой на столе приёмник. Поймай оба сигнала, пока мы в зоне связи.",6.)
  if not incident and g.car==15 and g.power and g.talk_index>=5 and g.tunnel<=0 and g.breach.pending<=0 and g.player.position.z> -6.9:
   g.breach.pending=4.
  saved_for=maxf(0.,saved_for-dt)
  ui.guide("Не удалось сохранить" if save_error else "◆    Сохранено" if saved_for>0. else "")

func halt():
 if is_instance_valid(platform):platform.silence()
 for sound in [noise,click,ambience]:
  sound.stop()
  sound.stream=null
