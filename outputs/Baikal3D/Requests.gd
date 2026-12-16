extends RefCounted

# Optional errands use the same world interactions as the rest of the train.
var w
var g
var story
var radio=0
var clinic=false
var ledger=-1
var repair=-1
func on_duty():
 return radio==3 and ledger==3

var quiet=0.
var gossip={}
var focus=0
var pin
var pinned_room
var pinned_action=""
var point=Vector3.ZERO
var prompt_line=""
var title=""
var speaker_time=0.
var speaker=""
var call_in=23.
var neighbor=0
var parcel_car=0
var parcel=null
var helper_state=0
var helped=0
var voice_id=0
const NEEDS=[
 ["Марат","инсулин","У меня руки дрожат. В соседнем вагоне остался мой красный саквояж.","От Читы до самой стрелки я бежал за поездом. Не думал, что кто-то откроет."],
 ["Соня","бинты","У проводника кровь на рукаве. Бинты в красной сумке у двери.","Он вытащил меня с перрона. Три раза возвращался за людьми."],
 ["Лев","запасной фильтр","У сына свистит маска. Найди запасной фильтр в красной сумке.","Он уснул. Впервые с тех пор, как у тоннеля погасли фонари."]]


func setup(watch):
 w=watch
 story=w.story
 g=w.game
 pin=Label.new()
 w.status.get_parent().add_child(pin)
 pin.text="◇"
 pin.size=Vector2(38,38)
 pin.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 pin.add_theme_font_size_override("font_size",25)
 pin.add_theme_color_override("font_color",Color("ffcf71"))
 pin.add_theme_constant_override("outline_size",5)
 pin.hide()

func receiver_guidance():
 if w.wave.done:
  if story.data.phase=="live":return "Нина на связи"
  if story.data.phase!="":return "Посмотреть итог эфира в журнале"
  return "Вызвать Нину"
 if radio==0:return "Сначала поговори с Санькой в №15"
 if radio==1:return "Настроить две частоты"
 return "Обе записи в журнале (J, затем ← и →)"

func blanket_guidance():
 if g.blanket==story.WARD:
  return "Плед у Анны; вентиляция работает" if clinic else "Плед у Анны. Запусти вентиляцию у телефона в №16"
 if g.blanket==-1:
  return "Отнеси плед Анне в №16. Вентиляция уже работает" if clinic else "Отнеси плед Анне в №16 и запусти вентиляцию"
 return "Вентиляция работает. Забери синий плед в №17" if clinic else "Забери синий плед с нижней полки в №17"

func tasks():
 if w.mission==5:
  return [[8,w.exit_car(),"exit","Авария","К выходу №00 или №15"]]
 var cards=[]
 if w.wave.done and story.data.phase=="":cards.append([9,story.RADIO,"receiver","Одна минута на двоих","Ответь Нине по рации: Y. Возвращаться не нужно" if story.portable else "Выйди на связь с Ниной у окна в №14"])
 if w.tail>=15 and radio<3:
  if radio==1:cards.append([0,story.RADIO,"receiver","Голос в эфире","У окна настрой обе частоты, в любом порядке"])
  else:
   var step="Поговори с Санькой у стола" if radio==0 else "Вернись к Саньке с обеими записями"
   if story.data.question=="reaction":step="Ответь Саньке: Z или X"
   cards.append([0,story.TEA,"sanka","Две ложки" if radio==0 else "Голос в эфире",step])
 if radio<3:return cards
 if ledger<0:return [[2,story.COMMAND,"orlov","Приказ капитана","Расскажи Орлову о письме Кристины"]]
 if ledger==0:return [[2,story.COMMAND,"route","Курс на восток","Карта на столе: принять дежурство" if story.data.flags.has("briefed") else "Дослушай Орлова. Затем открой карту на его столе"]]
 if not clinic or g.blanket!=story.WARD:
  cards.append([1,story.LINEN,"blanket","Лазарет",blanket_guidance()] if g.blanket==story.LINEN else [1,story.WARD,"doctor","Лазарет",blanket_guidance()])
 if w.mission==4 and not gossip.has("survivors"):
  cards.append([7,story.WARD,"doctor","Пятеро","Передай Анне просьбу Орлова"])
 if repair!=2:
  if repair==0:cards.append([3,-1,"","Резерв","Пока всё тихо, помоги Анне или пассажирам   •   Q"])
  else:cards.append([3,story.CAB,"driver","Резерв","Поговори с Михалычем" if repair<0 else "Доложи о починке"])
 if helper_state>=2:cards.append([6,parcel_car if helper_state==2 else neighbor,"parcel" if helper_state==2 else "help",NEEDS[voice_id][0],"Забери "+NEEDS[voice_id][1]+" из сумки" if helper_state==2 else "Вернись к пассажиру у двери"])
 return cards

