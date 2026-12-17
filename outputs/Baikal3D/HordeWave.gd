extends Control

enum {IDLE,WARNING,ACTIVE,CLEANUP,VICTORY,DEFEAT}
const AFTER_REPORT=240.
const INTRO=10.
const LIMIT=120.
const PHASES=[[0.,20.,6],[20.,50.,10],[50.,80.,14],[80.,105.,16],[105.,120.,14]]
const LANES=[-.55,.55,0.]
const RESERVES=[24,27,29,30]
const BOX=[24,52,13]
const CALLS=[
 "Всем постам! Прорыв в тридцатом! Они уже внутри! Дима, быстро в хвост! Не дай им пройти дальше!",
 "Они уже в двадцать девятом! Там ещё остались люди!",
 "Дима, держись! Не дай им пройти дальше!",
 "Ещё немного! Они всё ещё лезут из хвоста!",
 "Новых больше нет. Проверь вагоны. Зачисти состав!",
 "Дима... приём. Вижу, ты справился. Подсчитай выживших.",
 "Прорыв в тридцатом! Всем постам — тревога!"]
var w
var g
const CREATURE_POSE := preload("res://CreaturePose.gd")
var state=IDLE
var done=false
var clock=0.
var pre=0.
var score
var pool=[]
var schedule=[]
var spawned=0
var kills=0
var initial=0
var infections={}
var missing={}
var sectors={}
var crossed=false
var intensity=0.
var dip=0.
var shake=0.
var next_hit=0.
var next_cry=0.
var next_alarm=0.
var radio=""
var radio_left=0.
var recovery=0.
var low_flash=false
var fx_index=0
var score_db=-28.
var dark=-1
var next_dark=0.
var front_reserve=0
var lights_age=0.

func setup(owner_watch):
 w=owner_watch
 g=w.game
 size=Vector2(1440,810)
 mouse_filter=MOUSE_FILTER_IGNORE
 score=AudioStreamPlayer.new()
 add_child(score)
 for i in 7:
  var source=AudioStreamPlayer3D.new()
  source.unit_size=4.
  source.max_distance=38.
  g.add_child(source)
  pool.append(source)
 var cfg=ConfigFile.new()
 cfg.load("user://options.cfg")
 low_flash=cfg.get_value("options","soft_light",false)

func busy():
 return state in [WARNING,ACTIVE,CLEANUP,VICTORY]

func pending():
 return not done and w.mission==4 and w.elapsed>=180.+AFTER_REPORT-32.

func prepare():
 if done or state!=IDLE or w.mission!=4 or w.elapsed<180.+AFTER_REPORT-.00001:return
 if w.jobs.size() or w.threats.size() or w.requests.quiet>0 or w.outside() or g.voice.playing or g.seated or g.cup:return
 w.story.interrupt()
 w.warning=false
 if not w.Save.save(w):
  w.tell("Ошибка контрольной точки • проверьте свободное место")
  return
 state=WARNING
 initial=w.population()
 w.requests.pin.hide()
 w.mood.flick=0.
 var supplies=RESERVES.duplicate()
 if g.car<20:
  front_reserve=maxi(1,g.car)
  supplies.append(front_reserve)
 for n in supplies:
  w.caches[n]=2
  w.refresh(n)
 # Each group occupies its own slice of the phase, including a final clear margin.
 for phase in PHASES:
  var count=phase[2]
  var groups=ceili(count/3.)
  var span=(phase[1]-phase[0])/groups
  for i in groups:
   var members=ceili(float(count)/(groups-i))
   var when=phase[0]+span*(i+randf_range(.01,.22))
   if schedule.is_empty():when=.25
   for j in members:schedule.append(when+j*randf_range(.52,.75))
   count-=members
 shake=.52
 dip=.75
 emit("slam",g.player.position+Vector3(0,1,-4),9.,.68)
 g.timer=0.
 w.ttl=0.
 w.status.hide()
 w.hint.hide()
 queue_redraw()

