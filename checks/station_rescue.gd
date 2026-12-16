extends SceneTree
var g
var w
var s
var played=[]
var gpu=false
func _initialize():run.call_deferred()

func key(k):
 var e=InputEventKey.new()
 e.physical_keycode=k
 e.keycode=k
 e.pressed=true
 g._input(e)

func snap(tag):
 if not gpu:return
 s.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("res://../Rescue-"+tag+".jpg",.94)

func bind_game():
 g=current_scene
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 g.voice.spoken.connect(func(id):played.append(id))
 w=g.watch
 s=w.station

func retry():
 key(KEY_F9)
 for j in 12:
  await process_frame
  if current_scene and current_scene!=g and current_scene.watch.active:break
 bind_game()
 assert(s.phase=="ready" and s.near_exit())
 key(KEY_E)
 await physics_frame
 await process_frame
 s.tick(2.)
 assert(s.phase=="search" and s.left==300.)

func run():
 gpu=DisplayServer.get_name()!="headless"
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 await process_frame
 g.debug_station()
 bind_game()
 w.elapsed=719.5
 w.tick(.25)
 assert(s.phase=="")
 w.tick(.25)
 w.tick(.1)
 assert(s.phase=="arrival")
 for i in 45:
  g.voice.stop_voice()
  w.tick(1.)
 assert(s.phase=="ready" and g.chapter.stopped)
 key(KEY_R)
 key(KEY_E)
 await physics_frame
 await process_frame
 assert(s.phase=="opening")
 s.tick(1.81)
 var plan=s.layout.duplicate()
 var stock=w.stock.duplicate()
 var nav=s.nav
 for seed_value in 20:
  var order=nav.layout(seed_value)
  for i in 3:
   for j in i+1:
    var pt=nav.seat(order[i],j)
    if not nav.clear(nav.cell(pt)):print("BLOCKED ",pt)
    assert(nav.clear(nav.cell(pt)))
    assert(nav.path(pt,s.GATE).size()>1 and nav.path(s.GATE,pt).size()>1)
 await snap("facade")
 var start=s.enemies[0].pos
 key(KEY_ESCAPE)
 w.tick(12.)
 assert(s.left==300. and start==s.enemies[0].pos)
 key(KEY_ESCAPE)
 key(KEY_E)
 assert(s.phase=="search")
 s.left=.01
 s.tick(.009)
 assert(s.left>0.)
 s.tick(.001)
 assert(w.lost and s.left==0.)
 await retry()
 assert(plan==s.layout and stock==w.stock)
 w.health=1
 s.enemies[0].pos=s.GATE
 s.enemies[0].bite=0.
 s.tick(.1)
 assert(w.health==0 and w.lost)
 await retry()
 var save=load("res://Checkpoint.gd")
 var pop=w.population()
 assert(save.fetch_station_result(w.run_id)==null,"Failed attempts must not produce a victory record for this run")
 test_cover()
 var first_result={}
 var run_id_saved=w.run_id
 for run_id in 2:
  var p=s.p
  p.walker.position=Vector3(0,0,-1.92)
  p.walker.rotation.y=0.
  p.camera.rotation.x=.0
  s.tick(.05)
  await snap("hall")
  for i in ([0,1,2] if run_id==0 else [2,0,1]):
   var pt=nav.SPOTS[plan[i]]
   p.walker.position=pt+Vector3.BACK*.51
   p.camera.look_at(p.to_global(pt+Vector3.UP*1.38))
   s.tick(.01)
   key(KEY_E)
   print("FOUND ",s.found," slot ",plan[i])
   if i==0:
    p.walker.position=pt.lerp(Vector3(0,0,-4),.33)
    p.camera.look_at(p.to_global(pt+Vector3.UP*1.27))
    await snap("search")
   if run_id==0 and i==0 or s.found==6:
    p.walker.position=s.GATE
    p.camera.look_at(p.to_global(Vector3(0,1.4,0)))
    key(KEY_E)
    assert(s.phase=="search")
    for j in 390:
     # Isolate the queue from combat after testing lethal contact above.
     for mob in s.enemies:mob.stun=1.
     s.tick(.075)
     if j==70:await snap("escort")
     if s.boarder>=0 and s.boarded==0:
      assert(s.boarded<s.found)
      key(KEY_E)
      assert(s.phase=="search")
      p.walker.position=Vector3(s.GATE.x,0,15.11)
      s.tick(.001)
      assert(s.phase=="search","An early player must wait inside until everyone boards")
      p.walker.position=s.GATE
     if s.boarded==s.found:break
    for a in s.people:print(a.id," ",a.state," ",a.pos)
    assert(s.boarded==s.found)
  assert(s.boarded==6)
  s.left=.02
  p.walker.position=s.GATE
  key(KEY_E)
  assert(s.phase=="search" and w.population()==pop,"E from outside must not complete the rescue")
  p.walker.position=Vector3(s.GATE.x+.65,0,15.11)
  s.tick(.001)
  assert(s.phase=="search","Crossing beside the door must not count")
  p.walker.position=Vector3(s.GATE.x,0,15.07)
  s.tick(.001)
  assert(s.phase=="search","The player is still outside the threshold")
  # The first crossing takes place before expiration within the final simulation frame.
  # The faster retry must not replace the first run's persisted remaining time.
  s.left=.0005 if run_id==0 else 28.
  p.walker.position=Vector3(s.GATE.x,0,15.11)
  s.tick(.001)
  assert(s.phase=="epilogue" and w.population()==pop+6,"Crossing the threshold should instantly finish the rescue")
  var won_time=s.left
  var result=save.fetch_station_result(run_id_saved)
  assert(result is Dictionary and result.rescued.size()==6 and result.population==pop+6,"Result must persist before the cutscene")
  if run_id==0:first_result=result.duplicate(true)
  else:assert(result==first_result,"Retry must not replace the first completed result")
  if run_id==0:
   for i in 56:
    g.voice.stop_voice()
    s.tick(.5)
    if i==2:await snap("boarding")
    if i==10:await snap("tea")
    if i==33:await snap("departure")
   assert(played.count("S13_13")==1)
  else:key(KEY_SPACE)
  s.finish()
  assert(w.finished and w.population()==pop+6 and s.left==won_time)
  assert(save.fetch_station_result(run_id_saved)==result,"Finishing or skipping the movie must not rewrite the result")
  key(KEY_M)
  assert(w.chart.visible)
  key(KEY_ESCAPE)
  if run_id==0:await retry()
 await return_to_menu()
 continue_run(save)
 assert(g.watch.finished and g.watch.sheet.visible and not g.running,"Continue must open the saved result, not replay the rescue")
 assert(g.watch.station.rescued==first_result.rescued and save.fetch_station_result(run_id_saved)==first_result)
 await return_to_menu()
 g.debug_station()
 bind_game()
 assert(w.run_id!=run_id_saved and save.fetch_station_result(w.run_id)==null)
 for i in 50:
  g.voice.stop_voice()
  w.tick(1.)
 assert(s.phase=="ready" and not w.finished)
 w.checkpoint()
 var fresh_id=w.run_id
 assert(save.fetch_checkpoint().run_id==fresh_id)
 await return_to_menu()
 continue_run(save)
 assert(g.watch.run_id==fresh_id and g.watch.station.phase=="ready" and not g.watch.finished,"The old victory must not shadow a fresh run")
 assert(save.fetch_station_result(run_id_saved)==first_result)
 print("STATION PASS")
 g.shutdown()

