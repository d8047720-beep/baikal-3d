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

func run():
 var g=load("res://train.tscn").instantiate()
 root.add_child(g)
 await process_frame
 var visible_menu:Array=g.intro.menu_order.duplicate()
 if 16 in visible_menu:
  assert(g.intro.has_method("open_about_page") and visible_menu.slice(-4)==[0,8,16,6])
  visible_menu.erase(16)
 assert(visible_menu.slice(-3)==[0,8,6])
 print("WATCH TITLE preserved New/Settings/Exit with independently tested About slot")
 if DisplayServer.get_name()!="headless":
  for i in 12:await process_frame
  root.get_texture().get_image().save_jpg("res://../../../ride-menu.jpg")
 if g.intro.choice==13:press(g,KEY_DOWN)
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
 var start_delay=w.interval
 for i in 2000:w.tick(.1)
 assert(w.interval==start_delay and w.threats.is_empty() and w.jobs.is_empty() and w.requests.helper_state==0)
 press(g,KEY_M)
 assert(w.chart.visible and not w.requests.on_duty())
 press(g,KEY_ESCAPE)
 for id in ["sanka","receiver","sanka","orlov","route"]:
  g.car={"sanka":15,"receiver":14,"orlov":13,"route":13}[id]
  g.player.position.z=w.center(g.car)
  g.stream_rooms()
  g.selected=id
  press(g,KEY_E)
  if id=="receiver":tune(g)
  for line in 36:
   g.voice.stop()
   w.story.tick(.1)
   if w.story.data.question=="reaction":press(g,KEY_Z)
   elif w.story.current!="":press(g,KEY_ENTER)
 assert(w.chart.visible and w.requests.on_duty())
 press(g,KEY_ESCAPE)
 g.car=15
 g.player.position=Vector3(-.02,.05,3.54)
 g.stream_rooms()
 g.selected="driver"
 press(g,KEY_E)
 assert(w.requests.repair==0)
 w.requests.quiet=0.
 w.breach(15)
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
 g.selected="driver"
 press(g,KEY_E)
 assert(w.requests.repair==2 and w.requests.ledger==3)
 g.car=16
 g.player.position.z=w.center(16)
 g.stream_rooms()
 g.blanket=-1
 g.selected="doctor"
 press(g,KEY_E)
 tune(g)
 assert(w.requests.clinic)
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
 w.finish_job(w.jobs[0])
 for i in 9:w.breach(19)
 press(g,KEY_X)
 press(g,KEY_X)
 w.tick(.1)
 assert(w.tail==30 and w.threats.size()==9 and not w.lost)
 for t in w.threats.duplicate():w.remove_enemy(t)
 w.mission=4
 w.interval=.01
 w.calm=0.
 w.requests.quiet=0.
 w.tick(.1)
 assert(w.jobs.size()==1 and w.interval>=105.)
 var delay=w.interval
 for i in 100:w.tick(.1)
 assert(w.interval==delay and w.jobs.size()==1)
 for job in w.jobs.duplicate():w.finish_job(job)
 w.wave.done=true # Isolate arrival from the separately tested story battle.
 w.elapsed=719.99
 for frame in 80:
  g.voice.stop()
  w.tick(1.)
  if w.story.data.question=="list":w.story.choose(0)
  if w.station.phase=="ready":break
 assert(w.station.phase=="ready" and g.chapter.stopped and g.running and not w.lost)
 press(g,KEY_M)
 assert(w.chart.visible and w.chart.progress==5.)
 press(g,KEY_ESCAPE)
 for i in 3:await process_frame
 w.station.phase=""
 w.finished=false
 g.running=true
 for n in w.people:w.people[n]=0
 w.people[30]=1
 w.breach(1)
 w.threats[0].spread=0
 w.tick(.1)
 assert(w.population()==0 and w.lost=="Весь поезд заражён")
 print("WATCH PASS")
 g.shutdown()