func emit(id,pos,db,pitch=1.):
 if DisplayServer.get_name()=="headless" or g.vol< -50:return
 var s=pool[fx_index%pool.size()]
 fx_index+=1
 s.global_position=pos
 s.stream=w.alarm.stream if id=="siren" else g.voice.clip(id)
 s.volume_db=g.vol+db
 s.pitch_scale=pitch
 s.play()

func call_in(i):
 radio=CALLS[i]
 radio_left=7. if i==0 else 4.3
 w.sound("hiss",1.3)
 g.voice.say("alarm"+str(i))

func track(id):
 score.stream=g.voice.clip(id).duplicate()
 score.stream.loop=id=="tailhunt"
 score.volume_db=g.vol+score_db
 if DisplayServer.get_name()!="headless":score.play()

func pause_fx(paused):
 if not busy() and recovery<=0:return
 score.stream_paused=paused
 for s in pool:s.stream_paused=paused
 g.voice.stream_paused=paused
 w.audio.stream_paused=paused
 w.voices.stream_paused=paused
 for s in [w.mood.bed,w.mood.pulse,w.mood.impact,w.mood.knock]:s.stream_paused=paused
 visible=not paused

func stop():
 score.stop()
 for s in pool:
  if is_instance_valid(s):s.stop()
 if is_instance_valid(g.voice):g.voice.stop()
 w.audio.stop()
 w.voices.stop()
 w.alarm.stop()
 intensity=0.
 lights()
 infections.clear()
 sectors.clear()
 radio_left=0.
 w.mood.flash.light_energy=0.
 queue_redraw()

func defeat():
 state=DEFEAT
 stop()
 g.voice.say("S10_12")
 g.announce("Орлов   /   "+w.story.bank["S10_12"].text,5.)
 for t in w.threats:
  if is_instance_valid(t.actor):t.actor.queue_free()
 w.threats.clear()
 w.hint.hide()
 w.status.hide()

func acknowledge():
 state=IDLE
 done=true
 w.sheet.hide()
 w.ttl=0.
 g.heading.text=""
 g.objective_line.text=""
 g.resume_play()
 w.story.aftermath()
 w.calm=35.
 w.interval=maxf(40.,w.interval)
 w.next_intrusion=maxf(65.,w.next_intrusion)
 w.checkpoint()
 queue_redraw()

func tick(dt):
 if state==IDLE:
  if recovery>0:
   recovery=maxf(0.,recovery-dt)
   radio_left=maxf(0.,radio_left-dt)
   fade(dt)
   queue_redraw()
  return
 if state==VICTORY:
  radio_left=maxf(0.,radio_left-dt)
  fade(dt)
  queue_redraw()
  return
 if not busy():return
 radio_left=maxf(0.,radio_left-dt)
 dip=maxf(0.,dip-dt)
 shake=maxf(0.,shake-dt)
 if state==WARNING:
  var old=pre
  pre+=dt
  if old<.7 and pre>=.7:
   emit("horde7",g.player.position+Vector3(1,1,-3),6.)
   emit("slam",g.player.position+Vector3(-1,1,-5),5.)
  if old<1.25 and pre>=1.25:
   emit("slam",g.player.position+Vector3(.4,.1,-1.2),7.,.53)
   shake=.26
  if old<1.6 and pre>=1.6:
   emit("siren",g.player.position+Vector3(0,2,-3),0.)
   track("tailhunt")
   g.voice.say("S10_01")
   radio=w.story.bank["S10_01"].text
   radio_left=2.6
  if old<4.2 and pre>=4.2:call_in(0)
  dt=maxf(0.,pre-INTRO)
  if pre>=INTRO-.00001:
   state=ACTIVE
   track("tailrush")
   w.ttl=0.
 if state in [ACTIVE,CLEANUP]:
  var old=clock
  clock+=dt
  if clock>=LIMIT-.00001 and clock<LIMIT:clock=LIMIT
  while spawned<schedule.size() and schedule[spawned]<=minf(clock,LIMIT):
   w.breach(30,true)
   spawned+=1
  if old<60 and clock>=60:call_in(2)
  if old<90 and clock>=90:call_in(3)
  if state==ACTIVE and clock>=LIMIT:
   state=CLEANUP
   call_in(4)
   track("tailhunt")
  if state==ACTIVE and score.playing and absf(score.get_playback_position()-clock)>.45:score.seek(clock)
  var left=dt
  while left>.00001:
   var step=minf(.1,left)
   w.advance_enemies(step)
   if w.lost:return
   left-=step
  sectors.clear()
  for t in w.threats:sectors[t.n]=true
  if not crossed and sectors.has(29) and radio_left<=0. and w.people[29]>0:
   crossed=true
   call_in(1)
  if w.health<=0 or w.population()<=0:
   w.fail("Дежурный не вышел на связь" if w.health<=0 else "Весь поезд заражён")
   return
  if state==CLEANUP and spawned==schedule.size() and w.threats.is_empty():
   victory()
   return
  soundscape()
 score_db=move_toward(score_db,-11. if g.voice.playing else 1.,dt*24.)
 score.volume_db=g.vol+score_db
 intensity=smoothstep(.15,2.4,pre)
 lights_age-=dt
 if lights_age<=0 or state==WARNING:
  lights_age=.045
  lights()
 queue_redraw()