func cycle():
 var list=tasks()
 if list.is_empty():return
 for i in list.size():
  if list[i][0]==focus:
   focus=list[(i+1)%list.size()][0]
   return
 focus=list[0][0]

func locate(act,n):
 if act=="exit":return w.exit_point(n)
 if act=="parcel":return Vector3(-1.09,.35,w.center(n)+5.24)
 if act=="help" and story.data.request_slot>=0:return w.wave.passenger(n,story.data.request_slot)+Vector3.UP*1.52
 if not g.loaded.has(n):return Vector3(0,1.3,w.center(n))
 var room=g.loaded[n]
 if not is_instance_valid(pinned_room) or room!=pinned_room or pinned_action!=act:
  pinned_room=room
  pinned_action=act
  point=Vector3(0,1.3,w.center(n))
  for obj in room.find_children("*","StaticBody3D",true,false):
   if obj.get_meta("act","")!=act:continue
   point=obj.global_position
   if act!="doctor" or point.y>1.:break
 return point

func track(dt):
 pin.hide()
 speaker_time=maxf(0.,speaker_time-dt)
 if not w.active or w.outside() or not g.running:return
 if w.wave.busy() and w.threats.is_empty():
  title="К ХВОСТУ    /    №30"
  prompt_line="Резерв в №24, 27, 29 и 30   •   F8 мерцание"
  return
 if w.threats.size():
  var nearest=w.threats[0]
  for t in w.threats:
   if absf(t.z-g.player.position.z)<absf(nearest.z-g.player.position.z):nearest=t
  title="ТРЕВОГА   /   №%02d"%nearest.n
  var enemy=Vector3(nearest.x,1.35,nearest.z)
  var rel=g.cam.to_local(enemy)
  var side="за спиной" if rel.z>.1 else ("справа" if rel.x>0 else "слева") if absf(rel.x)>absf(rel.z)*.62 else "впереди"
  prompt_line="Устрани угрозу   ·   %s   ·   %d м   ·   ЛКМ"%[side,ceili(g.cam.global_position.distance_to(enemy))]
  return
 var list=tasks()
 var card=[4,-1,"","В пути   /   "+w.next_stop(),"Помогай пассажирам и ищи припасы"]
 if list.size():
  card=list.front()
  for c in list:
   if c[0]==focus:card=c
  focus=card[0]
 if w.wave.done and story.data.phase=="live":
  title="КАРЫМСКАЯ    /    НИНА НА СВЯЗИ"
  prompt_line="" if story.data.question=="air" else "Дослушай Нину и Марка"
  return
 # A short portable radio callback takes visual priority over a bookmarked errand.
 # Keep the existing saved focus and Q behavior for when the live window closes.
 if story.portable and story.data.phase=="" and list.size() and list.front()[0]==9:
  title="КАРЫМСКАЯ    /    ВЫЗОВ НИНЫ"
  prompt_line=list.front()[4]
  return
 if w.jobs.size():
  var j=w.jobs[0]
  for other in w.jobs:
   if abs(other.n-g.car)<abs(j.n-g.car):j=other
  card=[5,j.n,"fault",w.TASKS[j.kind],"Выйди к щиту   ·   B / F2" if j.kind>=3 else "Проверь узел под красной лампой"]
  if j.kind>=3:
   title="СНАРУЖИ    /    №%02d"%j.n
   prompt_line=card[4]
   return
 var n=card[1]
 title=card[3].to_upper()+("   /   №%02d"%n if n>=0 else "")+("     ·     Q   другая цель" if list.size()>1 and card[0]!=5 else "")
 prompt_line=card[4]
 if card[0]==9 and story.portable:return
 if n<0:return
 var pos=locate(card[2],n)
 if card[2]=="fault":pos=Vector3(0,2.,w.center(n))
 var offset=pos-g.cam.global_position
 var meters=ceili(offset.length())
 var local=g.cam.to_local(pos)
 var turn="развернись" if local.z>0 else ("правее" if local.x>0 else "левее") if absf(local.x)>absf(local.z)*.62 else "вперёд"
 if n!=g.car:
  prompt_line+="   ·   %s, %d м   ·   %s"%[("к голове" if n<g.car else "к хвосту"),meters,turn]
  if g.seated:prompt_line="Пробел   встать   ·   "+card[4]
  return
 if card[2]=="exit" and w.at_exit():prompt_line="E   выйти с бригадой"
 elif card[2]=="sanka" and absf(g.player.position.z-1.96*w.RATIO)<2.35:
  if story.data.question=="reaction":prompt_line="Z / X   ответить Саньке"
  elif g.selected=="sanka":prompt_line="E   поговорить с Санькой"+("" if g.seated else "   •   Пробел   сесть")
  else:prompt_line="Посмотри на Саньку у стола и нажми E"
 elif card[0]==6 and in_reach():prompt_line="C   "+card[4]
 elif card[2]=="route" and not story.data.flags.has("briefed"):prompt_line=card[4]
 elif g.selected==card[2] or (card[2]=="fault" and w.near_job()!=null):prompt_line="E    "+card[4]
 else:prompt_line+="   ·   %s, %d м"%[turn,meters]
 if local.z<-.2 and g.ui_on and g.selected!=card[2] and not g.seated:
  var p=g.cam.unproject_position(pos)
  if p.x>32 and p.x<1408 and p.y>165 and p.y<705:
   pin.position=p-Vector2(19,40)
   pin.show()

