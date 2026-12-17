extends SceneTree
# Select another activity before the previous dialogue finishes.
var g
var w
var s
var played=[]
var errors=0

func _initialize():
 run.call_deferred()

func visit(n):
 g.car=n
 g.player.position=Vector3(0,.05,w.center(n))
 g.stream_rooms()

func drain():
 for i in 90:
  if s.data.question!="" or s.data.queue.is_empty():return
  g.voice.stop()
  s.tick(.05)
  if s.current!="":s.input_key(KEY_ENTER)

func check(ok,msg):
 print("OK " if ok else "FAIL ",msg)
 if not ok:errors+=1

func run():
 if "--spoons-test" not in OS.get_cmdline_user_args() or OS.get_environment("DT_STORY_APPDATA")=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(OS.get_environment("DT_STORY_APPDATA").replace("\\","/")+"/"):
  push_error("Use an isolated APPDATA, DT_STORY_APPDATA and --spoons-test.")
  quit(2)
  return
 set_meta("spoons_started",true)
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.intro.finish(false,true)
 g.set_process(false)
 g.set_physics_process(false)
 w=g.watch
 s=w.story
 var r=w.requests
 g.voice.spoken.connect(func(id):played.append(id))
 visit(15)
 r.use("sanka")
 g.voice.stop()
 s.tick(.02)
 check(played.has("S02_01"),"tea conversation starts")
 r.use("sanka")
 visit(14)
 r.use("receiver")
 for channel in [0,1]:
  w.console.value=s.CHANNELS[channel]
  for j in 9:w.tick(.1)
 check(r.radio==2 and s.data.channels==[0,1],"two recorded channels")
 visit(15)
 r.use("sanka")
 drain()
 check(s.data.question=="reaction","Sanka question appears")
 played.clear()
 s.input_key(KEY_X)
 drain()
 print("After Sanka's answer: ",played)
 check(played.has("S04_12") and not played.has("S02_11") and not played.has("waiter"),"do not send Dima to the receiver a second time")
 visit(14)
 drain()
 print("Back at the radio: ",played)
 check(not played.has("S03_09"),"do not request the second channel again")
 check(s.data.channels==[0,1],"both transcripts remain available")
 r.use("receiver")
 drain()
 check(played.has("S03_13"),"manual response remains available")
 print("ORDER ERRORS ",errors)
 if errors:
  quit(1)
  return
 g.shutdown()
