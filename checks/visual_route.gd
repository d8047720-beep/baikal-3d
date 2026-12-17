extends SceneTree
# Run with -- --menu --animation-check and an isolated APPDATA.
var g
var failures = []

func _initialize():
 run.call_deferred()

func frame(tag):
 for i in 5: await process_frame
 await RenderingServer.frame_post_draw
 var im = root.get_texture().get_image()
 if "--shots" in OS.get_cmdline_user_args():
  if im.save_png("user://visual-"+tag+".png") != OK: failures.append(tag+" save")
 im.resize(80,45)
 var low = 1.
 var high = 0.
 for y in range(5,40):
  for x in range(8,72):
   var lum = im.get_pixel(x,y).get_luminance()
   low = minf(low,lum)
   high = maxf(high,lum)
 if high-low < .04: failures.append(tag+" blank")
 print("VISUAL ",tag," ",low," ",high)

func run():
 if DisplayServer.get_name()=="headless" or "--menu" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 g.set_process_input(false)
 for i in 8: await physics_frame
 g.intro.start()
 g.intro.fade.color.a=0.
 await frame("chita")
 g.intro.finish(false)
 g.hud.hide()
 g.running=false
 for i in 4: await physics_frame
 for hour in [12.25,23.]:
  g.weather.elapsed=fposmod(hour-16.1,24.)*g.weather.DAY/24.
  g.weather.interval=0.
  g.weather.sample=.48
  g.running=true
  g.weather.tick(0.)
  g.running=false
  var energy=g.cam.environment.ambient_light_energy
  if hour==12.25 and energy<.3 or hour==23. and energy>.3: failures.append("light "+str(hour))
  await frame("interior-"+str(hour))
 g.chapter.preview_stop()
 g.running=true
 g.chapter.leave_train()
 await create_timer(.8).timeout
 for i in 8: await physics_frame
 await frame("platform")
 g.chapter.board_train()
 for i in 5: await physics_frame
 print("VISUAL failures ",failures)
 if failures.is_empty():g.shutdown()
 else:quit(1)
