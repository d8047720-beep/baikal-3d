extends Control

# Positions refer to existing train objects. 14 is the dining receiver, not the radio room.
const CAB=0
const COMMAND=13
const RADIO=14
const TEA=15
const WARD=16
const LINEN=17
const CHANNELS=[.26,.78]
const OPTIONS={
 "reaction":["Двое суток. И ты молчал?","После «он» что было?"],
 "air":["Прочтите письмо","Сначала людей"],
 "list":["Вписать себя","Передать карандаш Саньке"]}
const OUTCOMES={"letter":"Эфир: в письме указан старый дом связи в Урульге. Посадку Кристины не подтвердили.",
 "manifest":"Эфир: приняты все девятнадцать, включая Кристину. Урульгу назвали, точный адрес оборвался.",
 "silent":"Эфир: связь оборвалась до ответа. Не услышал ни письмо, ни ведомость.",
 "missed":"Эфир: не вышел на связь с Ниной вовремя. Письмо и ведомость не прозвучали.","":""}
var w
var g
var r
var bank={}
var data={"seen":false,"ticket":true,"channels":[],"reaction":"","outcome":"","writer":"","first":[],"flags":{},"queue":[],"question":"","seconds":0.,"phase":"","request_slot":-1,"swap":[],"arrived":false}
var current=""
var remaining=0.
var subtitle=""
var portable=false
var page=0
var visit=-1
var dwell=0.
var radio_budget=0.
var sounds
var speaker_slot=-1

func setup(watch):
 w=watch
 g=w.game
 r=w.requests
 bank=JSON.parse_string(FileAccess.get_file_as_string("res://spoons.json"))
 size=Vector2(1440,810)
 mouse_filter=MOUSE_FILTER_IGNORE
 sounds=AudioStreamPlayer.new()
 add_child(sounds)
 for id in seq(12,1,4)+["confirm"]:
  radio_budget+=bank[id].duration+.2
 radio_budget+=20.+maxf(duration(seq(12,5,8)),duration(seq(12,9,12)))+3.

func duration(ids):
 var total=0.
 for id in ids:total+=bank[id].duration+.2
 return total

func seq(scene,a,b):
 var ids=[]
 for i in range(a,b+1):ids.append("S%02d_%02d"%[scene,i])
 return ids

func restore(saved):
 interrupt()
 if saved.has("spoons"):data.merge(saved.spoons.duplicate(true),true)
 else:
  if r.radio>=2:data.channels=[0,1]
  if r.radio>=3:data.reaction="legacy"
  if r.ledger>=0:
   data.flags["captain"]=true
   data.flags["briefed"]=true
  if r.helper_state and w.people.get(r.neighbor,0)>0:data.request_slot=w.wave.slots(r.neighbor).front()
  if w.wave.done:data.flags["quiet"]=true
 if data.phase in ["sign","finished"]:
  data.phase="station"
  data.queue.clear()
 if w.mission==4 and not w.wave.done and w.elapsed>=420.:interrupt()

func occupied():
 return w.lost or w.finished or w.outside() or w.wave.busy() or w.sortie!=null or w.mission in [2,3,5] or w.threats.size() or w.jobs.size() or w.wave.pending()

func active_choice():
 return data.question!="" and not occupied() and (data.question!="reaction" or g.car==TEA) and (data.question!="list" or g.car in [TEA,RADIO])

func interrupt():
 if current!="" and g.voice.cue==current:
  g.voice.stop_voice()
  g.voice.stream_paused=false
 current=""
 remaining=0.
 subtitle=""
 speaker_slot=-1
 r.speaker_time=0.
 if sounds:sounds.stop()
 queue_redraw()

func enqueue(ids,where=-1,priority=2,finish="",slot=-1):
 if ids.is_empty():return
 var item={"ids":ids.duplicate(),"where":where,"priority":priority,"finish":finish,"slot":slot}
 if data.queue.size() and data.queue.front().priority<priority:interrupt()
 var index=0
 while index<data.queue.size() and data.queue[index].priority>=priority:index+=1
 data.queue.insert(index,item)

func once(tag,ids,where=-1,priority=2,finish="",slot=-1):
 if data.flags.has(tag):return
 data.flags[tag]=true
 enqueue(ids,where,priority,finish,slot)

func alive(n,slot):
 return w.people.has(n) and slot in w.wave.slots(n)