func prompt(id):
 if id=="platform" and w.station.phase!="":return "Выйти на перрон" if w.station.phase=="ready" else "Дождаться остановки"
 if id=="orlov":
  if story.data.question=="reaction":return "Завершить разговор с Санькой в №15"
  if radio==3 and ledger<0:return "Рассказать Орлову о письме Кристины"
  return "Поговорить с капитаном Орловым"
 if id=="route":
  if radio==3 and ledger==0:
   return "Изучить карту и принять дежурство" if story.data.flags.has("briefed") else "Карта откроется после инструктажа"
  return "Изучить карту на столе"
 if id=="receiver":return receiver_guidance()
 if id=="platform":return "Проверить наружный выход"
 return "Открыть журнал рейса"

func say(text):
 quiet=7.
 speaker_time=5.
 speaker=text.get_slice(" ",0)
 g.announce(text,9.)

func journal():
 var rows=["АС–001    /    ПУТЕВОЙ ЖУРНАЛ","Чита   —   Карымская    •    Дежурная смена",""]
 rows.append_array(story.notes())
 var tea_step=["Поговорить у стола в №15","Настроить обе частоты в №14, в любом порядке","Вернуться с обеими записями в №15","Запись опознана"][radio]
 if story.data.question=="reaction":tea_step="Вернись в №15 и ответь Саньке: Z или X"
 rows.append("Санька    /    "+tea_step)
 if radio==3:
  var order="Рассказать о письме Орлову в №13" if ledger<0 else "Дежурство принято   •   M   карта"
  if ledger==0:order="E на карте: принять дежурство" if story.data.flags.has("briefed") else "Дослушать инструктаж в №13; потом открыть карту"
  rows.append("Орлов    /    "+order)
 if not on_duty():
  rows.append("\nДежурство начнётся после инструктажа у капитана.\n\nJ   закрыть")
  g.pause_page("\n".join(rows))
  return
 rows.append("Анна    /    "+blanket_guidance())
 if w.mission==5:rows.append("АВАРИЯ    /    Иди к выходу №00 или №15 и нажми E.")
 if w.mission in [3,4]:rows.append("Вылазка   /   Пятеро вернулись. Паша пропал у насыпи." if gossip.has("survivors") else "Вылазка   /   Доложи Анне в №16 о группе")
 rows.append("Михалыч    /    "+("Кабина №00" if repair<0 else "Резерв подключён" if repair==2 else "Доложить в №00" if repair==1 else "Устранить любую неисправность"))
 if helper_state>=2:rows.append(NEEDS[voice_id][0]+"   /   "+("Красная сумка в №%02d"%parcel_car if helper_state==2 else "Припасы при тебе. Вернись в №%02d"%neighbor))
 elif helped>0:rows.append("Красная сумка    /    Припасы переданы")
 rows.append("\nJ    закрыть     •     F1    управление в рейсе")
 g.pause_page("\n".join(rows))

