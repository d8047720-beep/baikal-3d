extends "res://Runner.gd"
# Positions are in train space, independent of streamed room nodes.
var title
var low
var high
var direction
var speed=0.
var wait=0.
var chat=0.
var lane=0.
var stride=1.38
var footfall=AudioStreamPlayer3D.new()
var turn_side=1.
var tempo
var item
var activity=0.
var job
const ROLES=["дежурный по составу","помощник жилых вагонов","помощник столовой","дежурный техник","ответственный за бельё","помощник лазарета"]

func join_shift(manager,i,row):
 title=row[0]
 job=row[1]
 set_meta("duty_role",ROLES[i])
 low=manager.game.watch.center(row[3])-3.2
 high=manager.game.watch.center(row[2])+3.2
 var work_at=row[4]*manager.game.watch.RATIO
 direction=row[5]
 tempo=row[6]
 lane=.048*direction
 setup(manager,"Driver" if i%2 else "Sanka")
 runner_id=i
 name="Duty"+str(i)
 playback.stop()
 skeleton.reset_bone_poses()
 prepare_legs()
 position=Vector3(lane,.39,work_at)
 rotation.y=0. if direction>0 else PI
 scale=Vector3.ONE*(.966+.019*(i%4))
 stride=scale.y*(1.25+.055*(i%3))
 clock=i*1.117
 var coat=Color(row[7]).srgb_to_linear()
 dress(9+i,Vector3(coat.r,coat.g,coat.b))
 var target=g.solid(Vector3(0,.84,.105),Vector3(.51,.91,.39),str(name),self)
 target.collision_layer=2
 target.collision_mask=0
 add_child(footfall)
 if DisplayServer.get_name()!="headless":footfall.stream=g.voice.clip("step")
 footfall.max_distance=7.
 footfall.unit_size=1.6
 footfall.position.y=-.32
 # Rolled blanket on the porter's shoulders, satchel for the rest.
 item=Node3D.new()
 add_child(item)
 var leather=trim_material("503728" if i%2 else "323b35")
 var band=trim_material("241e18")
 var brass=trim_material("bc9052")
 if i in [1,4]:
  g.mesh(item,Vector3.ZERO,Vector3(.197,.448,.197),leather,1).rotation.z=PI*.5
  for s in [-1,1]:
   g.mesh(item,Vector3(.147*s,0,0),Vector3(.207,.031,.207),band,1).rotation.z=PI*.5
   g.mesh(item,Vector3(.147*s,.016,-.103),Vector3(.036,.024,.009),brass)
 else:
  g.mesh(item,Vector3.ZERO,Vector3(.326,.319,.14),leather,2)
  g.mesh(item,Vector3(0,.046,-.057),Vector3(.309,.145,.068),leather,2)
  for s in [-1,1]:
   g.mesh(item,Vector3(.091*s,.011,-.081),Vector3(.026,.246,.016),band)
   g.mesh(item,Vector3(.091*s,-.026,-.096),Vector3(.038,.03,.013),brass)
   g.mesh(item,Vector3(.13*s,.214,.09),Vector3(.038,.026,.26),band).rotation.x=-.6
 if i==5:
  for a in [0.,PI*.5]:
   g.mesh(item,Vector3(0,.04,-.096),Vector3(.086,.024,.007),trim_material("e2d9bf")).rotation.z=a
 visible=false