func play_line(id:String,who:String):
 # Only spatialize a visible and identified speaker. Recorded calls keep
 # the authored Voice.say radio rules and general narration remains centered.
 if who=="Санька" and g.car==TEA and not id in ["S02_09","S06_06"]:
  var room=g.loaded.get(TEA)
  if is_instance_valid(room):
   var actor=room.get_node_or_null("Sanka")
   if is_instance_valid(actor) and actor.visible:
    g.voice.say_at(id,actor.global_position+Vector3.UP*1.31)
    return
 if speaker_slot>=0:
  var chair=bank.get(passenger_code(g.car,speaker_slot)+"A",{})
  var room=g.loaded.get(g.car)
  var refugees=room.get_node_or_null("Refugees") if is_instance_valid(room) else null
  if refugees!=null and who!="Дима" and chair.get("who","")==who:
   for actor in refugees.get_children():
    if actor is Node3D and actor.visible and actor.get_meta("seat",-1)==speaker_slot:
     g.voice.say_at(id,actor.global_position+Vector3.UP*1.21)
     return
  # Different role, missing seat, or speech from the player: no passenger lip-sync or faux location.
  speaker_slot=-1
 g.voice.say(id)

func play_next(dt):
 if data.question!="":return
 while data.queue.size():
  var q=data.queue.front()
  # A player can move on while earlier lines are still queued, including after loading.
  # Only retire superseded introductions. Manual replay and the journal remain available.
  var head:String=q.ids.front()
  var past_tea=r.radio>=2 and (head.begins_with("S02_") or head=="waiter")
  var past_radio=data.flags.has("question") and head.begins_with("S03_") and head!="S03_13"
  if past_tea or past_radio:
   interrupt()
   data.queue.pop_front()
   continue
  if q.slot>=0 and not alive(q.where,q.slot):
   interrupt()
   data.queue.pop_front()
   continue
  if q.where>=0 and q.where!=g.car:
   interrupt()
   if q.priority<2 or q.ids.front() in ["S06_12","S06_13"]:data.queue.pop_front()
   else:
    var found=false
    for other in data.queue:
     if other.where in [-1,g.car]:
      data.queue.erase(other)
      data.queue.push_front(other)
      found=true
      break
    if not found:return
   continue
  var id=q.ids.front()
  var line=bank[id]
  if current=="":
   if g.voice.speaking():return
   g.timer=0.
   g.info.text=""
   current=id
   speaker_slot=q.slot
   play_line(id,line.who)
   remaining=(g.voice.length_effect if g.voice.length_effect>0. else line.duration)+.16
   r.speaker=line.who
   subtitle=line.who+"    /    "+line.text
   if id in ["S02_04","S03_05","S11_12","S13_10","S13_11"]:
    sounds.stream=g.voice.clip("spoons")
    sounds.volume_db=g.vol-3.
    if DisplayServer.get_name()!="headless":sounds.play()
   queue_redraw()
  if current!=id or g.voice.cue!=id:
   interrupt()
   return
  remaining-=dt
  r.speaker_time=maxf(.1,remaining)
  if remaining>0. or g.voice.speaking():return
  q.ids.pop_front()
  if id in ["S09_10","S09_13"]:data.flags["46"]=true
  if q.ids.is_empty():
   data.queue.pop_front()
   complete(q.finish)
  current=""
  r.speaker_time=0.
  speaker_slot=-1
  subtitle=""
  queue_redraw()
  return

func complete(tag):
 match tag:
  "reaction","air","list":
   data.question=tag
   data.seconds=20. if tag=="air" else 0.
  "heard":data.phase="heard"
  "credits":data.phase="finished"
  "written":sign_off()
  "briefed":data.flags["briefed"]=true
  "tape":data.flags["tape_done"]=true

func choose(index):
 var key=data.question
 data.question=""
 data.seconds=0.
 match key:
  "reaction":
   data.reaction="blame" if index==0 else "end"
   r.radio=3
   r.focus=2
   w.stock[1]+=6
   enqueue(seq(4,5+2*index,6+2*index)+seq(4,9,12),TEA,3)
  "air":
   data.outcome=["letter","manifest","silent"][index]
   data.phase="answer"
   enqueue([seq(12,5,8),seq(12,9,12),seq(12,13,14)][index],-1,5,"heard")
  "list":
   data.writer=["Дима","Санька"][index]
   enqueue(["S13_10"] if index==0 else seq(13,11,12),-1,5,"written")
 queue_redraw()