func victory():
 state=VICTORY
 recovery=5.
 g.running=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 g.hud.hide()
 w.mood.hide()
 w.viewmodel.hide()
 w.mood.flash.light_energy=0.
 w.sheet.text="ТРЕВОГА СНЯТА    /    СОСТАВ ЗАЧИЩЕН\n\nПродолжительность боя    %s\nУничтожено заражённых    %d\nСпасено пассажиров    %d     •     Потери    %d\n\nEnter    продолжить рейс"%[stamp(clock),kills,w.population(),initial-w.population()]
 w.sheet.show()
 for s in pool:s.stop()
 w.mood.pulse.stop()
 w.mood.bed.volume_db=-80
 emit("pant",g.cam.global_position,-1.)
 call_in(5)
 queue_redraw()

func fade(dt):
 score_db=move_toward(score_db,-65.,dt*32.)
 score.volume_db=g.vol+score_db
 if score_db<=-65.:score.stop()
 if intensity>0:
  intensity=move_toward(intensity,0.,dt*.48)
  lights()

func soundscape():
 var p=g.player.position
 if clock>=next_hit:
  next_hit=clock+randf_range(5.,10.)*(.98-.38*minf(clock/LIMIT,1.))
  dip=randf_range(.32,.68)
  shake=.26
  emit("relay",p+Vector3(1,2,-2),1.,randf_range(.7,1.2))
  emit("slam",Vector3(0,1,w.center(g.car)-6.8),4.,randf_range(.63,1.))
 if clock>=next_dark:
  next_dark=clock+randf_range(9.,16.)
  dark=g.car if randf()<.5 else g.car+1
 if clock>=next_alarm:
  next_alarm=clock+randf_range(13.,21.)
  emit("siren",Vector3(0,2,w.center(g.car)-4.),-5.,.91)
 if clock>=next_cry and w.threats.size():
  next_cry=clock+randf_range(1.7,3.8)
  var t=w.threats.pick_random()
  var point=Vector3(t.x,1,t.z)
  emit(["growl","run","step"].pick_random(),point,2.,randf_range(.76,1.13))
  if w.people.get(t.n,0)>0:emit("horde"+str(randi_range(7,9)),point+Vector3.RIGHT,1.,randf_range(.89,1.11))

func stamp(seconds):
 var s=ceili(seconds-.00001)
 return "%02d:%02d"%[floori(s/60.),s%60]

