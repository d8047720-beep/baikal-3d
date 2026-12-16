extends SceneTree
var game
func _initialize():go.call_deferred()
func go():
 game=load("res://train.tscn").instantiate()
 game.voice.take_directory_override="user://isolated_no_recordings"
 root.add_child(game)
 await process_frame
 assert(game.intro and game.intro.mode=="menu")
 game.intro.choose(0)
 var p:AudioStreamPlayer=game.intro.bulletin.audio
 var clip=p.stream
 assert(clip is AudioStreamWAV and absf(clip.get_length()-168.)<.001)
 assert(game.voice.resolve("n34").stream!=clip)
 AudioServer.add_bus()
 var idx=AudioServer.bus_count-1
 AudioServer.set_bus_name(idx,"QA_APPROVED_CAPTURE")
 var fx=AudioEffectCapture.new()
 fx.buffer_length=1.5
 AudioServer.add_bus_effect(idx,fx)
 p.bus=&"QA_APPROVED_CAPTURE"
 p.volume_db=-2.
 # In headless mode the actual Bulletin node is configured but does not
 # auto-start the device, so drive its real AudioStreamPlayer on Dummy.
 for at in [2.68,60.56,149.06]:
  fx.clear_buffer();p.play(at)
  var deadline=Time.get_ticks_msec()+2000
  while fx.get_frames_available()<10000 and Time.get_ticks_msec()<deadline:await process_frame
  var frames=fx.get_buffer(fx.get_frames_available())
  var e:=0.
  for x in frames:e+=x.length_squared()
  assert(frames.size()>=10000 and e>1.0 and p.get_playback_position()>at)
  print("APPROVED_PLAYBACK ",at," frames=",frames.size()," energy=",e)
 p.stop()
 print("APPROVED_LIVE_SOURCE ",clip.get_length()," seconds, no phone change")
 game.queue_free()
 await process_frame
 quit()
