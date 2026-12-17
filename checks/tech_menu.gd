extends SceneTree
var g
func _initialize():go.call_deferred()
func go():
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await RenderingServer.frame_post_draw
 print("READY_MS ",Time.get_ticks_msec())
 for i in 6:
  await create_timer(1.).timeout
  print("FPS ",Engine.get_frames_per_second()," RAM ",OS.get_static_memory_usage())
 g.shutdown()
