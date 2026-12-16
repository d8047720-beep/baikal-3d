extends SceneTree
# Automated route benchmark. Use real movement and combat, no position or stat writes.
var g
var s
var goals=[]
var ticks=0
var peak=0
var samples=0
var busy=0.
var search_time=0.
func _initialize():run.call_deferred()

func key(k):
 var ev=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)

func run():
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 if g.intro and "--station-rescue-test" not in OS.get_cmdline_user_args():g.debug_station()
 s=g.watch.station
 while s.phase!="ready":await process_frame
 print("PLAN ",s.layout)
 key(KEY_R)
 key(KEY_2)
 key(KEY_E)
 while s.phase=="opening":await process_frame
 g.set_physics_process(false)
 for slot in s.layout:goals.append(s.nav.SPOTS[slot])
 goals.append(s.GATE)
 var p=s.p
 var dt=1./Engine.physics_ticks_per_second
 var last=Time.get_ticks_msec()
 var frame=Engine.get_process_frames()
 while s.phase=="search":
  await physics_frame
  if s.phase!="search":break
  ticks+=1
  var here=p.walker.position
  here.y=0.
  var goal=goals.front()
  var path=s.nav.path(here,goal)
  var delta=goal-here
  if path.size()>=3:delta=path[2]-here
  if goals.size()>1 and goal.distance_to(here)<1.17:
   var before=s.found
   key(KEY_E)
   if s.found>before:
    goals.pop_front()
    search_time=300.-s.left
    print("RESCUE ",s.found," t=",search_time," hp=",g.watch.health)
  var entering=goals.size()==1 and s.boarded==6 and here.distance_to(s.GATE)<1.4
  if entering:
   delta=Vector3(s.GATE.x,0,15.12)-here
  var near=10.
  var aim=delta
  for a in s.enemies:
   var d=here.distance_to(a.pos)
   if d<near and s.clear_line(here,a.pos):
    aim=a.pos-here
    near=d
  p.walker.rotation.y=atan2(-aim.x,-aim.z)
  p.camera.rotation.x=-.04
  if near<9. and g.watch.delay<=0.:
   if g.watch.stock[g.watch.weapon]<=0:key(KEY_3)
   var e=InputEventMouseButton.new()
   e.button_index=MOUSE_BUTTON_LEFT
   e.pressed=true
   g._input(e)
  var v=p.walker.basis.inverse()*delta.normalized()
  if not entering and goals.size()==1 and here.distance_to(s.GATE)<.68:v=Vector3.ZERO
  if entering:
   v=p.walker.basis.inverse()*delta.limit_length(.07)/.07
  p.move(dt,v,not entering)
  peak=maxi(peak,s.enemies.size())
  if frame!=Engine.get_process_frames():
   frame=Engine.get_process_frames()
   var now=Time.get_ticks_msec()
   if s.enemies.size()>=6:
    samples+=1
    busy+=now-last
   last=now
  if ticks%300==0:print("WALK ",here," to ",goal," hp=",g.watch.health," t=",s.left," in=",s.boarded)
  if ticks>5400:break
 print("WALK END ",s.phase," hp=",g.watch.health," found=",s.found," aboard=",s.boarded," time=",s.left," total=",s.spawned," peak=",peak," fps6+=",samples*1000./maxf(1.,busy)," frames=",samples)
 if s.phase!="epilogue":
  push_error("WALK FAIL: playable route did not complete")
  quit(1)
  return
 key(KEY_SPACE)
 print("WALK PASS")
 g.shutdown()
