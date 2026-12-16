extends SceneTree
var g
var w
func _initialize():
 run.call_deferred()

func key(k):
 var ev=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)

func snap(tag):
 if "--shots" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("res://../../../raid-"+tag+".jpg",.96)

func depart(car):
 var watch=g.watch
 assert(watch.mission==5 and watch.sortie==null)
 watch.tick(4.)
 assert(watch.elapsed==180.)
 g.player.position.z=watch.center(g.car)
 key(KEY_B)
 assert(watch.sortie==null)
 g.car=car
 g.stream_rooms()
 g.player.position=Vector3(0,.01,watch.center(car)+watch.EXIT_Z)
 assert(watch.at_exit() and watch.exit_car()==car)
 key(KEY_E)
 assert(watch.sortie!=null)

func clear_path(s):
 assert(s.phase==4)
 g.weather.tick(.5)
 assert(g.yard.sun.light_energy<.04)
 s.eye.position=s.BOX+Vector3.RIGHT
 key(KEY_E)
 assert(not s.repair.visible)
 s.eye.position=Vector3(4.6,1.62,-280.)
 for b in s.blockers:
  for i in 2:
   s.aim_at(s.eye.position,b.p+Vector3.UP*1.25)
   var click=InputEventMouseButton.new()
   click.button_index=MOUSE_BUTTON_LEFT
   click.pressed=true
   g._input(click)
   g.watch.tick(.33)
 assert(s.remaining==0 and s.left==60.)
 s.eye.position=s.BOX+Vector3.RIGHT
 g.watch.tick(.1)
 assert(s.phase==1 and s.left==60.)

func run():
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 if "--resume-test" in OS.get_cmdline_user_args():
  assert(g.intro.menu_order[0]==13)
  key(KEY_ENTER)
  print("LOADED ",g.watch.mission," ",g.watch.elapsed)
  assert(g.watch.mission==4 and g.watch.elapsed>=180)
  g.watch.mission=1
  g.watch.elapsed=179.99
  g.watch.tick(.1)
  depart(0)
  key(KEY_ENTER)
  clear_path(g.watch.sortie)
  g.watch.tick(60.1)
  assert(g.watch.lost and not g.running)
  print("RETRY FILE ",g.watch.Save.fetch().mission)
  key(KEY_F9)
  for i in 12:await process_frame
  g=current_scene
  print("RELOADED ",g.watch.active," ",g.watch.mission," ",g.watch.lost," ",g.intro)
  assert(g.watch.sortie!=null and not g.watch.lost)
  key(KEY_ENTER)
  assert(g.watch.sortie.left==60.)
  g.watch.sortie.finish(true)
  print("RESUME PASS")
  g.shutdown()
  return
 if g.intro.choice==13:key(KEY_DOWN)
 key(KEY_ENTER)
 key(KEY_SPACE)
 key(KEY_ENTER)
 w=g.watch
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 w.requests.radio=3
 w.requests.ledger=3
 w.tick(.1)
 for i in 1798:w.tick(.1)
 assert(w.jobs.is_empty() and w.threats.is_empty() and w.mission==1)
 w.elapsed=179.97
 w.tick(.1)
 depart(15)
 var s=w.sortie
 assert(s!=null and s.crew.size()==5 and w.mission==2)
 for i in 8:assert(g.voice.clip("crew"+str(i)).get_length()>.5)
 for i in 171:
  w.tick(.1)
  if i in [24,68,114,124,145,170]:await snap(str(i))
 await snap("approach")
 clear_path(s)
 assert(s.left>=59.8)
 key(KEY_ESCAPE)
 var time=s.left
 w.tick(.1)
 assert(s.left==time)
 key(KEY_ESCAPE)
 s.eye.position=s.BOX+Vector3.RIGHT
 key(KEY_E)
 var r=s.repair
 assert(r.visible)
 key(KEY_SPACE)
 key(KEY_SPACE)
 await snap("board")
 for i in 12:
  r.selected=i
  for j in 4:
   if r.turns[i]%4==0:break
   key(KEY_SPACE)
 for i in 30:w.tick(.1)
 assert(r.stage==3)
 r.pull=1.
 r.dragging=true
 r.cursor=Vector2(1057,523)
 w.tick(.1)
 assert(s.phase==2 and s.eye.position.distance_to(s.BOX)<2.)
 await snap("back")
 s.eye.position=s.DOOR
 key(KEY_E)
 for i in 86:w.tick(.1)
 assert(w.mission==4 and w.cleared==1 and w.sortie==null)
 key(KEY_F5)
 print("SAVE ",w.Save.path()," ",w.note," ",w.Save.fetch().mission)
 assert(w.Save.fetch().mission==4)
 var original=FileAccess.get_file_as_bytes(w.Save.path())
 w.wave.done=true # Isolate arrival from the separately tested story battle.
 w.elapsed=719.99
 for frame in 80:
  g.voice.stop()
  w.tick(1.)
  if w.story.data.question=="list":w.story.choose(0)
  if w.station.phase=="ready":break
 assert(w.station.phase=="ready" and w.Save.fetch().shelters.size()==3)
 var file=FileAccess.open(w.Save.path(),FileAccess.WRITE)
 file.store_buffer(original)
 file.close()
 print("SORTIE PASS")
 g.shutdown()