func input_key(key):
 if page and g.running:page=0
 if page:
  if key in [KEY_LEFT,KEY_RIGHT]:
   page=3-page
   transcript()
   return true
  if key in [KEY_ESCAPE,KEY_J,KEY_ENTER,KEY_M,KEY_N,KEY_F1]:page=0
  return false
 if not g.running:
  if key in [KEY_LEFT,KEY_RIGHT] and g.modal.visible and "ПУТЕВОЙ ЖУРНАЛ" in g.modal.text:
   page=1 if key==KEY_LEFT else 2
   transcript()
   return true
  return false
 if occupied():return false
 if active_choice() and key in [KEY_Z,KEY_X,KEY_E,KEY_ENTER]:
  if key in [KEY_Z,KEY_X]:choose(int(key==KEY_X))
  return true
 if portable and key==KEY_Y and data.phase=="":
  connect_air()
  return true
 if key==KEY_ENTER and current!="" and data.queue.size():
  g.voice.stop_voice()
  remaining=0.
  play_next(0.)
  return true
 return false

func transcript():
 var lines=["ПУТЕВОЙ ЖУРНАЛ     /     ЗАПИСЬ "+("А" if page==1 else "Б"),""]
 if data.channels.has(page-1):
  for id in (seq(3,1,4) if page==1 else seq(3,5,7)):
   lines.append(bank[id].who+"   /   "+bank[id].text)
 else:lines.append("Частота ещё не найдена")
 lines.append("\n← →    другая запись      •      J    закрыть")
 g.modal.text="\n".join(lines)

func notes():
 var lines=["Эфир   %d/2    •    ← →   записи"%data.channels.size()]
 if data.flags.has("46"):lines.append("Первый эшелон    /    Анна назвала №46")
 if w.wave.done:lines.append(loss_note())
 if data.outcome!="":lines.append(OUTCOMES[data.outcome])
 elif w.wave.done:
  if data.phase=="live":
   lines.append("Нина на связи. Закрой журнал и ответь: Z или X." if data.question=="air" else "Нина на связи. Дослушай её и Марка.")
  elif data.phase=="":
   lines.append("Утихает тревога. Дождись вызова." if w.wave.recovery>0 else "Нина доступна по рации: Y. Приёмник в №14 не нужен." if portable else "Нина ждёт у приёмника в столовой №14.")
 if data.writer!="":lines.append("Кто вписал Диму    /    "+data.writer)
 return lines

func loss_note():
 if data.first.is_empty():return "При прорыве все уцелели." if data.flags.get("no_loss",false) else "Перекличка завершена."
 return "Первая потеря    /    "+data.first[1]+"   •   №%02d"%data.first[0]

func passenger_code(n,i):
 if data.swap.size():
  if [n,i]==data.swap[0]:return seat_code(data.swap[1][0],data.swap[1][1])
  if [n,i]==data.swap[1]:return seat_code(data.swap[0][0],data.swap[0][1])
 return seat_code(n,i)

func seat_code(n,i):
 var source={1:13,13:1,16:27,27:16}.get(n,n)
 return "P%02d%d"%[source,i+1]

func lost_slot(n,i):
 if w.wave.busy() and data.first.is_empty():
  data.first=[n,bank[passenger_code(n,i)+"A"].who]
 if r.neighbor==n and data.request_slot==i:
  if r.helper_state:
   if r.helper_state==3:once("orphan",["S08_13"])
   r.helper_state=0
   if is_instance_valid(r.parcel):r.parcel.queue_free()
   r.call_in=60.
  data.request_slot=-1

func frequency(channel):
 if channel in data.channels:return
 data.channels.append(channel)
 var ids=seq(3,1,4) if channel==0 else seq(3,5,7)
 if data.channels.size()==1:ids.append("S03_09" if channel==0 else "S03_08")
 else:ids+=seq(3,10,12)
 enqueue(ids,RADIO,3)

func connect_air():
 if data.phase!="" or not w.wave.done or occupied():return
 interrupt()
 data.queue.clear()
 data.phase="live"
 enqueue(seq(12,1,4)+["confirm"],-1,5,"air")
 portable=false

func sign_off():
 if data.phase in ["station","finished"]:return
 data.phase="station"
 data.queue.clear()

func departure_lines():
 var ids=["S13_13"]
 if r.clinic and g.blanket==WARD:ids.append("S13_14")
 return ids

func ending():
 data.arrived=true
 if data.phase in ["station","finished"]:return true
 if data.phase in ["live","answer","sign"]:return false
 if data.phase=="list":
  if g.car not in [TEA,RADIO] and data.question=="list":
   data.question=""
   sign_off()
  return false
 if data.phase=="":data.outcome="missed"
 portable=false
 interrupt()
 data.queue.clear()
 if g.car not in [TEA,RADIO]:
  sign_off()
  return false
 data.phase="list"
 var ids=[]
 if data.outcome=="letter":ids=seq(13,1,2)
 elif data.outcome=="manifest":ids=seq(13,3,4)
 elif data.outcome=="silent":ids=seq(13,5,6)
 if data.first.size():ids+=seq(13,7,8)
 ids.append("S13_09")
 enqueue(ids,-1,5,"list")
 return false

