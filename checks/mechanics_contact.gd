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
 g.intro.finish(false,true)
 g.set_process(false)
 g.set_physics_process(false)
 g.set_process_input(false)
 var w=g.watch
 var door=g.doors[15]
 var mid=door.global_position.z
 g.player.position=Vector3(0,.05,mid+.53)
 g.car=15
 for mass in [false,true]:
  for shut in [true,false]:
   door.position.x=0. if shut else 1.81
   await physics_frame
   w.wave.state=w.wave.ACTIVE if mass else w.wave.IDLE
   w.health=100
   w.hurt_lock=0.
   w.breach(16,mass)
   var t=w.threats.back()
   t.x=0.
   t.z=mid-.53
   t.bite=.002
   if mass:t.rise=0.
   var ray=PhysicsRayQueryParameters3D.create(Vector3(0,1.1,t.z),Vector3(0,1.1,mid+.53),1)
   var obstacle=g.get_world_3d().direct_space_state.intersect_ray(ray)
   expect((obstacle.get("collider")==door)==shut,"physics confirms door shut "+str(shut))
   w.advance_enemies(.016)
   expect(w.health==(100 if shut else 88 if mass else 86),"door shut "+str(shut)+" mass "+str(mass)+" hp "+str(w.health))
   g.cam.global_transform=Transform3D(Basis.IDENTITY,Vector3(0,1.12,mid+.53))
   w.weapon=0
   w.resolve_attack()
   expect(t.hp==(100 if shut else 65),"player bat respects door "+str(shut)+" mass "+str(mass))
   w.remove_enemy(t)
  w.health=100
  w.hurt_lock=0.
  w.breach(15,mass)
  var superposed=w.threats.back()
  superposed.x=0.
  superposed.z=g.player.position.z
  superposed.bite=0.
  if mass:superposed.rise=0.
  w.advance_enemies(.016)
  expect(w.health==(88 if mass else 86),"overlap in open doorway mass "+str(mass))
  w.remove_enemy(superposed)
 w.wave.state=w.wave.IDLE
 print("MECHANICS CONTACT FAILURES ",failures)
 g.shutdown()