const DUTY_TAGS=["lesha","pavel","vitya","egor","fedor","boris"]
const REPEAT_LINES={
 "duty_lesha_job":"Несу сводку Орлову.",
 "duty_lesha_dark":"Свет пропал. Щит в двадцать пятом.",
 "duty_lesha_tunnel":"Погоди. Над крышей что-то стучит.",
 "duty_lesha_wait":"Дай минутку, закончу здесь.",
 "duty_pavel_job":"В жилых просят одеяла.",
 "duty_pavel_dark":"Темно. Питание у щита в двадцать пятом.",
 "duty_pavel_tunnel":"Тише. По крыше пробежали.",
 "duty_pavel_wait":"Сейчас закончу и пойду.",
 "duty_vitya_job":"Проверяю, всем ли хватило чая.",
 "duty_vitya_dark":"Света нет. Щит в двадцать пятом.",
 "duty_vitya_tunnel":"Слышишь? Это над нами.",
 "duty_vitya_wait":"Секунду, я тут не закончил.",
 "duty_egor_job":"Опять стучит в котельной.",
 "duty_egor_dark":"Питание пропало. Щит в двадцать пятом.",
 "duty_egor_tunnel":"Постой. Стучит с крыши.",
 "duty_egor_wait":"Погоди, я здесь занят.",
 "duty_fedor_job":"Несу сухое бельё.",
 "duty_fedor_dark":"Темно везде. Щит в двадцать пятом.",
 "duty_fedor_tunnel":"Тише. Кто-то над вагоном.",
 "duty_fedor_wait":"Дай доделать, потом поговорим.",
 "duty_boris_job":"Анна ждёт перевязочный материал.",
 "duty_boris_dark":"Света нет во всём составе. Щит в двадцать пятом.",
 "duty_boris_tunnel":"Тише. Слышишь шаги?",
 "duty_boris_wait":"Минуту. Здесь осталось немного.",
}

func talk():
 chat=3.4
 if g.watch.active:
  var story=g.watch.story
  var ids=["R%02d"%(11+runner_id)]
  if title=="Лёша" and not story.data.flags.has("ledger"):ids=story.seq(5,11,15)
  if title=="Фёдор" and g.blanket!=17:ids=story.seq(9,4,6)
  var tag="duty"+title+ids[0]
  if not story.data.flags.has(tag):
   story.once(tag,ids,g.car,2)
  elif not story.occupied() and not g.watch.requests.outgoing_story_busy():
   repeat_bark()
  return
 var end=roundi(15.-(high if direction>0 else low)/g.watch.LENGTH)
 var line=job+"  •  Иду в №%02d."%end
 if g.tunnel>0.:line="Тише… Слышишь, по крыше бегут?"
 elif not g.power:line="Темно во всём составе. Щит в двадцать пятом."
 elif wait>0.:line="Дай минутку, закончу здесь."
 g.announce(title+"    /    "+line,chat)

func repeat_bark():
 var ending=roundi(15.-(high if direction>0 else low)/g.watch.LENGTH)
 var phase="tunnel" if g.tunnel>0. else "dark" if not g.power else "wait" if wait>0. else "job"
 var cue="duty_"+DUTY_TAGS[clampi(runner_id,0,DUTY_TAGS.size()-1)]+"_"+phase
 if g.voice.has_method("say_at"):
  if g.voice.cue!=cue or float(g.voice.get("left"))<=.08:g.voice.say_at(cue,global_position+Vector3.UP*.95)
 elif FileAccess.file_exists("res://audio/"+cue+".ogg"):
  g.voice.say(cue)
 var hint="\nМаршрут: вагон №%02d."%ending if phase=="job" else ""
 g.announce(title+"    /    "+str(REPEAT_LINES[cue])+hint,chat)

