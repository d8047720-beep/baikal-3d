extends RefCounted

# Optional errands use the same world interactions as the rest of the train.
var w
var g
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

func tasks():
 if w.mission==5:
  return [[8,w.exit_car(),"exit","Авария","К выходу №00 или №15"]]
 var cards=[]
 if w.tail>=15 and radio<3:
  if radio==1:cards.append([0,14,"receiver","Голос в эфире","Настрой приёмник у окна"])
  else:cards.append([0,15,"sanka","Две ложки" if radio==0 else "Голос в эфире","Сядь с Санькой за стол" if radio==0 else "Расскажи Саньке о записи"])
 if radio<3:return cards
 if ledger<0:return [[2,13,"orlov","Приказ капитана","Передай Орлову слова Кристины"]]
 if ledger==0:return [[2,13,"route","Курс на восток","Открой карту на столе Орлова"]]
 if not clinic:
  cards.append([1,17,"blanket","Лазарет","Забери синий плед с нижней полки"] if g.blanket==17 else [1,16,"doctor","Лазарет","Позвони Анне и запусти вентиляцию"])
 if w.mission==4 and not gossip.has("survivors"):
  cards.append([7,16,"doctor","Пятеро","Передай Анне просьбу Орлова"])
 if repair!=2:
  if repair==0:cards.append([3,-1,"","Резерв","Пока всё тихо, помоги Анне или пассажирам   •   Q"])
  else:cards.append([3,13,"driver","Резерв","Вызови Михалыча по связи" if repair<0 else "Доложи о починке"])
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
 if act=="help":return Vector3(-1.25,1.52,w.center(n)-6.85*w.RATIO)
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
  prompt_line=("E   поговорить с Санькой" if g.selected=="sanka" else "Посмотри на Саньку и нажми E") if g.seated else "Пробел   сесть к Саньке"
 elif card[0]==6 and in_reach():prompt_line="C   "+card[4]
 elif g.selected==card[2] or (card[2]=="fault" and w.near_job()!=null):prompt_line="E    "+card[4]
 else:prompt_line+="   ·   %s, %d м"%[turn,meters]
 if local.z<-.2 and g.ui_on and g.selected!=card[2] and not g.seated:
  var p=g.cam.unproject_position(pos)
  if p.x>32 and p.x<1408 and p.y>165 and p.y<705:
   pin.position=p-Vector2(19,40)
   pin.show()

func prompt(id):
 if id=="receiver":return "Послушать эфир"
 if id=="platform":return "Проверить наружный выход"
 return "Открыть журнал рейса"

func say(text):
 quiet=7.
 speaker_time=5.
 speaker=text.get_slice(" ",0)
 g.announce(text,9.)

func journal():
 var rows=["АС–001    /    ПУТЕВОЙ ЖУРНАЛ","Чита   —   Карымская    •    Дежурная смена",""]
 rows.append("Санька    /    "+["Поговорить у стола в №15","Настроить приёмник в №14","Вернуться к Саньке в №15","Запись опознана"][radio])
 if radio==3:rows.append("Орлов    /    "+("Передать сообщение в №13" if ledger<0 else "Изучить карту на столе" if ledger==0 else "Маршрут принят   •   M   карта"))
 if not on_duty():
  rows.append("\nДежурство начнётся после инструктажа у капитана.\n\nJ   закрыть")
  g.pause_page("\n".join(rows))
  return
 rows.append("Анна    /    "+("Вентиляция работает" if clinic else "Передать плед в лазарет №16" if g.blanket==-1 else "Забрать синий плед в №17 для лазарета №16"))
 if w.mission==5:rows.append("АВАРИЯ    /    Иди к выходу №00 или №15 и нажми E.")
 if w.mission in [3,4]:rows.append("Вылазка   /   Пятеро вернулись. Паша пропал у насыпи." if gossip.has("survivors") else "Вылазка   /   Доложи Анне в №16 о группе")
 rows.append("Михалыч    /    "+("Связаться из №13" if repair<0 else "Резерв подключён" if repair==2 else "Доложить по связи в №13" if repair==1 else "Устранить любую неисправность"))
 if helper_state>=2:rows.append(NEEDS[voice_id][0]+"   /   "+("Красная сумка в №%02d"%parcel_car if helper_state==2 else "Вернись в №%02d"%neighbor))
 rows.append("\nJ    закрыть     •     F1    управление в рейсе")
 g.pause_page("\n".join(rows))