func passenger(n,i):
 return Vector3(-1.25 if i%2==0 else 1.25,0,w.center(n)+[-6.85,6.85,-5.45,5.45,-4.05,4.05][i]*w.RATIO)

func slots(n):
 var result=[]
 var missing_slots=missing.get(n,[])
 for i in w.people[n]+missing_slots.size():
  if i not in missing_slots:result.append(i)
 return result

# A single contact per coach. A killed or driven-off attacker releases its victim.
func contact(t,dt):
 var n=t.n
 var victim=infections.get(n)
 if victim==null:
  if n==0 or w.people[n]<=0 or (t.id%4!=1 and state!=CLEANUP) or t.immune>0:return null
  for i in slots(n):
   var p=passenger(n,i)
   if absf(p.z-t.z)<.71 and absf(p.x-t.x)<1.53:
    victim={"slot":i,"enemy":t.id,"left":34. if w.requests.clinic else 23.}
    infections[n]=victim
    emit("horde7",p+Vector3.UP,4.,1.1)
    break
 if victim==null or victim.enemy!=t.id:return null
 var point=passenger(n,victim.slot)
 if absf(point.x-t.x)<1.1 and absf(point.z-t.z)<.7 and t.stun<=0:victim.left-=dt
 if victim.left<=0:
  if not missing.has(n):missing[n]=[]
  w.story.lost_slot(n,victim.slot)
  missing[n].append(victim.slot)
  w.people[n]-=1
  infections.erase(n)
  w.refresh(n)
  w.breach(n,true,point)
  w.tell("Заражение    /    Потерян пассажир в №%02d"%n,4.)
  emit("growl",point+Vector3.UP,6.,.71)
  t.immune=18.
  return null
 return point

func removed(t):
 kills+=1
 if infections.get(t.n,{}).get("enemy",-1)==t.id:
  infections.erase(t.n)
  w.tell("Пассажир спасён   /   №%02d"%t.n)

func advance(dt):
 var buckets={}
 for t in w.threats:
  var row=floori(t.z)
  if not buckets.has(row):buckets[row]=[]
  buckets[row].append(t)
 for t in w.threats.duplicate():
  var p=g.player.position
  var gap=p.z-t.z
  var distance=Vector2(p.x-t.x,gap).length()
  t.stun=maxf(0.,t.stun-dt)
  t.phase+=dt
  t.immune=maxf(0.,t.immune-dt)
  var victim: Variant = null
  if t.rise<=0: victim=contact(t,dt)
  if victim!=null and distance<1.6:
   infections.erase(t.n)
   victim=null
  var chase=gap>=-11. or t.n==0
  var target=p if chase else Vector3(0,0,w.center(0)+4.)
  if victim!=null:target=victim
  var heading=Vector3(target.x-t.x,0,target.z-t.z)
  var step=t.speed*dt
  var x=t.x
  var z=t.z
  var lane=LANES[t.id%3]
  var biting=victim==null and distance<1.24
  t.rise=maxf(0.,t.rise-dt)
  if t.stun<=0 and t.rise<=0:
   if biting:
    t.bite-=dt
    if t.bite<=0 and w.hurt_lock<=0 and w.bite_clear(t):
     t.bite=1.85
     w.hurt_lock=1.05
     w.health-=12
     w.mood.wound=.54
     w.sound("growl")
     if w.health<=0:
      w.fail("Дежурный не вышел на связь")
      return
   else:
    t.bite=maxf(.8,t.bite)
    z=move_toward(z,target.z,step)
    x=move_toward(x,lerpf(clampf(target.x,-.82,.82),lane,smoothstep(1.,3.,absf(heading.z))),step)
  var row=floori(t.z)
  for k in range(row-1,row+2):
   var neighbors=buckets.get(k)
   if neighbors==null:continue
   for other in neighbors:
    if other.id==t.id:continue
    var away=Vector2(x-other.x,z-other.z)
    var d=away.length()
    if d>=.81:continue
    var offset=(away/d if d>.001 else Vector2.RIGHT)*minf(.81-d,dt*2.7)
    x+=offset.x
    z+=offset.y
  var mouth=absf(z-w.center(t.n))
  var limit=lerpf(.88,.31,smoothstep(5.52,6.85,mouth))
  if mouth>5.2:
   var door=t.n-1 if z>w.center(t.n) else t.n
   if door>=0 and door<30:
    g.door_open[door]=.7
    if g.doors.has(door) and g.doors[door].position.x<1.22 and mouth>6.56 and absf(t.z-w.center(t.n))<=6.56:z=t.z
  t.x=clampf(x,-limit,limit)
  t.z=clampf(z,w.center(30)-6.83,w.center(0)+5.68)
  t.n=clampi(roundi(15.-t.z/w.LENGTH),0,30)
  if not g.loaded.has(t.n) or absf(gap)>17.:
   if is_instance_valid(t.actor):t.actor.queue_free()
   t.actor=null
   continue
  var fresh=not is_instance_valid(t.actor)
  if fresh:
   t.actor=w.person(g,t.id,true)
   t.actor.clock=t.phase
  t.anim+=dt
  if not fresh and distance>8 and t.anim<.073:continue
  t.actor.move_runner(0. if fresh else t.anim,Vector3(t.x,0,t.z),heading,target,false)
  var visual_dt:=float(t.anim)
  t.anim=0.
  if t.rise>0:
   t.actor.position.y-=1.85*smoothstep(0.,.75,t.rise)
  var strike=.54+.42*sin(t.phase*5.) if victim!=null else 1.-smoothstep(.15,.66,t.bite) if biting else 0.
  t.actor.strike_pose(strike,t.stun/.38)
  CREATURE_POSE.overlay_actor(t.actor,visual_dt,strike,t.stun/.38)
  var glow=t.actor.get_node_or_null("InfectedGlow")
  if glow:glow.visible=distance<5. and t.id%2==0

