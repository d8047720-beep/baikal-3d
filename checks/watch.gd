extends SceneTree

func _initialize():
 run.call_deferred()

func press(g,key):
 var e=InputEventKey.new()
 e.physical_keycode=key
 e.pressed=true
 g._input(e)

func tune(g):
 var c=g.watch.console
 for step in 2:
  if c.mode=="":break
  for i in 80:
   if absf(c.value-c.target)<.015:break
   press(g,KEY_D if c.target>c.value else KEY_A)
  for i in 9:g.watch.tick(.1)
 assert(c.mode=="")

func scan(g):
 press(g,KEY_R)
 var c=g.watch.console
 assert(c.mode=="scan" and not g.watch.scanned)
 for i in 25:
  g.watch.tick(.05)
  if absf(c.value-c.target)<.09:break
 press(g,KEY_R)
 assert(g.watch.scanned and c.mode=="")

func run():
 var g=load("res://train.tscn").instantiate()
 root.add_child(g)
 await process_frame
 assert(g.intro.menu_order==[0,8,6])
 if DisplayServer.get_name()!="headless":
  for i in 12:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../ride-menu.jpg")
 press(g,KEY_ENTER)
 assert(g.intro.mode=="news")
 press(g,KEY_SPACE)
 assert(g.intro.mode=="run")
 press(g,KEY_ENTER)
 var w=g.watch
 await process_frame
 assert(w.active and w.tail==30)
 print("WATCH START ",w.population())
 if DisplayServer.get_name()!="headless":
  for i in 6:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../watch.jpg")
 assert(w.interval>=59 and w.interval<=85)
 press(g,KEY_J)
 assert(not g.running)
 press(g,KEY_J)
 for id in ["sanka","receiver","sanka","driver","orlov"]:
  g.selected=id
  press(g,KEY_E)
  if id=="receiver":tune(g)
 assert(w.requests.radio==3 and w.requests.ledger==0 and w.requests.repair==0)
 w.requests.quiet=0.
 w.station()
 scan(g)
 press(g,KEY_R)
 assert(w.requests.ledger==1)
 w.queue[0][1]=true
 w.admit(true)
 scan(g)
 assert(w.requests.ledger==2)
 while w.queue.size():w.admit(false)
 w.carriers[0][1]=0.
 w.tick(.1)
 assert(w.threats.size()==1)
 w.threats[0].spread=0
 w.tick(.1)
 assert(w.threats.size()==2)
 if DisplayServer.get_name()!="headless":
  g.yaw=0.
  for i in 6:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../watch-enemy.jpg")
 w.weapon=2
 w.equip()
 g.cam.global_rotation=Vector3.ZERO
 var ammo=w.stock[2]
 w.attack()
 assert(w.stock[2]==ammo-1 and w.threats.size()==1)
 w.remove_enemy(w.threats.front())
 w.dispatch(3,18)
 g.seat()
 assert(g.seated)
 press(g,KEY_B)
 assert(w.outside() and not g.seated and g.car!=18)
 w.tick(.1)
 press(g,KEY_B)
 assert(not w.outside() and w.walkers.is_empty())
 press(g,KEY_F2)
 assert(w.outside() and w.walkers.size()==3)
 for giant in [w.walkers[1],w.walkers[2]]:
  for clip in ["Stalk","Breathe","Howl","Lunge"]:
   assert(giant.player.has_animation(clip))
  assert(giant.position.x>4.)
 w.tick(.1)
 if DisplayServer.get_name()!="headless":
  for i in 4:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../watch-yard.jpg")
 g.yard.view.position=w.marker.position+Vector3.RIGHT
 press(g,KEY_E)
 assert(w.console.mode=="dial")
 tune(g)
 w.tick(.1)
 assert(not w.outside() and w.cleared==1)
 assert(w.requests.repair==1)
 for id in ["driver","orlov"]:
  g.selected=id
  press(g,KEY_E)
 assert(w.requests.repair==2 and w.requests.ledger==3)
 g.car=27
 g.player.position.z=w.center(27)
 g.stream_rooms()
 g.blanket=-1
 g.selected="doctor"
 press(g,KEY_E)
 tune(g)
 assert(w.requests.clinic)
 w.station()
 w.queue[0][1]=true
 press(g,KEY_Q)
 assert(w.carriers.is_empty() and not w.requests.isolation)
 while w.queue.size():w.admit(false)
 g.car=12
 g.player.position.z=w.center(12)
 g.stream_rooms()
 w.dispatch(2,12)
 w.dispatch()
 assert(w.jobs.size()==2 and w.jobs[1].n==13)
 w.tick(.1)
 press(g,KEY_E)
 assert(w.console.mode=="wire")
 var board=w.console
 press(g,KEY_1)
 press(g,KEY_1+(board.order.find(0)+1)%board.count)
 assert(board.plugs.is_empty())
 for i in board.count:
  press(g,KEY_1+i)
  press(g,KEY_1+board.order.find(i))
 for i in 5:w.tick(.1)
 assert(w.cleared==2 and w.jobs.size()==1)
 w.breach(19)
 w.cut()
 assert(w.tail==30)
 w.cut()
 assert(w.tail==12 and w.threats.is_empty() and not g.loaded.has(13) and w.jobs.is_empty())
 w.interval=.01
 w.calm=0.
 w.requests.quiet=0.
 w.tick(.1)
 assert(w.jobs.size()==1 and w.interval>=105.)
 var delay=w.interval
 for i in 100:w.tick(.1)
 assert(w.interval==delay and w.jobs.size()==1)
 w.jobs[0].left=0
 w.tick(.1)
 assert(w.lost!="" and not g.running)
 for i in 3:await process_frame
 print("WATCH PASS")
 g.shutdown()
