extends SceneTree
var g
func _initialize():call_deferred("go")
func key(k):
 var e=InputEventKey.new()
 e.physical_keycode=k
 e.keycode=k
 e.pressed=true
 g._input(e)
func hold(n):
 for i in n:await process_frame
func go():
 var curves=JSON.parse_string(FileAccess.get_file_as_string("res://voice_motion.json"))
 var bank=JSON.parse_string(FileAccess.get_file_as_string("res://spoons.json"))
 assert(curves.size()==52+bank.size())
 for id in bank:assert(curves.has(id))
 var peak=0.
 for name in curves:
  var clip=AudioStreamOggVorbis.load_from_file("res://audio/"+name+".ogg")
  assert(clip!=null)
  peak=maxf(peak,absf(clip.get_length()-curves[name].size()/30.))
  assert(curves[name].max()>50)
 assert(peak<.04)
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 g.set_process_input(false)
 await hold(3)
 key(KEY_ENTER)
 var intro=g.intro
 assert(intro.mode=="news")
 intro.bulletin.capture=true
 for i in intro.bulletin.CUTS.size():
  intro.bulletin.t=intro.bulletin.CUTS[i]+.1
  await hold(2)
  assert(intro.bulletin.part==i)
 intro.bulletin.t=intro.bulletin.END-.01
 await hold(4)
 assert(intro.mode=="run" and intro.remaining>25.)
 intro.front()
 key(KEY_ENTER)
 assert(intro.mode=="run" and intro.bulletin==null)
 print("REPORT_OK")
 g.shutdown()