func aftermath():
 data.flags["quiet"]=true
 data.flags["no_loss"]=data.first.is_empty()

func tick(dt):
 var pause=not g.running or w.chart.visible or (w.console.mode!="" and w.console.mode!="radio")
 # H hides travel overlays, but cannot suppress mandatory dialogue choices.
 visible=not pause and (g.ui_on or active_choice()) and not occupied()
 if pause:
  if current!="":g.voice.stream_paused=true
  sounds.stream_paused=true
  return
 sounds.stream_paused=false
 if occupied():
  if current!="":interrupt()
  return
 if current!="":g.voice.stream_paused=false

 if w.wave.done:
  if w.wave.recovery>0:return
  if not data.flags.has("aftermath"):
   var ids=["S10_09","S11_06"] if data.first.is_empty() else ["S10_10","S10_11","S11_04","S11_05"]
   if r.helped and alive(r.neighbor,data.request_slot):once("helped",["S11_%02d"%(r.voice_id+1)],r.neighbor,1,"",data.request_slot)
   once("aftermath",ids+["invite"],-1,2)
  if data.phase=="":
   var travel=absf(g.player.position.z-w.center(RADIO))/2.85
   portable=720.-w.elapsed<travel+radio_budget
   if portable and not data.flags.has("portable"):
    data.flags["portable"]=true
    data.seconds=12.
   if portable:data.seconds=maxf(0.,data.seconds-dt)
   if w.elapsed>660.:once("pass",["pass"],-1,3)
  if w.elapsed>=720. and not (portable and data.phase=="" and data.seconds>0.):ending()
 if active_choice() and data.question=="air":
  data.seconds=maxf(0.,data.seconds-dt)
  if data.seconds<=.00001:choose(2)
 if visit!=g.car:
  visit=g.car
  dwell=0.
 dwell+=dt
 if data.phase=="" and not w.wave.done and data.question=="":
  if g.car==RADIO and r.radio==3:once("cards",seq(5,1,6),RADIO,1)
  if g.car==TEA and r.radio==1 and not g.seated and dwell>3.:once("leave",["S02_14"],TEA,1)
  if g.car==8 and alive(8,0) and passenger_code(8,0)=="P081":once("marat",["S05_07","S05_08" if data.seen else "S05_09","S05_10"],8,1,"",0)
  if dwell>4 and r.on_duty() and g.car>0 and w.people[g.car]>0 and data.queue.is_empty():
   var slots=w.wave.slots(g.car)
   var i=slots[posmod(g.car*7+w.stage,slots.size())]
   var tag=passenger_code(g.car,i)
   var code=tag+("B" if w.cleared and data.flags.has(tag+"A") else "A")
   if bank[code].who not in ["Санька","Коля","Семён","Марат","Соня","Лев"]:once(code,[code],g.car,0,"",i)
   dwell=-60.
 play_next(dt)
 queue_redraw()

func _draw():
 if not g:return
 var font=ThemeDB.fallback_font
 var gold=Color("f7c77a")
 var ink=Color("0c191ef2")
 var line=""
 if active_choice():
  var choices=OPTIONS[data.question]
  line="Z    "+choices[0]+"        /        X    "+choices[1]
  if data.question=="air":line+="       •       %d с"%ceili(data.seconds)
 elif g.seated and g.car==TEA and r.radio==0:line="АС–001      /      ЧИТА       •       ТАЛОН НА ДВОИХ       /       ДИМА  +  КРИСТИНА"
 elif portable and data.phase=="":line="Y     Ответить Нине по рации     •     Карымская"
 elif w.wave.done and data.phase=="" and w.wave.recovery<=0:line="СВЯЗЬ    /    Нина ждёт у приёмника в №14"
 if line!="":
  draw_rect(Rect2(237,590,966,48),ink)
  draw_string(font,Vector2(242,621),line,HORIZONTAL_ALIGNMENT_CENTER,956,21,gold)
 if g.ui_on and subtitle!="":
  var y=330 if w.console.mode=="radio" else 679
  draw_rect(Rect2(105,y,1230,101),ink)
  draw_rect(Rect2(105,y,3,101),gold)
  draw_multiline_string(font,Vector2(130,y+36),subtitle,HORIZONTAL_ALIGNMENT_LEFT,1170,22,2,Color("f5eddb"))
  draw_string(font,Vector2(1110,y+90),"Enter    дальше",HORIZONTAL_ALIGNMENT_RIGHT,200,14,gold)