func use(id):
 if story.data.phase in ["live","answer","list","sign"]:return id!="door"
 if story.occupied() and id not in ["panel","door"]:return true
 if story.data.question=="reaction" and id=="orlov":
  w.tell("Закончи разговор с Санькой в №15.")
  return true
 if not on_duty() and id in ["doctor","blanket","driver","panel"]:
  say("Сначала разберись с сообщением из эфира и получи приказ капитана.")
  return true
 match id:
  "sanka":
   if w.wave.done:
    if story.data.outcome=="":story.once("tape",["S11_10" if story.data.reaction=="blame" else "S11_11"]+story.seq(11,12,14),story.TEA,3,"tape")
    else:story.once("again",["R03"],story.TEA)
   elif radio==0:
    focus=0
    radio=1
    story.once("tea",story.seq(2,1,6)+(story.seq(2,7,8) if g.cup else [])+story.seq(2,9,13),story.TEA,2)
    if w.Save.fetch()==null:w.checkpoint()
   elif radio==1:story.once("wait",["waiter"],story.TEA)
   elif radio==2:
    story.once("question",story.seq(4,1,4),story.TEA,4,"reaction")
   elif ledger<0:story.once("repeat",["S04_13"],story.TEA)
   else:story.once("sanka",["R03"],story.TEA)
  "receiver":
   if w.wave.done:story.connect_air()
   elif radio==1:w.console.open("radio")
   elif radio==0:w.tell("Сначала поговори с Санькой в №15.")
   else:story.once("replay",["S03_13"],story.RADIO)
  "doctor":
   if w.mission==4 and not gossip.has("survivors"):
    gossip["survivors"]=true
    w.health=mini(100,w.health+15)
    story.enqueue(["survivors"],story.WARD)
   if g.blanket==-1:
    g.blanket=story.WARD
    g.update_room(story.WARD)
    story.enqueue(story.seq(9,9,12),story.WARD)
   elif not story.data.flags.has("46"):story.once("clue",["S09_13"],story.WARD)
   elif clinic:story.once("doctor",["S09_14"],story.WARD)
   if not clinic:w.console.open("clinic")
  "orlov":
   if radio<3:story.once("manual",["manual"],story.COMMAND)
   elif ledger==3:captain_on_duty()
   elif ledger<0:
    focus=2
    ledger=0
    story.once("captain",story.seq(6,1,11)+["S06_14"],story.COMMAND,4,"briefed")
   else:story.once("map",["S06_14"],story.COMMAND)
  "route":
   if ledger==0 and story.data.flags.has("briefed"):
    ledger=3
    focus=3
    w.stock[2]+=3
    story.enqueue(story.seq(6,12,13),story.COMMAND,3)
   elif ledger==0:
    w.tell("Дослушай приказ Орлова    •    Enter   следующая реплика")
    return true
   w.chart.open(w.distance_run)
  "driver":
   if repair==1:
    repair=2
    story.enqueue(story.seq(11,7,9),story.CAB,3)
   elif repair==2:story.once("driver",["R05"],story.CAB)
   else:
    repair=0
    story.once("backup",["reserve"],story.CAB,3)
   story.once("baikal",story.seq(7,1,9),story.CAB)
  "kolya","semen":
   story.once("cards",story.seq(5,1,6),story.RADIO,2)
  "blanket":
   if g.blanket==17:story.once("linen",story.seq(9,1,3),story.LINEN)
   return false
  "letter":journal()
  "intake":journal()
  "platform":w.try_exit()
  _:return false
 return true

const DUTY_CAPTAIN_LINES={
 "orlov_req_nina_twospoons":"Нина ждёт ответа. Открой журнал, там последняя подсказка.",
 "orlov_req_blanket_find_main":"Анне нужна помощь. Возьми синий плед в семнадцатом и отнеси в лазарет в шестнадцатом.",
 "orlov_req_blanket_carry_main":"Плед у тебя. Отнеси Анне в лазарет в шестнадцатом, она запустит вентиляцию.",
 "orlov_req_driver_cab_twospoons":"Михалыч в кабине, в нулевом вагоне. Поговори с ним о резерве.",
 "orlov_req_route":"Маршрут принят. Держим курс на восток. Карта на столе.",
 "orlov7":"Дим, нужен свет. Щит в двадцать пятом.",
}

func outgoing_story_busy() -> bool:
 if story.current!="" or story.data.question!="":return true
 for item in story.data.queue:
  if item.where in [-1,g.car]:return true
 return false

func captain_on_duty():
 # Never interrupt an authored scene or turn conversation into the map.
 if outgoing_story_busy():return
 var cue="orlov_req_route"
 if w.wave.done and not story.data.arrived and story.data.outcome=="":
  cue="orlov_req_nina_twospoons"
 elif g.blanket==story.LINEN and not clinic:
  cue="orlov_req_blanket_find_main"
 elif g.blanket==-1:
  cue="orlov_req_blanket_carry_main"
 elif not g.power:
  cue="orlov7"
 elif repair in [-1,1]:
  cue="orlov_req_driver_cab_twospoons"
 var at=Vector3(-1.06,1.27,w.center(story.COMMAND)+.51*w.RATIO)
 if g.voice.has_method("say_at"):
  if g.voice.cue!=cue or float(g.voice.get("left"))<=.08:
   if g.has_method("speak_near"):g.speak_near(cue,"orlov",at)
   else:g.voice.say_at(cue,at)
 elif FileAccess.file_exists("res://audio/"+cue+".ogg"):
  g.voice.say(cue)
 var room=g.loaded.get(story.COMMAND)
 var actor=room.get_node_or_null("orlov") if is_instance_valid(room) else null
 if is_instance_valid(actor):actor.speaking=4.2
 say("Орлов   /   "+str(DUTY_CAPTAIN_LINES[cue]))