func tick(dt):
 var dz=g.player.position.z-position.z
 var gap=absf(dz)
 var close_by=gap<4.2
 var ahead=dz*direction
 var side=1. if g.player.position.x<0. else -1.
 if gap>1.3:turn_side=side
 var squeeze=smoothstep(.0,1.05,1.91-gap)*(1.-smoothstep(7.46,8.35,absf(wrapf(position.z/g.watch.RATIO,-9.,9.))))
 var target_lane=turn_side*(.64+.31*squeeze) if gap<3.6 else .42*direction
 var doorway=absf(wrapf(position.z/g.watch.RATIO,-9.,9.))
 target_lane*=1.-.54*smoothstep(7.2,8.42,doorway)
 lane=move_toward(lane,target_lane,dt*1.16)
 chat=maxf(0.,chat-dt)
 wait=maxf(0.,wait-dt)
 var halt=chat>0. or wait>0. or (g.tunnel>0. and absf(position.z+9.*g.watch.RATIO)>.79)
 var to_end=absf((high if direction>0 else low)-position.z)
 var target_speed=minf(tempo,sqrt(3.*to_end)) if not halt else 0.
 if g.tunnel<=0. and ahead>0. and ahead<1.38 and absf(g.player.position.x-lane)<.44:
  target_speed*=smoothstep(.72,1.38,ahead)
 if not g.power:target_speed*=.71
 speed=move_toward(speed,target_speed,dt*2.7)
 var travel=minf(speed*dt,to_end)
 position.z+=direction*travel
 position.x=lane
 if to_end-travel<.001:
  direction=-direction
  speed=0.
  wait=5.+runner_id*.72
 var active=absf(position.z-g.watch.center(g.car))<26.85
 if visible!=active:
  visible=active
  if not active:footfall.stop()
 var old=pace
 pace=fposmod(pace+travel/stride,1.)
 if not active:
  clock+=dt
  return
 if footfall.stream and speed>.25 and floori(old*2.)!=floori(pace*2.) and g.vol> -50 and gap<7.:
  footfall.pitch_scale=.88+.046*runner_id+.026*sin(clock*13.)
  footfall.volume_db=g.vol-12.
  footfall.play()
 var facing=(0. if direction>0 else PI)-direction*turn_side*1.22*squeeze
 if wait>1.05:facing=PI*.5*turn_side
 elif chat>.5:facing=atan2(g.player.position.x-lane,dz)
 rotation.y=rotate_toward(rotation.y,facing,dt*3.35)
 var effort=smoothstep(.02,tempo*.94,speed)
 var sway=sin(TAU*pace)
 var bob=-cos(2.*TAU*pace)*.018*effort
 var hip=.923+bob
 position.y=scale.y*(hip-.54)
 var swing=sway*effort
 var glance=to_local(g.cam.global_position)-Vector3(0,1.2,.15)
 var focused=close_by and (glance.z>.18 or chat>0.)
 var look=clampf(atan2(glance.x,glance.z),-.94,.94) if focused else .18*sin(clock*.93)
 var talk_move=g.voice.mouth() if g.watch.active and g.watch.requests.speaker==title and g.watch.requests.speaker_time>0 else 0.
 var lean=-.248+.048*effort+.014*sin(clock*2.)
 activity=move_toward(activity,1. if wait>1.5 or chat>.5 else 0.,dt*2.1)
 pose("Spine",Vector3(lean,.097*swing,.032*swing))
 face(dt,Vector3(-lean+.043*sin(clock*1.71)+.14*activity,look,-.034*swing),talk_move)
 item.position=Vector3(.023*swing,.831+.008*sin(clock*2.3),-.217)
 item.rotation=Vector3(-.14,.095*swing,.055*swing)
 for side_id in [".L",".R"]:
  var sign_x=1 if side_id==".L" else -1
  var phase=fposmod(pace+(.5 if sign_x<0 else 0.),1.)
  var u=maxf(0.,(phase-.58)/.42)
  var reach=stride*.29/scale.y
  var z=reach-phase*stride/scale.y if phase<.58 else lerpf(-reach,reach,smoothstep(0.,1.,u))
  var stride_height=.091*sin(PI*u)
  var ankle=Vector3(0,.103+stride_height*effort-hip,z*effort)
  plant(side_id,ankle,effort*.33*sin(PI*u),phase<.58 and effort>.32)
  var gesture=activity if sign_x<0 else 0.
  var arc=cos(TAU*phase)*effort
  var hand=Vector3(sign_x*(.276+.049*gesture-.065*squeeze),.521+.047*arc+.43*gesture,.096-.242*arc+.29*gesture)
  hand.y+=gesture*.037*sin(clock*5.)
  reach_arm(side_id,hand,Vector3(sign_x*.405,.702,-.27),Quaternion.from_euler(Vector3(1.09-.76*gesture,.12*sign_x,-.46*sign_x-.14*arc)))
 exhale(dt,not g.power,3.35)
