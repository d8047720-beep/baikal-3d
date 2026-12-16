extends SceneTree
var fails:=0
func _initialize():call_deferred("go")
func ok(v:bool,msg:String):
 if not v:fails+=1;push_error(msg)
func key(g,k):
 var e:=InputEventKey.new()
 e.physical_keycode=k;e.pressed=true
 g._input(e)
func go():
 var g=load("res://train.tscn").instantiate()
 g.voice.take_directory_override=ProjectSettings.globalize_path("res://fixture-no-takes")
 root.add_child(g)
 var c=g.intro
 if c==null:push_error("no station intro");quit(1);return
 c.start()
 var t:float=c.remaining
 var main_cue:String=g.voice.cue
 var target=Vector3(6.,0.,13.)
 c.eye.position=Vector3(6.,2.15,16.)
 c.eye.look_at(c.to_global(target+Vector3.UP*1.25))
 for i in 8:
  for actor in c.crowd:actor.hide()
  var actor=c.crowd[i]
  actor.position=target
  actor.show()
  c.update_station_actor(0.)
  ok(c.station_target==i and c.station_hint.text.begins_with(c.STATION_CAST[i][0]),"visible role "+str(i))
  key(g,KEY_E)
  ok(c.station_heard.has(i)==(i<6),"interaction for actor "+str(i))
  if i<6:ok(c.station_caption.text.contains(c.STATION_CAST[i][3]),"subtitle "+str(i))
  ok(g.voice.cue==main_cue and c.remaining==t and c.mode=="run","main dialogue or timer disturbed")
  c.clear_station_speech()
 for actor in c.crowd:actor.hide()
 c.crowd[8].position=target;c.crowd[8].show()
 ok(c.focused_station_actor()==-1,"infected offered a dialogue")
 c.near=true
 key(g,KEY_E)
 ok(c.mode=="boarding" and c.station_caption.text=="","boarding override")
 print("Station role path: ",fails," failures")
 quit(fails)
