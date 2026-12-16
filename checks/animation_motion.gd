extends SceneTree
# Run only under an explicitly isolated user profile; see animation_checks.md.
var game: Node3D
var failures:=0
var mug_samples:=0

func _initialize():
 call_deferred("_main")

func expect(condition: bool, label: String):
 if condition:return
 failures+=1
 push_error(label)

func key(k: Key) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=k
 event.keycode=k
 event.pressed=true
 game._input(event)

func lmb() -> void:
 var event:=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=true
 game._input(event)

func steps(n: int, watch_cup: bool=false) -> void:
 for i in n:
  await physics_frame
  game._physics_process(1./60.)
  if not watch_cup:continue
  var table: Node3D=game.loaded[15].get_node("Mug")
  var held: Node3D=game.hands.fps_mug
  expect(table.is_visible_in_tree()!=held.is_visible_in_tree(),"Exactly one player mug should be visible")
  mug_samples+=1

func find_mug() -> bool:
 var c: Node3D=game.loaded[15]
 for node in c.find_children("*","StaticBody3D",true,false):
  if node.get_meta("act","") not in ["cup","tea"]:continue
  var target: Vector3=node.global_position
  for x in [0.,-.26,.22,-.51,.44]:
   for dz in [0.,.48,-.48,.76,-.76,1.03,-1.03]:
    game.player.position=Vector3(x,.025,target.z+dz)
    game.player.velocity=Vector3.ZERO
    var d: Vector3=(game.player.position+Vector3.UP*1.61).direction_to(target)
    game.yaw=atan2(-d.x,-d.z)
    game.pitch=asin(d.y)
    await steps(2)
    game.aim.force_raycast_update()
    await steps(1)
    if game.selected in ["cup","tea"]:return true
 return false

func chita_boots() -> void:
 var intro: Node3D=game.intro
 intro.start()
 game.voice.stop_voice()
 var samples:=0
 for frame in range(0,707):
  intro.age=float(frame)/60.
  intro.walkers(1./60.)
  if frame<397 or frame%6!=0:continue
  for i in [6,7]:
   var actor: Node3D=intro.crowd[i]
   if not actor.visible or actor.position.x<3.31:continue
   var skeleton: Skeleton3D=actor.skeleton
   skeleton.force_update_all_bone_transforms()
   for k in ["Boot.L","Boot.R"]:
    var idx:=skeleton.find_bone(k)
    expect(idx>=0,"Station actor lacks an authored boot bone: "+k)
    if idx<0:continue
    var ankle:=skeleton.to_global(skeleton.get_bone_global_pose(idx).origin)
    expect(ankle.y>=.945,"Station crouch sank an ankle below the platform at frame %d"%frame)
    samples+=1
 expect(samples>=100,"Required station animation frames were not reached")
 print("ANIMATION station boot samples: ",samples)

func _main():
 var cfg:=OS.get_environment("DT_ANIMATION_QA_PROFILE").replace("\\","/").trim_suffix("/")
 var data:=OS.get_user_data_dir().replace("\\","/")
 if not cfg.is_absolute_path() or not data.to_lower().begins_with(cfg.to_lower()+"/") or "--animation-check" not in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
  push_error("Use the documented headless invocation with a separate APPDATA and DT_ANIMATION_QA_PROFILE.")
  quit(31)
  return

 game=load("res://train.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 game.set_process_input(false)
 game.set_process(false)
 game.set_physics_process(false)
 await process_frame
 await physics_frame
 chita_boots()
 game.intro.finish(false,true)
 game.voice.stop_voice()
 game.car=15
 game.stream_rooms()
 game.yaw=.22
 game.pitch=-.10
 await steps(4)

 var wants_mug:=await find_mug()
 expect(wants_mug,"The actual cup ray was not found in car 15")
 if wants_mug:
  key(KEY_E)
  await steps(54,true)
  expect(game.cup and game.hands.lift>.99,"Player cup did not reach the held pose")
  lmb()
  await steps(28,true)
  key(KEY_R)
  expect(game.hands.pending and not game.hands.returning,"Early R must not interrupt the original sip")
  await steps(150,true)
  var table: Node3D=game.loaded[15].get_node("Mug")
  expect(game.sips==1 and not game.cup and table.visible,"Sip and early R did not restore the single table mug")

 var curves: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://CreatureCurves.json"))
 expect(curves is Dictionary and curves.get("version",0)==1,"Creature runtime CC0 motion bank is missing or unreadable")
 print("ANIMATION mug samples: ",mug_samples,"; failures: ",failures)
 var result:=int(failures>0)
 game.queue_free()
 await process_frame
 quit(result)