func lights():
 var amount=minf(clock/LIMIT,1.)
 var flick=smoothstep(0.,.26,dip)*(.12 if low_flash else .74)
 for n in g.loaded:
  var room=g.loaded[n]
  var hatch=room.get_node_or_null("BreachHatch")
  if n==30 and intensity>0 and not hatch:
   hatch=Node3D.new()
   hatch.name="BreachHatch"
   room.add_child(hatch)
   hatch.position=Vector3(0,.014,-6.58)
   g.mesh(hatch,Vector3.ZERO,Vector3(1.76,.02,1.08),w.surface("070909"))
   for side in [-1,1]:
    g.mesh(hatch,Vector3(.88*side,.026,0),Vector3(.054,.06,1.12),w.surface("da8a31"))
   var lid=g.mesh(hatch,Vector3(0,.47,-.51),Vector3(1.76,1.,.06),w.surface("373f3d"))
   lid.rotation.x=-.09
  if hatch and intensity==0.:hatch.queue_free()
  var beacon=room.get_node_or_null("Distress")
  if intensity>0 and not beacon:
   beacon=OmniLight3D.new()
   beacon.name="Distress"
   beacon.position=Vector3(.56,2.,-6.28)
   beacon.light_color=Color("ff341c")
   beacon.omni_range=5.
   room.add_child(beacon)
   var bulb=StandardMaterial3D.new()
   bulb.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   bulb.albedo_color=Color("ff5834")
   g.mesh(beacon,Vector3.UP*.15,Vector3(.16,.12,.13),bulb)
  if beacon:
   beacon.light_energy=intensity*(1.6+.48*sin(clock*2.3))
   beacon.shadow_enabled=n==g.car and g.character_quality>0
   if intensity==0.:beacon.queue_free()
  for lamp in room.get_children():
   if not lamp is OmniLight3D or lamp.get_meta("mode","") not in ["grid","tea"]:continue
   if not lamp.has_meta("normal_color"):lamp.set_meta("normal_color",lamp.light_color)
   var factor=.09 if n==dark and next_dark-clock>7. and not low_flash else .84-.23*amount
   lamp.light_color=lamp.get_meta("normal_color").lerp(Color("ff6745"),intensity*.89)
   lamp.light_energy=lamp.get_meta("watts")*lerpf(1.,factor,intensity)*(1.-flick if intensity>0 or state==WARNING else 1.)
 if intensity==0.:g.weather.interval=0.

