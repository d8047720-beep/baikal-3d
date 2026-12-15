extends SceneTree
var g
var w
var h
var shots=false

func _initialize():
 run.call_deferred()

func key(k):
 var ev=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)

func bind_game():
 g=current_scene
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 w=g.watch
 h=w.wave

func snap(tag):
 if not shots:return
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("res://../../../horde-"+tag+".jpg",.96)

func step(dt):
 g.weather.tick(dt)
 g._physics_process(dt)
 w.tick(dt)

func run():
 shots="--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.intro.finish(false,true)
 bind_game()
 g.voice.stop()
 w.requests.radio=3
 w.requests.ledger=3
 w.mission=3
 w.elapsed=180.
 w.report_time=5.96
 w.tick(.1)
 assert(w.mission==4 and w.elapsed==180.)
 g.voice.stop()
 var old=w.Save.fetch()
 old.erase("wave_done")
 old.erase("missing")
 w.Save.restore(w,old)
 assert(not h.done and h.missing.is_empty())
 w.interval=500.
 w.next_intrusion=500.
 w.requests.quiet=0.
 w.requests.helped=3
 w.tick(239.9)
 assert(h.state==h.IDLE)
 key(KEY_ESCAPE)
 w.tick(1.)
 assert(w.elapsed<420.)
 key(KEY_ESCAPE)
 w.tick(.1)
 assert(h.state==h.WARNING and w.Save.fetch().elapsed>=419.99)
 assert(h.front_reserve==g.car and w.caches[g.car]==2)
 w.tick(10.-h.pre)
 assert(h.state==h.ACTIVE)
 w.tick(1.6)
 assert(w.threats.size()>0 and w.threats[0].n==30)
 key(KEY_M)
 w.tick(7.)
 assert(is_equal_approx(h.clock,1.6) and w.chart.visible)
 key(KEY_M)
 key(KEY_ESCAPE)
 w.tick(5.)
 assert(is_equal_approx(h.clock,1.6))
 key(KEY_ESCAPE)
 for t in w.threats.duplicate():w.remove_enemy(t)
 w.tick(.01)
 assert(h.state==h.ACTIVE and w.threats.is_empty())
 for i in 420:w.tick(.1)
 print("SPREAD ",h.sectors," losses ",h.initial-w.population())
 assert(h.sectors.has(29) or h.sectors.has(28) or h.sectors.has(27))
 assert(w.population()<h.initial)
 w.health=0
 w.tick(.1)
 assert(h.state==h.DEFEAT and not g.running and h.intensity==0. and not h.score.playing)
 key(KEY_F9)
 seed(3067)
 for i in 12:await process_frame
 bind_game()
 assert(w.active and w.health==100 and not w.lost and w.elapsed>=419.99)
 print("RETRY ",w.elapsed," ",h.state)
 # Place the player at the reserve for a reproducible stand in the actual coach.
 g.car=29
 g.player.position=Vector3(.34,.04,w.center(29)+3.)
 g.yaw=0.
 g.pitch=0.
 g.stream_rooms()
 g.update_all()
 g.voice.stop()
 seed(3067)
 for i in 3:await physics_frame
 for i in 150:
  if h.state==h.ACTIVE:break
  step(minf(.1,h.INTRO-h.pre))
  if i==22:await snap("start")
 assert(h.state==h.ACTIVE and w.near_cache())
 var stock=w.stock.duplicate()
 key(KEY_R)
 assert(w.stock[1]>stock[1] and not w.caches.has(29))
 var used=[0,0,0]
 var last=0.
 var walked=false
 var phase=0
 for i in 2100:
  step(.1)
  if i%5==0:await process_frame
  if h.state==h.VICTORY:break
  if w.lost:break
  if i==585:await snap("middle")
  if i==1198:await snap("peak")
  if phase<5 and h.clock+.0001>=h.PHASES[phase][1]:
   print("PHASE ",phase," ",h.clock," ",h.spawned," left ",w.threats.size()," health ",w.health)
   assert(h.spawned==[6,16,30,46,60][phase])
   phase+=1
  if h.clock<119.999:assert(h.state==h.ACTIVE)
  if last<120 and h.clock>=120:assert(h.state==h.CLEANUP and w.threats.size()>0)
  last=h.clock
  if w.windup>0 or w.delay>0:continue
  var target=null
  var d=13.
  for t in w.threats:
   if t.n==29:walked=true
   var dist=g.cam.global_position.distance_to(Vector3(t.x,1.3,t.z))
   if dist<d:
    target=t
    d=dist
  if not target:continue
  if h.clock<120 and h.clock>115:continue
  var arm=0 if used[0]<2 and w.stock[0]>0 else 2 if d<9.5 and w.stock[2]>0 and (h.clock>85 or used[2]<2) else 1
  if arm==0 and d>2.32:continue
  if arm==1 and d>8.5 and h.clock<85:continue
  if not w.stock[arm]:arm=2 if w.stock[2]>0 and d<9.5 else 1 if w.stock[1]>0 else 0
  if arm!=w.weapon:key(KEY_1+arm)
  var aim=Vector3(target.x,1.61,target.z)
  g.cam.look_at(aim)
  g.yaw=g.cam.global_rotation.y
  g.pitch=g.cam.global_rotation.x
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=true
  var before=w.stock[arm]
  g._input(click)
  if w.stock[arm]<before:used[arm]+=1
 print("END ",h.state," ",h.clock," kills ",h.kills," HP ",w.health," used ",used," stock ",w.stock," left ",w.threats.size()," ",w.lost)
 assert(walked and used.min()>0 and h.state==h.VICTORY and h.kills==60+h.initial-w.population())
 await snap("end")
 for i in 35:w.tick(.1)
 assert(not h.score.playing and h.intensity==0.)
 key(KEY_ENTER)
 var saved=w.Save.fetch()
 assert(saved.wave_done and saved.stock==w.stock and saved.people==w.people)
 w.Save.restore(w,saved)
 w.tick(.1)
 assert(h.done and not h.busy())
 print("HORDE PASS")
 g.shutdown()