func use(id):
 if not on_duty() and id in ["doctor","blanket","driver","panel"]:
  say("Сначала разберись с сообщением из эфира и получи приказ капитана.")
  return true
 match id:
  "sanka":
   focus=0
   if radio==0:
    radio=1
    if w.Save.fetch()==null:w.checkpoint()
    say("Санька   /   В столовой №14 есть приёмник. Послушай, кто зовёт нас по имени.")
   elif radio==1:say("Санька   /   Приёмник на столе в №14. Я бы сходил сам, да нога…")
   elif radio==2:
    radio=3
    focus=2
    w.stock[1]+=6
    say("Санька   /   Голос Кристины? Эту запись я слышал ещё до пожара. Передай Орлову в №13.")
   else:say("Санька   /   В Чите я видел, как они ждали зелёного сигнала. Помнят дорогу домой.")
  "receiver":
   focus=0
   if radio==1:w.console.open("radio")
   else:say("Сначала поговори с Санькой в №15." if radio==0 else "Частота пуста. Остался только шум.")
  "doctor":
   focus=1
   if w.mission==4 and not gossip.has("survivors"):
    gossip["survivors"]=true
    w.health=mini(100,w.health+15)
    say("Анна   /   Всех четверых уже осмотрела. Садись, Дим. Ты пятый. А Пашину койку пока оставим.")
   elif g.blanket==-1:
    w.console.open("clinic")
   elif clinic:say("Анна   /   В первую ночь все просили воды. На вторую перестали узнавать родных.")
   else:
    g.voice.say("berth")
    say("Анна   /   Принеси синий плед из №17. Закроем койку под изолятор, как в Чите.")
  "orlov":
   if radio<3:say("Орлов   /   Санька в пятнадцатом поймал передачу. Выясни, кто вышел в эфир.")
   elif ledger==3:w.chart.open(w.distance_run)
   else:
    focus=2
    ledger=0
    say("Орлов   /   Карымскую проходим с ходу. Сверься с картой на столе и принимай дежурство.")
  "route":
   if ledger==0:
    ledger=3
    focus=3
    w.stock[2]+=3
    say("Орлов   /   Ты на дежурстве. Если услышишь тревогу, сразу к месту прорыва.")
   w.chart.open(w.distance_run)
  "driver":
   focus=3
   if repair==1:
    repair=2
    say("Михалыч   /   Резерв подключил. Теперь при аварии у тебя будет ещё двадцать секунд.")
   elif repair==2:say("Михалыч   /   Первая бригада осталась в тоннеле. Их позывной до сих пор слышно по ночам.")
   else:
    repair=0
    say("Михалыч   /   После следующей починки вызови меня. Попробуем вернуть резервное питание.")
  "kolya","semen":
   if gossip.has(id):return false
   gossip[id]=true
   say("Коля   /   В Чите они шли по рельсам. Спроси Анну, что она видела." if id=="kolya" else "Семён   /   Когда стучат в три окна разом, не отвечай. Михалыч знает почему.")
  "blanket":
   focus=1
   return false
  "intake":journal()
  "platform":w.try_exit()
  _:return false
 return true

func completed(mode):
 if mode=="radio":
  if radio<2:radio=2
  g.voice.say("air1")
  say("Кристина   /   Димка, я жива! Передала конверт в Карымской. Расскажи об этом Саньке.")
 elif mode=="clinic":
  clinic=true
  w.health=mini(100,w.health+30)
  g.blanket=16
  g.update_room(16)
  g.voice.say("warm")
  say("Анна   /   Воздух пошёл. Давай перевяжу раны. Теперь здесь можно дышать.")

func in_reach():
 if w.mission==5 or not helper_state or g.seated or w.outside():return false
 var pos=locate("parcel",parcel_car) if helper_state==2 else locate("help",neighbor)
 return Vector2(pos.x-g.player.position.x,pos.z-g.player.position.z).length()<2.1

func assist():
 if not in_reach():return
 var story=NEEDS[voice_id]
 if helper_state==1:
  helper_state=2
  focus=6
  say(story[0]+"   /   "+story[2]+" Вагон №%02d."%parcel_car)
 elif helper_state==2:
  if is_instance_valid(parcel):parcel.queue_free()
  helper_state=3
  focus=6
  w.sound("relay")
  say("Дима   /   Есть. Теперь обратно в №%02d."%neighbor)
 else:
  say(story[0]+"   /   "+story[3])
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
 if not helper_state and helped<NEEDS.size() and w.tail>1:
  call_in-=dt
  if call_in<=0 and g.timer<=0 and g.car>0 and w.people.get(g.car,0)>0:
   neighbor=g.car
   parcel_car=neighbor+1 if neighbor<w.tail else neighbor-1
   helper_state=1
   voice_id=helped
   w.mood.nearby("step",locate("help",neighbor),1.,.84)
   say(NEEDS[voice_id][0]+"   /   Эй, у двери к хвосту! Подойди на секунду.    [C]   выслушать")