func test_cover():
 var person=s.people[0]
 var mob=s.enemies[0]
 var previous=person.duplicate(true)
 var prior_pos=mob.pos
 var prior_stun=mob.stun
 var spot=Vector3(s.GATE.x,0,9.)
 var far=spot+Vector3.BACK*3.2
 var close=spot+Vector3.BACK*1.6
 mob.pos=spot+Vector3.RIGHT*1.3
 mob.stun=0.
 assert(s.clear_line(spot,mob.pos) and s.clear_line(spot,close),"Cover fixture needs an open sightline")
 for reason in ["close","stun","timeout"]:
  person.pos=spot
  person.state="follow"
  person.cover_cooldown=0.
  s.escort(.01,far)
  assert(person.state=="cover" and person.pos==spot and not s.lag.is_empty(),"A threatened survivor should duck and signal")
  if reason=="stun":mob.stun=1.
  if reason=="timeout":
   s.escort(4.98,far)
   assert(person.state=="cover","Cover must persist until the escape timeout")
  s.escort(.02,close if reason=="close" else far)
  assert(person.state=="follow","Survivor should resume: "+reason)
  mob.stun=0.
 person.clear()
 person.merge(previous)
 mob.pos=prior_pos
 mob.stun=prior_stun
 s.lag.clear()
 s.lag_time=0.
 s.queue.clear()
func return_to_menu():
 key(KEY_TAB)
 # QA adapter only: live Tab now enters pause; finished/lost Tab keeps its existing path.
 if is_instance_valid(g.get("pause_panel")) and g.pause_panel.visible:
  assert(current_scene==g and g.pause_panel.view==&"root" and g.pause_panel.active_action()==&"resume","Live Tab must show pause without abandoning the rescue")
  key(KEY_UP)
  assert(g.pause_panel.active_action()==&"title","Up from Resume reaches the title option")
  key(KEY_ENTER)
  assert(current_scene==g and g.pause_panel.view==&"confirm" and g.pause_panel.active_action()==&"cancel","Title requires explicit confirmation, cancel is safe default")
  key(KEY_DOWN)
  assert(g.pause_panel.active_action()==&"accept")
  key(KEY_ENTER)
 for i in 12:
  await process_frame
  if current_scene and current_scene!=g:break
 assert(current_scene!=g,"Tab must reload the menu")
 g=current_scene
 assert(g.intro!=null,"Menu should be available on return")

func continue_run(save):
 # Title hides Continue for generic --script runs. Use --resume-test to verify its actual menu action.
 if "--resume-test" in OS.get_cmdline_user_args():
  assert(13 in g.intro.menu_order,"The menu should present Continue")
  g.intro.choose(13)
 else:
  g.intro.finish(false,true)
  save.restore(g.watch,save.fetch())