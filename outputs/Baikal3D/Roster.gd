extends RefCounted
# Disjoint walking routes keep the narrow vestibules clear.
const SHIFTS=[
 ["Лёша","Несу сводку Орлову.",1,5,199.,1,1.24,"4f6269"],
 ["Павел","В жилых просят одеяла.",6,12,124.,-1,1.06,"84623e"],
 ["Витя","Проверяю, всем ли хватило чая.",13,17,6.6,-1,1.17,"416053"],
 ["Егор","Опять стучит в котельной.",18,22,-83.,1,1.27,"7a4835"],
 ["Фёдор","Несу сухое бельё.",23,26,-171.,-1,1.09,"5e626a"],
 ["Борис","Анна ждёт перевязочный материал.",27,30,-245.,1,1.18,"4b6873"]]
var car=Node3D.new()
var game
var workers=[]

# Passenger anchors are presentation-only. Their seat/identity still belongs to
# HordeWave and TwoSpoons, including swaps and casualties.
class PassengerInteraction extends RefCounted:
 var roster:WeakRef
 var actor:Node3D
 var wagon:int
 var slot:int
 var title:String
 func talk():
  var owner=roster.get_ref() if roster!=null else null
  if owner!=null:owner.talk_to_passenger(self)

var _passenger_targets:Dictionary={}
var _passenger_group_id:int=0
var _passenger_swap:Array=[]
const PRIMARY_PASSENGER_ALIASES=["Санька","Коля","Семён"]
func start(train):
 game=train
 car.name="Shift"
 game.add_child(car)
 game.aim.collision_mask|=2
 for i in SHIFTS.size():
  var actor=preload("res://Duty.gd").new()
  actor.join_shift(self,i,SHIFTS[i])
  workers.append(actor)
func step(dt):
 _sync_passenger_targets()
 for actor in workers:
  if actor.low>actor.high:continue
  actor.tick(dt)
  if not actor.visible:continue
  actor.npc_after_duty(dt,clampf(actor.speed/maxf(.001,actor.tempo),0.,1.),actor.wait>1.05 or actor.chat>.5)
  var door=roundi(14.5-actor.position.z/game.watch.LENGTH)
  if absf(actor.position.z-(14.5-door)*game.watch.LENGTH)<1.45 and game.doors.has(door):
   game.door_open[door]=maxf(.42,game.door_open.get(door,0.))
func find_actor(key):
 if key.begins_with("Duty"):
  return car.get_node_or_null(NodePath(str(key)))
 if not key.begins_with("Pax_"):return null
 _sync_passenger_targets()
 var entry:PassengerInteraction=_passenger_targets.get(key)
 if entry==null or not is_instance_valid(entry.actor):return null
 var data=_passenger_data(entry.wagon,entry.slot)
 if data.is_empty():return null
 entry.title=str(data.who)
 return entry

func prompt(key:String) -> String:
 var actor=find_actor(key)
 if actor==null:return ""
 var line="Поговорить   •   "+str(actor.title)
 if actor is PassengerInteraction:line+="   /   Пассажир поезда"
 if actor is Node and actor.has_meta("duty_role"):
  line+="   /   "+str(actor.get_meta("duty_role"))
 return line

func _sync_passenger_targets():
 if game==null or not game.watch.active:return
 var room=game.loaded.get(game.car)
 var group:Node3D=room.get_node_or_null("Refugees") if is_instance_valid(room) else null
 var group_id:int=group.get_instance_id() if group!=null else 0
 var swap:Array=game.watch.story.data.swap
 if group_id==_passenger_group_id and swap==_passenger_swap:return
 _passenger_group_id=group_id
 _passenger_swap=swap.duplicate(true)
 _passenger_targets.clear()
 if group==null:return
 for actor in group.get_children():
  if not actor is Node3D or not actor.has_meta("seat"):continue
  var slot:int=int(actor.get_meta("seat"))
  var target:StaticBody3D=actor.get_node_or_null("PassengerTalkTarget")
  if _passenger_data(game.car,slot).is_empty():
   if target!=null:target.collision_layer=0
   continue
  var key="Pax_%02d_%d"%[game.car,slot]
  if target==null:
   target=game.solid(Vector3(0,1.10,.055),Vector3(.52,.96,.46),key,actor)
   target.name="PassengerTalkTarget"
   target.collision_mask=0
  target.collision_layer=2
  var entry:=PassengerInteraction.new()
  entry.roster=weakref(self)
  entry.actor=actor
  entry.wagon=game.car
  entry.slot=slot
  _passenger_targets[key]=entry

func _passenger_data(wagon:int,slot:int) -> Dictionary:
 var story=game.watch.story
 if slot<0 or not story.alive(wagon,slot):return {}
 var data:Dictionary=story.bank.get(story.passenger_code(wagon,slot)+"A",{})
 if str(data.get("who","")) in PRIMARY_PASSENGER_ALIASES:return {}
 return data

func talk_to_passenger(entry:PassengerInteraction):
 var watch=game.watch
 var story=watch.story
 if entry.wagon!=game.car or not is_instance_valid(entry.actor) or _passenger_data(entry.wagon,entry.slot).is_empty():return
 if game.cam.global_position.distance_squared_to(entry.actor.global_position+Vector3.UP*1.1)>10.24:return
 if story.occupied() or watch.requests.outgoing_story_busy():return
 if story.data.phase in ["live","answer","list","sign","finished"]:return
 if watch.requests.helper_state in [1,3] and watch.requests.neighbor==entry.wagon and story.data.request_slot==entry.slot:
  watch.tell("Пассажир просит помощи   •   C",2.5)
  return
 var base=story.passenger_code(entry.wagon,entry.slot)
 var code=base+("B" if watch.cleared and story.data.flags.has(base+"A") else "A")
 if not story.bank.has(code):return
 if entry.actor.has_method("npc_notice"):entry.actor.npc_notice()
 if story.data.flags.has(code):
  story.enqueue([code],entry.wagon,0,"",entry.slot)
 else:
  story.once(code,[code],entry.wagon,0,"",entry.slot)
func snapshot():
 var data=[]
 for a in workers:data.append([a.position.z,a.direction,a.wait,a.pace])
 return data
func restore(data):
 if not data is Array or data.size()!=workers.size():return
 for i in workers.size():
  var a=workers[i]
  var row=data[i]
  if not row is Array or row.size()!=4:continue
  if not row.all(func(v):return (v is float or v is int) and is_finite(v)):continue
  a.position.z=clampf(row[0],a.low,a.high)
  a.direction=1 if row[1]>0 else -1
  a.rotation.y=0. if a.direction>0 else PI
  a.wait=clampf(row[2],0.,10.)
  a.pace=clampf(row[3],0.,1.)

func crossing(z):
 for actor in workers:
  if actor.low>actor.high:continue
  if absf(actor.position.z-z)<.55:return true
 return false

# Soft separation for the shoulders. The player retains control of the camera.
func steer(pos,motion,dt):
 if motion.length_squared()<.001:return motion
 for actor in workers:
  if actor.low>actor.high:continue
  var gap=actor.position.z-pos.z
  if absf(gap)>1.34:continue
  var side=-actor.turn_side
  var space=(pos.x-actor.position.x)*side
  if space>.52:continue
  if absf(gap)<.46 and motion.x*side<0.:motion.x=0.
  if motion.z*gap<=0.:continue
  motion.x=side*maxf(motion.x*side,minf(absf(motion.z)*.73,maxf(0.,.54-space)/dt))
  if absf(gap)<.54 and space<.43:motion.z*=smoothstep(.26,.54,absf(gap))
 return motion

