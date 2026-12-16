extends SceneTree
var g
var w
var s
var played=[]
var gpu=false
func _initialize():run.call_deferred()

func key(k):
 var e=InputEventKey.new()
 e.physical_keycode=k
 e.keycode=k
 e.pressed=true
 g._input(e)

func snap(tag):
 if not gpu:return
 s.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("res://../Rescue-"+tag+".jpg",.94)

func bind_game():
 g=current_scene
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 g.voice.spoken.connect(func(id):played.append(id))
 w=g.watch
 s=w.station

func retry():
 key(KEY_F9)
 for j in 12:
  await process_frame
  if current_scene and current_scene!=g and current_scene.watch.active:break
 bind_game()
 assert(s.phase=="ready" and s.near_exit())
 key(KEY_E)
 await physics_frame
 await process_frame
 s.tick(2.)
 assert(s.phase=="search" and s.left==300.)

func run():
 gpu=DisplayServer.get_name()!="headless"
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.debug_station()
 bind_game()
 w.elapsed=719.5
 w.tick(.25)
 assert(s.phase=="")
 w.tick(.25)
 w.tick(.1)
 assert(s.phase=="arrival")
 for i in 45:
  g.voice.stop_voice()
  w.tick(1.)
 assert(s.phase=="ready" and g.chapter.stopped)
 key(KEY_R)
 key(KEY_E)
 await physics_frame
 await process_frame
 assert(s.phase=="opening")
 s.tick(1.81)
 var plan=s.layout.duplicate()
 var stock=w.stock.duplicate()
 var nav=s.nav
 for seed_value in 20:
  var order=nav.layout(seed_value)
  for i in 3:
   for j in i+1:
    var pt=nav.seat(order[i],j)
    if not nav.clear(nav.cell(pt)):print("BLOCKED ",pt)
    assert(nav.clear(nav.cell(pt)))
    assert(nav.path(pt,s.GATE).size()>1 and nav.path(s.GATE,pt).size()>1)
 await snap("facade")
 var start=s.enemies[0].pos
 key(KEY_ESCAPE)
 w.tick(12.)
 assert(s.left==300. and start==s.enemies[0].pos)
 key(KEY_ESCAPE)
 key(KEY_E)
 assert(s.phase=="search")
 s.left=.01
 s.tick(.009)
 assert(s.left>0.)
 s.tick(.001)
 assert(w.lost and s.left==0.)
 await retry()
 assert(plan==s.layout and stock==w.stock)
 w.health=1
 s.enemies[0].pos=s.GATE
 s.enemies[0].bite=0.
 s.tick(.1)
 assert(w.health==0 and w.lost)
 await retry()
 var pop=w.population()
 for run_id in 2:
  var p=s.p
  p.walker.position=Vector3(0,0,-1.92)
  p.walker.rotation.y=0.
  p.camera.rotation.x=.0
  s.tick(.05)
  await snap("hall")
  for i in ([0,1,2] if run_id==0 else [2,0,1]):
   var pt=nav.SPOTS[plan[i]]
   p.walker.position=pt+Vector3.BACK*.51
   p.camera.look_at(p.to_global(pt+Vector3.UP*1.38))
   s.tick(.01)
   key(KEY_E)
   print("FOUND ",s.found," slot ",plan[i])
   if i==0:
    p.walker.position=pt.lerp(Vector3(0,0,-4),.33)
    p.camera.look_at(p.to_global(pt+Vector3.UP*1.27))
    await snap("search")
   if run_id==0 and i==0 or s.found==6:
    p.walker.position=s.GATE
    p.camera.look_at(p.to_global(Vector3(0,1.4,0)))
    key(KEY_E)
    assert(s.phase=="search")
    for j in 390:
     # Isolate the queue from combat after testing lethal contact above.
     for mob in s.enemies:mob.stun=1.
     s.tick(.075)
     if j==70:await snap("escort")
     if s.boarder>=0 and s.boarded==0:
      assert(s.boarded<s.found)
      key(KEY_E)
      assert(s.phase=="search")
     if s.boarded==s.found:break
    for a in s.people:print(a.id," ",a.state," ",a.pos)
    assert(s.boarded==s.found)
  assert(s.boarded==6)
  s.left=.01
  key(KEY_E)
  assert(s.phase=="epilogue" and w.population()==pop+6)
  if run_id==0:
   for i in 56:
    g.voice.stop_voice()
    s.tick(.5)
    if i==2:await snap("boarding")
    if i==10:await snap("tea")
    if i==33:await snap("departure")
   assert(played.count("S13_13")==1)
  else:key(KEY_SPACE)
  s.finish()
  assert(w.finished and w.population()==pop+6 and s.left==.01)
  key(KEY_M)
  assert(w.chart.visible)
  key(KEY_ESCAPE)
  if run_id==0:await retry()
 print("STATION PASS")
 g.shutdown()
