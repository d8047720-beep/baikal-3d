extends SceneTree
# Do not run against user data; drives the actual station controller with isolated input events.
var g
var failures:=0
func _initialize():run.call_deferred()

func expect(ok,msg):
 print("OK " if ok else "FAIL ",msg)
 if not ok:failures+=1

func key(k):
 var ev:=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)

func mouse(delta):
 var ev:=InputEventMouseMotion.new()
 ev.relative=delta
 ev.screen_relative=delta
 g._input(ev)

func scope(on):
 var ev:=InputEventMouseButton.new()
 ev.pressed=on
 ev.button_index=MOUSE_BUTTON_RIGHT
 g._input(ev)

func run():
 if OS.get_environment("DT_MECH_APPDATA")=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(OS.get_environment("DT_MECH_APPDATA").replace("\\","/")+"/"):
  quit(2)
  return
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.debug_station()
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 var w=g.watch
 var s=w.station
 g.input_router.configure({"mouse_sensitivity":2.,"invert_vertical":true,"keys":{&"interact":KEY_U,&"item_return":KEY_O,&"flashlight":KEY_L}})
 w.elapsed=719.5
 w.tick(.25)
 w.tick(.25)
 w.tick(.1)
 for i in 45:
  g.voice.stop_voice()
  w.tick(1.)
 expect(s.phase=="ready" and s.near_exit(),"at station door")
 expect(g.objective_line.text.begins_with("U") and "O    " in w.status.text,"custom prompt U/O")
 key(KEY_E)
 expect(s.phase=="ready","old key does not open door")
 key(KEY_O)
 expect(w.stock[1]>=40 and w.stock[2]>=9,"reserve")
 key(KEY_U)
 await physics_frame
 await process_frame
 s.tick(1.81)
 expect(s.phase=="search","station search")
 var yaw=s.p.walker.rotation.y
 var pitch=s.p.camera.rotation.x
 mouse(Vector2(20,10))
 expect(is_equal_approx(s.p.walker.rotation.y,yaw-.088),"sensitivity x2")
 expect(is_equal_approx(s.p.camera.rotation.x,pitch+.044),"invert vertical")
 var prior=s.p.torch.visible
 key(KEY_L)
 expect(s.p.torch.visible!=prior,"rebound light")
 scope(true)
 expect(s.p.camera.fov==43.,"zoom")
 g._control_focus_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 expect(s.p.camera.fov==66.,"lost focus resets zoom")
 yaw=s.p.walker.rotation.y
 mouse(Vector2(40,0))
 expect(is_equal_approx(s.p.walker.rotation.y,yaw),"unfocused mouse")
 g._control_focus_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 mouse(Vector2(420,0))
 expect(is_equal_approx(s.p.walker.rotation.y,yaw),"first spike ignored")
 mouse(Vector2(10,0))
 expect(is_equal_approx(s.p.walker.rotation.y,yaw-.044),"mouse resumes")
 scope(true)
 key(KEY_ESCAPE)
 expect(paused and s.p.camera.fov==66.,"pause resets zoom")
 scope(false)
 key(KEY_ESCAPE)
 expect(not paused and s.p.camera.fov==66.,"resuming without stuck zoom")
 print("MECHANICS INPUT FAILURES ",failures)
 g.shutdown()
