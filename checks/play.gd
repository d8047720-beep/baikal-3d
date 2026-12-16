extends SceneTree
var g
var w
func _initialize():
 run.call_deferred()
func press(k):
 var ev=InputEventKey.new()
 ev.physical_keycode=k
 ev.keycode=k
 ev.pressed=true
 g._input(ev)
func snap(id):
 for i in 6:await process_frame
 if "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("res://../../../ride-"+id+".jpg",.92)
func hear():
 for i in 45:
  g.voice.stop()
  w.story.tick(.1)
  if w.story.data.question=="reaction":press(KEY_X)
  elif w.story.current!="":press(KEY_ENTER)
func visit(n,z):
 g.car=n
 g.seated=false
 g.sitmix=0
 g.stream_rooms()
 g.player.position=Vector3(0,.01,w.center(n)+z)
 g.yaw=0.
 g.pitch=-.1
func run():
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 await process_frame
 if g.intro.choice==13:press(KEY_DOWN)
 press(KEY_ENTER)
 assert(g.intro.mode=="news")
 press(KEY_SPACE)
 press(KEY_ENTER)
 w=g.watch
 visit(15,3.54)
 await snap("start")
 press(KEY_SPACE)
 for i in 42:await physics_frame
 await snap("tea")
 assert(g.selected=="sanka")
 press(KEY_E)
 press(KEY_SPACE)
 await snap("stand")
 var tasks:Array=w.requests.tasks()
 var receiver_task:bool=false
 for task in tasks:
  if task[1]==14 and task[2]=="receiver" and not str(task[4]).is_empty():receiver_task=true
 print("RADIO TARGET ",w.requests.radio," action=receiver remaining=",receiver_task," prompt=",w.requests.prompt_line)
 assert(w.requests.radio==1 and receiver_task and not w.requests.prompt_line.is_empty())
 visit(14,3.)
 await snap("dining")
 g.selected="receiver"
 press(KEY_E)
 await snap("radio")
 for step in 2:
  w.console.value=w.console.target
  for i in 9:w.tick(.1)
 assert(w.requests.radio==2)
 visit(15,3.54)
 g.selected="sanka"
 press(KEY_E)
 hear()
 visit(13,1.58*w.RATIO)
 g.selected="orlov"
 press(KEY_E)
 hear()
 g.player.position.x=-1.05
 var target=w.requests.locate("route",13)
 var diff=target-g.cam.global_position
 g.yaw=atan2(-diff.x,-diff.z)
 g.pitch=asin(diff.normalized().y)
 for i in 6:await physics_frame
 print("MAP TARGET ",g.selected)
 assert(g.selected=="route")
 press(KEY_E)
 await snap("chart")
 assert(w.chart.visible and w.requests.on_duty())
 press(KEY_ESCAPE)
 visit(14,3.)
 w.dispatch(2,14)
 g.player.position.z=w.center(14)
 press(KEY_E)
 await snap("wire")
 press(KEY_1)
 press(KEY_1+w.console.order.find(0))
 await snap("wire2")
 press(KEY_ESCAPE)
 w.finish_job(w.jobs[0])
 visit(17,6.)
 await snap("berth")
 visit(15,3.54)
 g.timer=0.
 w.requests.call_in=0.
 w.tick(.1)
 assert(w.requests.helper_state==1)
 visit(15,-6.)
 press(KEY_C)
 assert(w.requests.helper_state==2)
 visit(16,6.)
 await snap("parcel")
 assert(is_instance_valid(w.requests.parcel))
 press(KEY_C)
 assert(w.requests.helper_state==3)
 visit(15,-6.)
 press(KEY_C)
 assert(w.requests.helped==1)
 visit(15,3.54)
 w.breach(15)
 w.breach(15)
 press(KEY_2)
 await snap("rush")
 w.attack()
 await snap("shot")
 for t in w.threats.duplicate():w.remove_enemy(t)
 w.dispatch(3,18)
 press(KEY_B)
 await snap("yard")
 print("PLAY PASS")
 g.shutdown()