func completed(mode):
 if mode=="radio":
  if radio<2:radio=2
  w.tell("Оба сигнала записаны    /    J  журнал    •    К Саньке в №15")
 elif mode=="clinic":
  clinic=true
  w.health=mini(100,w.health+30)
  story.enqueue(["freshAir" if g.blanket==story.WARD else "S09_08"],story.WARD)

func in_reach():
 if w.jobs.size() or w.threats.size() or w.mission==5 or not helper_state or g.seated or w.outside():return false
 var pos=locate("parcel",parcel_car) if helper_state==2 else locate("help",neighbor)
 return Vector2(pos.x-g.player.position.x,pos.z-g.player.position.z).length()<2.1

func assist():
 if not in_reach():return
 var slot=story.data.request_slot
 if helper_state==1:
  helper_state=2
  focus=6
  story.enqueue([["S08_01","S08_02"],["S08_05"],["S08_09"]][voice_id],neighbor,2,"",slot)
 elif helper_state==2:
  if is_instance_valid(parcel):
   if not g.mechanism_motion.pick_parcel(g,parcel):parcel.queue_free()
   parcel=null
  helper_state=3
  focus=6
  w.sound("relay")
  story.enqueue(["S08_12"])
 else:
  story.enqueue([story.seq(8,3,4),story.seq(8,6,8 if story.alive(30,0) else 7),story.seq(8,10,11)][voice_id],neighbor,2,"",slot)
  helper_state=0
  helped+=1
  call_in=randf_range(70.,120.)
  w.health=mini(100,w.health+12)
  w.stock[1]+=3
  w.tell("За помощь    /    +3 патрона    •    Перевязка",4.)

func passengers(dt):
 if not on_duty() or w.mission in [3,5]:return
 if helper_state and (neighbor>w.tail or (parcel_car>w.tail and helper_state<3) or w.people.get(neighbor,0)<1):
  helper_state=0
  if is_instance_valid(parcel):parcel.queue_free()
  call_in=50.
 if helper_state==2 and g.loaded.has(parcel_car) and not is_instance_valid(parcel):
  parcel=Node3D.new()
  g.loaded[parcel_car].add_child(parcel)
  parcel.position=Vector3(-1.09,.18,5.24)
  g.mesh(parcel,Vector3.ZERO,Vector3(.38,.31,.52),g.paint("943729"))
  g.mesh(parcel,Vector3(0,.15,0),Vector3(.4,.046,.54),g.paint("69291e"))
  for side in [-1,1]:
   g.mesh(parcel,Vector3(0,.005,.17*side),Vector3(.416,.35,.04),g.paint("bc8e52"))
   g.mesh(parcel,Vector3(.197,0,0),Vector3(.021,.162 if side<0 else .046,.046 if side<0 else .162),g.paint("ffbb65"))
  var lamp=OmniLight3D.new()
  parcel.add_child(lamp)
  lamp.position=Vector3(.3,.34,0)
  lamp.omni_range=1.38
  lamp.light_energy=.72
  lamp.light_color=Color("f7b976")
 if w.jobs.size() or w.threats.size() or g.seated or w.outside():return
 if not helper_state and helped==0 and w.tail>1:
  call_in-=dt
  if call_in<=0 and g.timer<=0 and g.car>0 and w.people.get(g.car,0)>0:
   neighbor=g.car
   parcel_car=neighbor+1 if neighbor<w.tail else neighbor-1
   helper_state=1
   var available=[]
   for i in 3:
    var origin=[8,21,9][i]
    var seat=[0,0,1][i]
    if story.alive(origin,seat):available.append(i)
   if available.is_empty():
    helper_state=0
    return
   voice_id=available.pick_random()
   story.data.request_slot=w.wave.slots(neighbor).front()
   story.data.swap=[[neighbor,story.data.request_slot],[[8,0],[21,0],[9,1]][voice_id]]
   w.mood.nearby("step",locate("help",neighbor),1.,.84)
   story.enqueue(["askbag"+str(voice_id)],neighbor,1,"",story.data.request_slot)
