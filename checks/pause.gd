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
 var phase:=OS.get_environment("DT_PAUSE_PHASE")
 if phase!="initial":
  ck(mix_ok(),"audio preferences survive restart")
  if ck(game.intro.choice==13,"Continue selected on restart"):
   await tap(KEY_ENTER)
   if phase=="rail":await check_rail_restart()
   else:await check_platform_restart()
  await checks_done();return
 await tap(KEY_V)
 ck(game.vol<-50. and game.voice.volume_db<-50.,"quick mute on title")
 await tap(KEY_V)
 ck(game.vol>-50. and game.voice.volume_db>-50.,"quick unmute on title")
 var audio_count:=0
 var invalid:=PackedStringArray()
 for name in DirAccess.get_files_at("res://audio"):
  var stream:AudioStream
  if name.ends_with(".ogg"):stream=AudioStreamOggVorbis.load_from_file("res://audio/"+name)
  elif name.ends_with(".wav"):stream=AudioStreamWAV.load_from_file("res://audio/"+name)
  else:continue
  audio_count+=1
  if stream==null or stream.get_length()<=0.:invalid.append(name)
 print("Audio files: ",audio_count)
 ck(audio_count>0 and invalid.is_empty(),"audio load and duration: "+str(invalid))
 await tap(KEY_ENTER)
 await tap(KEY_SPACE)
 var chita=game.intro
 if not ck(chita!=null and chita.mode=="run","author skip reaches playable Chita"):
  await checks_done();return
 await tap(KEY_TAB)
 if not ck(menu() and paused and not game.pause_panel.payload.save,"opening Chita pause blocks immediate save"):
  await checks_done();return
 await select_row(&"save")
 ck(menu(&"save_unavailable") and game._valid_chita_save()==null,"early save explains restriction without writing")
 await tap(KEY_ESCAPE)
 await select_row(&"load")
 ck(menu(&"empty") and not game.pause_panel.buttons.has(&"save"),"no checkpoints or unsafe save shortcut")
 await tap(KEY_ESCAPE)
 ck(chita.bed.bus==&"DT Effects" and chita.title_music.bus==&"DT Music" and AudioServer.get_bus_send(AudioServer.get_bus_index(chita.station_voice.bus))==&"DT Voice","platform audio routing")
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
 game.control_panel.draft.music_volume=.25
 game.control_panel.draft.effects_volume=.5
 game.control_panel.draft.voice_volume=.75
 game.control_panel.apply_button.grab_focus()
 await tap(KEY_ENTER)
 ck(mix_ok() and game.watch.elapsed==watch,"independent audio levels applied while paused")
 game.control_panel.draft.music_volume=1.
 await tap(KEY_ESCAPE)
 ck(mix_ok(),"discard unapplied audio change")
 ck(menu() and paused and game.pause_panel.active_action()==&"settings","Settings returns focus to Pause")
 await tap(KEY_DOWN)
 await tap(KEY_ENTER)
 ck(menu(&"guide"),"separate controls page")
 await tap(KEY_TAB)
 ck(menu() and paused and game.pause_panel.active_action()==&"controls","Tab returns guide to Pause")
 await select_row(&"load")
 ck(menu(&"empty") and game.pause_panel.buttons.has(&"save"),"fresh train offers safe save instead of load")
 await tap(KEY_ESCAPE)
 ck(await select_row(&"save"),"invoke Save button")
 var before=game.watch.Save.fetch()
 if not ck(before!=null and game.pause_panel.payload.load,"first save enables Load"):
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

func mix_ok()->bool:
 var levels={"music_volume":.25,"effects_volume":.5,"voice_volume":.75}
 for key in levels:
  var expected:float=levels[key]
  var idx:=AudioServer.get_bus_index(game.player_settings.MIX_NAMES[key])
  if idx<0 or game.player_settings.get_value(key)!=expected or not is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(idx)),expected):return false
 return true

