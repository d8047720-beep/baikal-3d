extends SceneTree
var g
var w
var s
var played=[]
func _initialize():
 run.call_deferred()

func drain():
 for i in 60:
  if s.data.question!="" or s.data.queue.is_empty():return
  g.voice.stop()
  s.tick(.05)
  if s.current!="":
   s.input_key(KEY_ENTER)

func visit(n):
 g.car=n
 g.player.position=Vector3(0,.05,w.center(n))
 g.stream_rooms()

func run():
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.intro.finish(false,true)
 g.set_process(false)
 g.set_physics_process(false)
 g.voice.spoken.connect(func(id):played.append(id))
 w=g.watch
 s=w.story
 var r=w.requests
 var clean=s.data.duplicate(true)
 for first in 2:
  s.data=clean.duplicate(true)
  visit(14)
  r.radio=1
  r.use("receiver")
  for channel in [first,1-first]:
   w.console.value=s.CHANNELS[channel]
   for j in 9:w.tick(.1)
  assert(r.radio==2 and s.data.channels==[first,1-first])
  drain()
  visit(15)
  r.use("sanka")
  drain()
  assert(s.data.question=="reaction")
  s.input_key(KEY_Z if first==0 else KEY_X)
  assert(r.radio==3 and s.data.reaction==["blame","end"][first])
  drain()
 visit(13)
 r.use("orlov")
 drain()
 r.use("route")
 assert(r.on_duty())
 w.chart.hide()
 w.mission=4
 w.elapsed=200.
 visit(16)
 for order in 2:
  r.clinic=false
  g.blanket=17 if order else -1
  r.use("doctor")
  assert(w.console.mode=="clinic")
  w.console.close(true)
  if order:
   assert(g.blanket==17)
   g.blanket=-1
   r.use("doctor")
  assert(r.clinic and g.blanket==16)
  drain()
 s.enqueue(["R01"])
 g.voice.stop()
 s.tick(.1)
 assert(s.current=="R01")
 w.breach(16)
 assert(s.current=="" and s.data.queue.front().ids.front()=="R01")
 w.remove_enemy(w.threats.front())
 drain()
 r.helper_state=2
 r.neighbor=16
 r.parcel_car=17
 s.data.request_slot=0
 w.checkpoint()
 var save=w.Save.fetch()
 assert(save.helper_state==2 and save.spoons.request_slot==0)
 save.erase("spoons")
 s.restore(save)
 assert(r.helper_state==2)
 w.wave.done=true
 for outcome in 4:
  visit(30 if outcome==3 else 14)
  played.clear()
  s.data=clean.duplicate(true)
  w.elapsed=720. if outcome==3 else 690.
  r.clinic=outcome==0
  if outcome==1:s.data.first=[29,"Рита"]
  s.aftermath()
  s.tick(.1)
  assert(r.helper_state==2)
  if outcome<3:
   s.connect_air()
   drain()
   assert(s.data.question=="air" and s.data.seconds==20.)
   if outcome==0 and DisplayServer.get_name()!="headless":
    s.queue_redraw()
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://../../../spoons-choice.jpg",.95)
   g.running=false
   s.tick(22.)
   g.running=true
   assert(s.data.seconds==20.)
   if outcome==2:s.tick(20.)
   else:s.input_key(KEY_Z if outcome==0 else KEY_X)
   drain()
   assert(s.data.phase=="heard")
  else:
   assert(s.portable)
   s.tick(13.)
  w.elapsed=720.
  s.tick(.1)
  drain()
  if outcome<3:
   assert(s.data.question=="list")
   s.input_key(KEY_Z if outcome==0 else KEY_X)
   drain()
  assert(s.data.phase=="station" and played.count("S13_13")==0 and s.departure_lines()[0]=="S13_13")
  assert(("S13_14" in s.departure_lines())==(outcome==0))
  assert(("S12_05" in played)==(outcome==0) and ("S12_09" in played)==(outcome==1))
  assert(s.data.outcome==["letter","manifest","silent","missed"][outcome])
  print("END ",s.data.outcome," ",s.data.writer)
 w.journey(.1)
 assert(w.station.phase=="arrival" and not w.finished)
 print("SPOONS PASS")
 g.shutdown()
