extends SceneTree
var fails:=0
var scene
var c
var out:=""
var speed:=3.0
var finished_signal:=false
func _initialize():
 call_deferred("_run")
func ck(ok:bool,msg:String):
 if not ok:
  fails+=1
  push_error(msg)
func k(key:Key) -> InputEventKey:
 var e:=InputEventKey.new()
 e.pressed=true
 e.physical_keycode=key
 return e
func snapshot(f:String):
 if out.is_empty() or DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var pic:=root.get_texture().get_image()
 if pic==null:ck(false,"screenshot "+f);return
 ck(pic.save_png(out+"/"+f+".png")==OK,"wrote "+f)
func enter():
 if has_meta("bulletin_seen"):remove_meta("bulletin_seen")
 c.input_event(k(KEY_ENTER))
 ck(c.mode=="news" and c.bulletin!=null,"Menu Enter begins Bulletin")
 return c.bulletin
func handoff(label:String):
 ck(c.mode=="run" and c.bulletin==null and c.eye.current,label+" transfers from news to the current Chita camera")
 ck(c.eye.position.distance_to(Vector3(6.6,2.56,17.4))<.1,label+" non-origin and playable camera")
 if label=="movie_natural" and OS.get_environment("DT_ONEFILM_MATCH")=="1":
  ck(c.fade.color.a<.01 and c.postroll_bridge!=null,label+" matching picture dissolves into real Chita rather than a flash")
  if c.postroll_bridge!=null:
   ck(c.postroll_bridge.texture.get_size()==Vector2(1280,720),label+" bridge has the final native-resolution frame")
   ck(c.postroll_bridge.mouse_filter==Control.MOUSE_FILTER_IGNORE,label+" bridge never blocks user input")
 else:
  ck(c.fade.color.a>.99 and c.postroll_bridge==null,label+" starts on black; no wrong shot or flash")
 ck(c.game.voice.cue=="CHITA_PA_ALERT" and c.game.voice.voice_channel=="station_pa" and c.game.voice.length_effect>4.,label+" produced station PA")
 ck(c.crowd[0].visible and c.fires.size()>0,label+" original crowd and station effects")
 var flakes=c.yard.flakes.position
 ck(flakes.distance_to(c.yard.to_local(c.eye.global_position)+Vector3.UP*3.)<.1,label+" particle location at player not origin")
 snapshot(label+"_first")
 print("HANDOFF ",label," c=",c.eye.position," scene=",c.mode," pa=",c.game.voice.stable_cue," length=",c.game.voice.length_effect," subtitle=",c.subtitle.text)
func launch_legacy():
 var b=enter()
 ck(b.film==null and (b.audio.stream is AudioStreamWAV) and absf(b.audio.stream.get_length()-168.)<.00002,"Original intro (approved PCM) fallback is 168 seconds")
 ck(b.audio.playing,"Original soundtrack begins playing in fallback")
 # Deterministic 24 fps test keeps real loaded audio but simulates only legacy game time.
 b.capture=true
 for j in range(1,4032):
  b.advance(1./24)
  if j==3920:
   ck(b.part==35,"Last legacy phone visual is still reached")
 b.advance(.10)
 handoff("legacy")
 for j in range(12):c.advance(1./24)
 ck(c.fade.color.a<.01 and c.remaining<26. and "ЧИТА" in c.status.text,"Station resumes after legacy")
 for key in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
  c.front()
  b=enter()
  b.advance(.5)
  c.input_event(k(key))
  if key==KEY_ESCAPE:ck(c.mode=="menu" and c.menu.visible and c.bulletin==null,"Esc returns to title")
  else:handoff("legacy_skip_"+str(key))
