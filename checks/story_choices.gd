extends SceneTree
# Story regressions run with a separate APPDATA profile.
var g
var w
var s
var fails=0

func _initialize():
 run.call_deferred()

func check(ok,msg):
 print("OK " if ok else "FAIL ",msg)
 if not ok:fails+=1

func press(k):
 var ev=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)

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
 w.requests.radio=2
 g.car=15
 g.player.position=Vector3(0,.05,w.center(15))
 g.stream_rooms()
 g.voice.stop_voice()
 press(KEY_H)
 check(not g.ui_on,"H hides nonessential HUD")
 s.complete("reaction")
 s.tick(.02)
 check(s.visible and s.active_choice(),"Sanka choice is visible")
 press(KEY_X)
 check(s.data.reaction=="end","X answers Sanka")
 s.interrupt()
 s.data.queue.clear()
 w.requests.ledger=3
 w.mission=4
 w.wave.done=true
 w.elapsed=720.
 s.data.flags["aftermath"]=true
 s.data.phase="live"
 s.complete("air")
 s.tick(.02)
 check(s.visible and s.active_choice(),"Nina choice is visible")
 var hold=s.data.seconds
 press(KEY_ESCAPE)
 await process_frame
 check(g._pause_panel_is_open() and paused,"Esc opens pause overlay")
 check(not s.is_visible_in_tree(),"choice hidden in pause")
 check(s.data.seconds==hold,"pause freezes answer clock")
 press(KEY_ESCAPE)
 await process_frame
 check(not paused and s.is_visible_in_tree(),"resuming restores answer")
 press(KEY_F5)
 check(w.Save.fetch_checkpoint()!=null,"F5 creates checkpoint")
 var old_id=g.get_instance_id()
 press(KEY_F9)
 for j in 35:
  await process_frame
  if current_scene and current_scene.get_instance_id()!=old_id and current_scene.watch.active:break
 g=current_scene
 g.set_process(false)
 g.set_physics_process(false)
 w=g.watch
 s=w.story
 check(g.get_instance_id()!=old_id and s.data.question=="air" and absf(hold-s.data.seconds)<.5,"F9 restores Nina and remaining answer time")
 if g.ui_on:press(KEY_H)
 s.tick(20.)
 print("HIDDEN HUD deadline state: ",s.data.phase," ",s.data.seconds," outcome ",s.data.outcome)
 check(s.data.outcome=="silent","20 seconds without input still reaches silence")
 s.interrupt()
 s.data.queue.clear()
 s.data.phase="list"
 s.complete("list")
 s.tick(.01)
 check(s.visible and s.active_choice(),"final signature choice is visible")
 press(KEY_Z)
 check(s.data.writer=="Дима","Z selects Dima")
 check(not g.ui_on,"profile HUD setting preserved")
 print("STORY CHECK ERRORS ",fails)
 if fails:
  quit(1)
  return
 g.shutdown()