func label(x,y,text,fs,color):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _draw():
 if not g or (not g.ui_on and state!=VICTORY):return
 var cream=Color("ffe7bd")
 var red=Color("ff705b")
 var ink=Color("0b151aea")
 if radio_left>0:
  draw_rect(Rect2(90,710,1260,48),ink)
  label(112,741,("СЕМЁН   /   " if g.voice.cue=="S10_01" else "ОРЛОВ   /   ")+radio,19,cream)
 if state not in [WARNING,ACTIVE,CLEANUP]:return
 draw_rect(Rect2(1022,40,384,215),ink)
 draw_rect(Rect2(1022,40,4,215),red)
 label(1046,72,"ТРЕВОГА     /     ПРОРЫВ ХВОСТА",19,red)
 if state==WARNING:
  label(1046,117,"ПРОРЫВ В ВАГОНЕ №30",25,cream)
  label(1046,148,"УНИЧТОЖЬТЕ ВСЕХ ЗАРАЖЁННЫХ",17,cream)
 elif state==CLEANUP:
  label(1046,116,"ЗАЧИСТКА СОСТАВА",24,cream)
  label(1046,148,"Осталось заражённых    %d"%w.threats.size(),19,red)
 else:
  var tint=cream if clock<90 else red.lerp(Color("ff3427"),.5+.45*sin(clock*3.))
  label(1045,130,stamp(LIMIT-clock),46,tint)
  label(1210,106,"Заражённых   %d"%w.threats.size(),18,cream)
  label(1210,134,"Уничтожено   %d"%kills,18,cream)
 label(1046,181,"Выживших   %d      Потери   %d"%[w.population(),initial-w.population()],18,cream)
 label(1046,212,"♥ %d    /    %s   %d    •    №%02d"%[w.health,w.ARMS[w.weapon],w.stock[w.weapon],g.car],18,cream)
 for i in 31:
  draw_rect(Rect2(1047+11*i,228,9,10),red if sectors.has(i) else Color("506368"))
  if i==g.car:draw_rect(Rect2(1047+11*i,241,9,3),cream)
 var msg="Резерв №24, 27, 29, 30   •   R у ящика   /   F фонарь"
 if front_reserve>0 and w.caches.has(front_reserve):msg="Срочный резерв в №%02d    /    R у ящика с полосой"%front_reserve
 if not sectors.is_empty():
  var cars=sectors.keys()
  cars.sort()
  var nums=[]
  for id in cars:nums.append("%02d"%id)
  label(1046,281,"Угроза   №"+" · ".join(nums.slice(0,6))+(" …" if nums.size()>6 else ""),17,cream)
 if not infections.is_empty():
  var n=infections.keys()[0]
  for coach in infections:
   if abs(coach-g.car)<abs(n-g.car):n=coach
  var pos=passenger(n,infections[n].slot)+Vector3.UP*1.98
  if n==g.car and not g.cam.is_position_behind(pos):
   var at=g.cam.unproject_position(pos)
   if at.distance_to(Vector2(720,405))>75:label(at.x,at.y,"!",26,red)
  msg="Заражение в №%02d    /    до обращения %d с"%[n,ceili(infections[n].left)]
 if w.ttl>0 and (infections.is_empty() or w.note!="Устранён"):msg=w.note
 if w.near_cache():msg="R    /    Забрать боезапас"
 draw_rect(Rect2(404,635,632,41),ink)
 label(428,662,msg,19,cream)