func launch_video(test:String):
 var b=enter()
 if b.film==null:
  ck(false,"Valid 90-second OGV did not start")
  return
 ck(b.audio.stream==null and not b.audio.playing,"No double/legacy voice under the film")
 b.film.finished.connect(func():finished_signal=true)
 var cap:=0.0
 var t0:=Time.get_ticks_msec()
 print("FILM_PATH ",b.film.stream.file," declared_profile=",OS.get_user_data_dir())
 while b.film!=null and b.film.stream_position<.30 and Time.get_ticks_msec()-t0<5000:
  await process_frame
 if b.film==null:
  ck(false,"Film falls back before first frame")
  return
 ck(b.film.stream_position>=.30,"Actual decoder time advances")
 ck(b.film.get_video_texture()!=null and b.film.get_video_texture().get_size().x>=320,"Decoded video texture visible")
 print("DECODED pos=",b.film.stream_position," texture=",b.film.get_video_texture().get_size())
 if test=="probe-final":
  while b.film!=null and b.film.stream_position<.85 and Time.get_ticks_msec()-t0<5000:await process_frame
  snapshot("film_first")
 if test=="movie-short":
  while b.film!=null and Time.get_ticks_msec()-t0<11_000:
   await process_frame
  ck(b.film==null and b.film_status=="fallback-short" and c.mode=="news" and b.audio.stream!=null and b.audio.playing,"Early OGV EOS returns to original 168-second intro without entering Chita")
  c.input_event(k(KEY_SPACE))
  handoff("short_fallback")
  return
 b.set_film_muted(true)
 ck(b.film.volume_db<-70. and not b.audio.playing,"Only real film is muted, fallback remains stopped")
 b.set_film_muted(false)
 ck(b.film.volume_db==0.,"Film unmutes")
 b.film.speed_scale=speed
 var seen_end:=false
 var seen_mid:=false
 while is_instance_valid(b) and c.mode=="news" and b.film!=null and Time.get_ticks_msec()-t0<int(90000.0/speed)+24000:
  cap=maxf(cap,b.film.stream_position)
  if not seen_mid and cap>=45.:
   snapshot("film_middle")
   seen_mid=true
  if not seen_end and cap>89.5:
   snapshot("film_tail")
   seen_end=true
  await process_frame
 ck(seen_mid and seen_end and cap>=89.45,"Decoded the full 90s movie; peak="+str(cap))
 ck(finished_signal,"VideoStreamPlayer emitted the real finished signal")
 print("NATURAL_EOS final_observed_stream_position=",cap," wall_ms=",Time.get_ticks_msec()-t0," speed=",speed," finished_signal=",finished_signal)
 handoff("movie_natural")
 for i in range(12):await process_frame
 await RenderingServer.frame_post_draw
 ck(c.postroll_bridge==null and c.fade.color.a<.01 and c.remaining<26. and "ЧИТА" in c.status.text,"Playable Chita after complete movie")
 snapshot("movie_station")
 for key in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
  c.front()
  b=enter()
  ck(b.film!=null,"Film is active at skip")
  c.input_event(k(key))
  if key==KEY_ESCAPE:ck(c.mode=="menu" and c.menu.visible and c.bulletin==null and b.film==null,"Esc returns and releases the active player")
  else:handoff("movie_skip_"+str(key))
func _run():
 out=OS.get_environment("DT_ONEFILM_OUT")
 print("USER_DIR ",OS.get_user_data_dir())
 var sandbox:=OS.get_environment("DT_ONEFILM_APPDATA").replace("\\","/").trim_suffix("/")
 var got_home:=OS.get_user_data_dir().replace("\\","/")
 if sandbox.is_empty() or not got_home.to_lower().begins_with(sandbox.to_lower()+"/"):
  push_error("QA refuses to use a shared or production profile")
  quit(2)
  return
 if not out.is_empty():
  var project_dir:=ProjectSettings.globalize_path("res://").replace("\\","/").trim_suffix("/").to_lower()
  var screenshots:=out.replace("\\","/").simplify_path().trim_suffix("/").to_lower()
  if not screenshots.is_absolute_path() or screenshots==project_dir or screenshots.begins_with(project_dir+"/"):
   push_error("QA screenshots require an absolute directory outside the game project")
   quit(2)
   return
 speed=clampf(OS.get_environment("DT_ONEFILM_SPEED").to_float(),1.,3.)
 var entry:String=ProjectSettings.get_setting("application/run/main_scene","res://train.tscn")
 scene=load(entry).instantiate()
 root.add_child(scene)
 current_scene=scene
 c=scene.intro
 if DisplayServer.get_name()!="headless":c.auto=true
 ck(c.mode=="menu" and c.menu.visible,"Standard entry point is the playable title")
 print("PUBLISH QA PROFILE ",OS.get_user_data_dir()," speed=",speed)
 var n34=scene.voice.resolve("n34")
 ck(n34.stream is AudioStreamOggVorbis and n34.source=="legacy" and n34.id=="n34","n34 resolves to the retained original OGG")
 ck(absf(n34.stream.get_length()-168.0)<.00001 and absf(float(n34.from)-160.89)<.00001 and absf(float(n34.length)-7.11)<.00001,"n34 exact timing 160.89..168.00")
 ck(scene.voice.resolve("CHITA_PA_ALERT").stream.get_length()>4.2,"PA archive resolves")
 var test:=OS.get_environment("DT_ONEFILM_CASE")
 print("CASE ",test)
 if test=="legacy":launch_legacy()
 else:await launch_video(test)
 scene.queue_free()
 await process_frame
 if DisplayServer.get_name()!="headless":await create_timer(.35).timeout
 print("ONEFILM_QA case=",test," fails=",fails)
 quit(int(fails>0))
