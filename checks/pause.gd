extends SceneTree
# Real Godot events + the production scene, only in checks/pause.py's disposable copy.
var game
var failures:=0
var checks:=0

func _initialize():
 call_deferred("_run")

func normalized(path:String)->String:
 var clean:=path.replace("\\","/").simplify_path().trim_suffix("/")
 return clean.to_lower() if OS.get_name()=="Windows" else clean

func ck(ok:bool,label:String)->bool:
 checks+=1
 if not ok:
  failures+=1
  push_error("PAUSE CHECK: "+label)
 return ok

func frames(count:int=3)->void:
 for _i in range(count):await process_frame

func tap(code:Key)->void:
 for pressed in [true,false]:
  var event:=InputEventKey.new()
  event.physical_keycode=code
  event.keycode=code
  event.pressed=pressed
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  await frames(2)

func menu(view=&"root")->bool:
 return is_instance_valid(game.pause_panel) and game.pause_panel.visible and game.pause_panel.view==view

func select_row(action:StringName)->bool:
 if not game.pause_panel.buttons.has(action):return false
 var button:Button=game.pause_panel.buttons[action]
 if button.disabled:return false
 button.grab_focus()
 await tap(KEY_ENTER)
 return true

func checks_done()->void:
 print("PAUSE CHECK ",checks-failures,"/",checks)
 if failures>0:
  quit(1)
 else:
  paused=false
  await current_scene.shutdown()

func _run()->void:
 var game_dir:=normalized(ProjectSettings.globalize_path("res://"))
 var expected_game:=normalized(OS.get_environment("DT_PAUSE_CHECK_COPY"))
 var profile:=normalized(OS.get_environment("DT_PAUSE_CHECK_PROFILE"))
 if not (DisplayServer.get_name()=="headless" and expected_game==game_dir
   and not profile.is_empty() and normalized(OS.get_user_data_dir()).begins_with(profile+"/")
   and FileAccess.file_exists("res://.pause-check-copy")):
  push_error("Run checks/pause.py; this test would otherwise risk writing a real checkpoint.")
  quit(31)
  return

 change_scene_to_file("res://train.tscn")
 await frames(5)
 game=current_scene
 if not ck(is_instance_valid(game) and game.intro!=null and game.intro.mode=="menu","cold normal title"):
  await checks_done();return
 await tap(KEY_ENTER)
 await tap(KEY_SPACE)
 var chita=game.intro
 if not ck(chita!=null and chita.mode=="run","author skip reaches playable Chita"):
  await checks_done();return
 await tap(KEY_TAB)
 if not ck(menu() and paused and game.pause_panel.buttons[&"save"].disabled,"Chita is paused; saving unavailable"):
  await checks_done();return
 var timer:float=chita.remaining
 await tap(KEY_Q)
 await frames(20)
 ck(menu() and chita.remaining==timer,"Q is harmless and Chita timer stays frozen")
 await tap(KEY_ESCAPE)
 ck(not paused and chita.remaining<timer and chita.goal.visible,"resume restores Chita timer and HUD")
 await tap(KEY_ENTER)
 if not ck(game.intro==null and game.watch.active and game.running,"author handoff reaches playable train"):
  await checks_done();return

 game.voice.stop_voice()
 var authored_focus:int=game.watch.requests.focus
 game.watch.requests.focus=-1
 await tap(KEY_Q)
 ck(game.running and game.watch.requests.focus==0,"live Q remains objective cycling")
 game.watch.requests.focus=authored_focus
 await tap(KEY_ESCAPE)
 if not ck(menu() and paused and game.pause_panel.active_action()==&"resume","train opens the shared menu"):
  await checks_done();return
 var watch:float=game.watch.elapsed
 await tap(KEY_Q)
 ck(menu() and game.watch.elapsed==watch and not game.hud.visible,"no Q exit; train is still paused")
 await tap(KEY_DOWN)
 ck(game.pause_panel.active_action()==&"settings","keyboard can focus Settings")
 await tap(KEY_ENTER)
 ck(game._settings_are_open() and paused,"nested Settings keeps world frozen")
 await tap(KEY_ESCAPE)
 ck(menu() and paused and game.pause_panel.active_action()==&"settings","Settings returns focus to Pause")
 await tap(KEY_DOWN)
 await tap(KEY_ENTER)
 ck(menu(&"guide"),"separate controls page")
 await tap(KEY_TAB)
 ck(menu() and paused and game.pause_panel.active_action()==&"controls","Tab returns guide to Pause")
 ck(game.pause_panel.buttons[&"load"].disabled,"fresh game cannot load")
 ck(await select_row(&"save"),"invoke Save button")
 var before=game.watch.Save.fetch()
 if not ck(before!=null and not game.pause_panel.buttons[&"load"].disabled,"first save enables Load"):
  await checks_done();return
 var path:String=game.watch.Save.path()
 var bytes:=FileAccess.get_file_as_bytes(path)
 var id:int=game.get_instance_id()
 await select_row(&"load")
 ck(menu(&"confirm") and game.pause_panel.active_action()==&"cancel","Load confirmation defaults to Cancel")
 await tap(KEY_ENTER)
 ck(menu() and game.get_instance_id()==id and bytes==FileAccess.get_file_as_bytes(path),"cancelling Load leaves world and save intact")
 await select_row(&"load")
 await tap(KEY_DOWN)
 await tap(KEY_ENTER)
 for _i in range(45):
  await frames(1)
  if current_scene!=null and current_scene.get_instance_id()!=id and current_scene.watch.active:break
 if not ck(current_scene!=null and current_scene.get_instance_id()!=id and current_scene.watch.active,"confirmed Load resumes the saved train"):
  await checks_done();return
 game=current_scene
 await tap(KEY_ESCAPE)
 if not ck(await select_row(&"title"),"invoke Return to Main Menu"):
  await checks_done();return
 ck(menu(&"confirm") and game.pause_panel.active_action()==&"cancel","return requires explicit confirmation")
 await tap(KEY_ESCAPE)
 ck(menu() and bytes==FileAccess.get_file_as_bytes(path),"Escape cancels return without rewriting checkpoint")
 await select_row(&"title")
 await tap(KEY_DOWN)
 await tap(KEY_ENTER)
 await frames(10)
 ck(current_scene!=null and current_scene.intro!=null and current_scene.intro.mode=="menu" and not paused,"explicit return reopens original title")
 await checks_done()
