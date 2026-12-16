extends RefCounted
var g
var counts={}
var station_seconds=900.
var met_driver=false
var met_captain=false
var plate_seen=false
var drawing_seen=false
const PROMPTS={"driver":"Поговорить с Михалычем","orlov":"Спросить капитана о пути","kolya":"Поговорить с Колей","semen":"Поговорить с Семёном","plate":"Рассмотреть табличку АС-001","drawing":"Посмотреть рисунок","instruments":"Проверить приборы","route":"Прочесть карту Орлова"}

func furnish(train,n):
 g=train
 var crew=preload("res://Crew.gd")
 if n==0:
  preload("res://Cab.gd").new().build(g)
 elif n==13:
  g.box(Vector3(-1.43,1.4,-1.5),Vector3(.22,.45,.32),"254744")
  g.solid(Vector3(-1.31,1.4,-1.5),Vector3(.12,.45,.32),"driver")
  g.sign3("СВЯЗЬ  /  00",Vector3(-1.29,1.77,-1.5),.075,PI*.5)
  crew.new().sit(g,"orlov",Vector3(-1.06,0,.51),.21)
  g.lamp(Vector3(-.69,1.51,1.61),"ffcb91",.87,1.91,"grid")
  g.sign3("ДЕЖУРНЫЙ ПО СОСТАВУ",Vector3(-1.475,1.89,1.48),.078,PI*.5)
  var p=Vector3(-1.08,.849,1.58)
  g.box(p,Vector3(.774,.013,.681),"c6ad7d")
  g.solid(p,Vector3(.785,.056,.69),"route")
  for i in 12:
   var a=Vector3(.23*sin(i*.36),.011,i*.047-.27)
   g.box(p+a,Vector3(.013,.004,.098),"953523",0,Vector3.UP*atan(1.7*cos(i*.36)))
   if i%4==0:g.box(p+a,Vector3(.048,.014,.048),"392b22",1)
  for i in 4:
   g.box(Vector3(-1.384,.883+i*.043,1.734),Vector3(.23,.04,.329),"4d4034" if i%2 else "813b2f")
 elif n==14:
  crew.new().sit(g,"kolya",Vector3(-1.075,0,.51),.15)
  crew.new().sit(g,"semen",Vector3(-1.075,0,2.49),PI-.14)
  g.lamp(Vector3(-.965,1.777,1.49),"ffbb7a",.91,2.3,"grid")
  g.sign3("СТОЛОВАЯ   /   14",Vector3(-1.49,1.932,1.47),.095,PI*.5)
  for i in 6:
   var q=Vector3(-1.3+.113*(i%3),.851+.002*i,1.422+.178*floor(i/3.))
   g.box(q,Vector3(.09,.005,.143),"c5b999",0,Vector3.UP*.15*sin(i))
   g.box(q+Vector3(.02,.004,.039),Vector3(.023,.002,.023),"81271e" if i%2 else "242525",0,Vector3.UP*.785)

func journal():
 if met_driver:return "Михалыч в кабине №00. За козырьком детский рисунок." if not drawing_seen else "Михалыч хранит рисунок внука за козырьком."
 if met_captain:return "Зайти к Михалычу в кабину №00. Табличка на пульте."
 return "Капитан Орлов у карты в №13. К голове поезда через столовую №14."

func interact(id):
 var k=counts.get(id,0)
 counts[id]=k+1
 var npc=g.loaded[g.car].get_node_or_null(id)
 if npc:npc.speaking=4.2
 var text=""
 match id:
  "kolya":
   text="Коля    /    Семён, глянь, техник вернулся. Ну что, далеко ещё?" if met_captain else ["Коля    /    Дим, ты к капитану? Иди в голову, в первый. Он там над картой сидит.","Коля    /    Если мимо кухни пойдёшь, скажи им, что у нас чай кончился."][k%2]
  "semen":
   text="Семён    /    Михалыч опять дал тебе послушать колёса? Он так и меня учил." if met_driver else ["Семён    /    Две партии сыграли, а за окном всё тот же лес.","Семён    /    Слышишь? На мосту стучит вдвое чаще. Скоро поворот."][k%2]
  "orlov":
   met_captain=true
   var mins=ceili(station_seconds/60.)
   var eta="Карымская уже близко. Ждём сигнал со станции." if mins==0 else "До Карымской примерно %d мин. Там встанем под обогрев."%mins
   if not g.power:eta="Пока нет света, график не обещаю. Проверь щит в двадцать пятом."
   text="Орлов    /    "+[eta,"Про Кристину пока тихо, Дим. Из Владивостока третью ночь идёт одна и та же запись.","Сходи к Михалычу. Через дверь в голове вагона, сразу за мной."][k%3]
  "driver":
   met_driver=true
   var line=["Постой, Дим. Слышишь, как стыки идут парами? На мост выходим.","Видишь заводскую табличку слева от рычагов? Прочти-ка вслух.","Дорогу в темноте лучше слышно. Помолчим минутку."][k%3]
   if plate_seen and not counts.has("name"):
    counts.name=1
    line="С завода он вон как шёл. А Байкалом его у нас прозвали. Подвинь ящик, садись. Расскажу."
   elif drawing_seen and not counts.has("sketch"):
    counts.sketch=1
    line="Внук рисовал. Колёс маловато, зато труба что надо."
   text="Михалыч    /    "+line
  "plate":
   plate_seen=true
   text="Дима    /    АС-001… Михалыч, а кто первый его Байкалом назвал?"
  "drawing":
   drawing_seen=true
   text="Дима    /    Паровоз красным карандашом. В углу подписано «Деду»."
  "instruments":text="Стрелки чуть дрожат в такт колёсам." if g.power else "Подсветка приборов погасла. Щит в №25."
  "route":text="Чита — Карымская. Дальше на восток. Рядом с каждой станцией Орлов записал число пассажиров."
 var clip=""
 match id:
  "kolya":clip=id+str(0 if met_captain else 1+k%2)
  "semen":clip=id+str(0 if met_driver else 1+k%2)
  "driver":clip=id+str(3 if "С завода" in text else 4 if "Внук" in text else k%3)
  "orlov":clip=id+str(2+k%3 if k%3!=0 else 2 if not g.power else 0 if station_seconds<=0 else 1)
  "plate","drawing":clip=id+"0"
 if id=="orlov" and (g.chapter.stopped or g.chapter.completed()):
  clip="orlov5"
  text="Орлов    /    Ждём у поста в тридцатом. После проверки отправляемся."
  if g.chapter.completed():
   clip="orlov6"
   text="Орлов    /    Карымская позади. Держим курс на восток."
   if not g.power:
    clip="orlov7"
    text="Орлов    /    Дим, нужен свет. Щит в двадцать пятом."
   elif g.chapter.got_mail():
    clip="orlov8"
    text="Орлов    /    Дом связи, говоришь? Попробую вызвать их из рубки."
 if clip!="":
  if id in ["kolya","semen","orlov","driver"] and is_instance_valid(npc):g.voice.say_at(clip,npc.global_position+Vector3.UP*1.25)
  else:g.voice.say(clip)
  g.announce(text,maxf(6.,g.voice.stream.get_length()+.34))
 else:g.announce(text,6.)
