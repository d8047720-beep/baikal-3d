extends SceneTree
# Run with --headless --debug and -- --menu. Check the log for compiler warnings as well.
func _initialize():
 run.call_deferred()

func run():
 var game = load("res://train.tscn").instantiate()
 root.add_child(game)
 current_scene = game
 var failures = []
 for angle in [-PI/2.0, PI/2.0, PI, 0.0]:
  game.sign3("A", Vector3.ZERO, 0.1, angle)
  var actual = game.root.get_child(-1).transform.basis
  if not actual.is_equal_approx(Basis(Vector3.UP, angle)):
   failures.append("sign %s" % angle)
 for sample in [[0.0,"00:00"],[0.999,"00:59"],[1.0,"01:00"],[23.999,"23:59"]]:
  game.weather.hour = sample[0]
  if not game.weather.label().begins_with(sample[1]):
   failures.append(sample[1])
 var platform = game.intro
 for stereo in [true,false]:
  var source = AudioStreamWAV.new()
  source.format = AudioStreamWAV.FORMAT_16_BITS
  source.stereo = stereo
  var data = PackedByteArray()
  data.resize(404)
  source.data = data
  var clip = platform.whole_pcm16_loop(source)
  if clip.loop_end != (101 if stereo else 202) or clip.loop_begin != 0:
   failures.append("PCM loop")
 print("TYPE CHECK failures ", failures)
 await game.shutdown()
 if not failures.is_empty(): quit(1)
