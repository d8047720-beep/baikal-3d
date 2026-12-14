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
 for actor in workers:
  actor.tick(dt)
  if not actor.visible:continue
  var door=roundi(14.5-actor.position.z/18.)
  if absf(actor.position.z-(14.5-door)*18.)<1.45 and game.doors.has(door):
   game.door_open[door]=maxf(.42,game.door_open.get(door,0.))
func find_actor(key):
 return car.get_node_or_null(NodePath(str(key))) if key.begins_with("Duty") else null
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
