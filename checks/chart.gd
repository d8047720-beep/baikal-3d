extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var c=load("res://RouteChart.gd").new()
 root.add_child(c)
 c.open(2.42)
 assert(c.places[1]=="Чита" and c.places[124]=="Владивосток")
 for i in range(2,125):assert(c.stations[i]>c.stations[i-1])
 for p in 2:
  if p==1:
   c.action(null,KEY_SPACE)
   assert(c.zoom>20)
  await process_frame
  if "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("res://../../../map-%d.jpg"%p,.95)
 var mouse=InputEventMouseButton.new()
 mouse.position=Vector2(703,401)
 mouse.pressed=true
 mouse.button_index=MOUSE_BUTTON_WHEEL_UP
 c.action(mouse,0)
 assert(c.zoom>26)
 mouse.button_index=MOUSE_BUTTON_LEFT
 c.action(mouse,0)
 var old=c.offset
 var motion=InputEventMouseMotion.new()
 motion.relative=Vector2(50,5)
 c.action(motion,0)
 assert(c.offset==old+motion.relative)
 c.action(null,KEY_0)
 assert(c.zoom==1 and c.offset==Vector2.ZERO)
 c.action(null,KEY_ESCAPE)
 assert(not c.visible)
 print("CHART PASS")
 quit()
