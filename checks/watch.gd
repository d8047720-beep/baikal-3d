extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var g=load("res://train.tscn").instantiate()
 root.add_child(g)
 await process_frame
 g.intro.choose(12)
 var w=g.watch
 await process_frame
 assert(w.active and w.tail==30)
 print("WATCH START ",w.population())
 if DisplayServer.get_name()!="headless":
  for i in 6:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../watch.jpg")
 w.station()
 w.queue[0][1]=true
 w.admit(true)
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
 for i in 100:
  w.jobs.clear()
  w.dispatch()
  if w.jobs[0].kind>=3:break
 w.jobs[0].n=g.car
 w.enter_yard()
 w.tick(.1)
 if DisplayServer.get_name()!="headless":
  for i in 4:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../watch-yard.jpg")
 g.yard.view.position=w.marker.position+Vector3.RIGHT
 w.jobs[0].work=3.
 w.tick(.1)
 assert(not w.outside() and w.cleared==1)
 g.car=12
 g.player.position.z=w.center(12)
 g.stream_rooms()
 w.jobs=[{"n":12,"kind":1,"left":55.,"work":3.}]
 w.dispatch()
 assert(w.jobs.size()==2 and w.jobs[1].n==13)
 w.tick(.1)
 assert(w.cleared==2 and w.jobs.size()==1)
 w.breach(19)
 w.cut()
 assert(w.tail==30)
 w.cut()
 assert(w.tail==12 and w.threats.is_empty() and not g.loaded.has(13) and w.jobs.is_empty())
 w.dispatch()
 w.jobs[0].left=0
 w.tick(.1)
 assert(w.lost!="" and not g.running)
 for i in 3:await process_frame
 print("WATCH PASS")
 g.shutdown()