func check_rail_restart()->void:
 if not ck(game.intro==null and game.watch.active and game.running,"cold load train"):return
 var rail:String=game.watch.Save.path()
 var original:=FileAccess.get_file_as_bytes(rail)
 await tap(KEY_ESCAPE)
 await select_row(&"title")
 await select_row(&"accept")
 await frames(10)
 game=current_scene
 if not ck(game.intro!=null and game.intro.choice==13,"return with Continue enabled"):return
 await tap(KEY_DOWN)
 ck(game.intro.choice==0,"select new game with existing train")
 await tap(KEY_ENTER)
 await tap(KEY_SPACE)
 var station=game.intro
 if not ck(station!=null and station.mode=="run","new game reaches Chita"):return
 for _i in range(1440):
  if game._can_save_chita():break
  await frames(1)
 if not ck(game._can_save_chita(),"quiet moment available on platform"):return
 await tap(KEY_ESCAPE)
 await select_row(&"save")
 var data=game._valid_chita_save()
 if not ck(data!=null and data.pos==station.pos and data.age==station.age,"write platform checkpoint"):return
 var path:String=game._chita_checkpoint().path()
 var first:=FileAccess.get_file_as_bytes(path)
 await select_row(&"save")
 ck(menu(&"confirm") and game.pause_panel.active_action()==&"cancel","overwrite requires confirmation")
 await tap(KEY_ENTER)
 ck(menu() and first==FileAccess.get_file_as_bytes(path),"cancel preserves checkpoint")
 await select_row(&"save")
 await select_row(&"accept")
 ck(menu() and first==FileAccess.get_file_as_bytes(path+".bak"),"overwrite rotates backup")
 ck(original==FileAccess.get_file_as_bytes(rail),"platform save preserves train")

func check_platform_restart()->void:
 var data=game._valid_chita_save()
 if not ck(data!=null and game.intro!=null and game.intro.mode=="run","cold load newer platform"):return
 var station=game.intro
 ck(station.pos.is_equal_approx(data.pos) and absf(station.remaining-(26.-data.age))<.2,"platform pose and countdown restored")
 ck(station.goal.visible and station.subtitle.text=="" and not paused,"HUD restored without repeating announcement")
 var path:String=game._chita_checkpoint().path()
 var original:=FileAccess.get_file_as_bytes(path)
 var rail:String=game.watch.Save.path()
 var train_bytes:=FileAccess.get_file_as_bytes(rail)
 var fallback:=OS.get_environment("DT_PAUSE_PHASE")=="fallback"
 var backup:=FileAccess.get_file_as_bytes(rail+".bak") if fallback else PackedByteArray()
 for slot in [&"rail",&"chita"]:
  await tap(KEY_ESCAPE)
  await select_row(&"load")
  if not ck(menu(&"loads") and game.pause_panel.buttons.has(slot),"choose slot "+slot):return
  await select_row(slot)
  ck(menu(&"confirm") and game.pause_panel.active_action()==&"cancel","safe default for "+slot)
  await tap(KEY_ESCAPE)
  ck(menu(&"loads") and game.pause_panel.active_action()==slot,"cancel restores slot focus")
  await select_row(slot)
  await select_row(&"accept")
  await frames(10)
  game=current_scene
  if slot==&"rail":
   if not ck(game.intro==null and game.watch.active,"explicit train overrides newer platform"):return
  else:
   ck(game.intro!=null and game.intro.mode=="run","explicit platform from train")
  ck(original==FileAccess.get_file_as_bytes(path) and train_bytes==FileAccess.get_file_as_bytes(rail) and (not fallback or backup==FileAccess.get_file_as_bytes(rail+".bak")),"load leaves both slots intact")
 if not fallback:return
 var bad:=FileAccess.open(path,FileAccess.WRITE)
 bad.store_string("truncated")
 bad.close()
 ck(game._valid_chita_save()!=null,"broken primary recovers backup")
