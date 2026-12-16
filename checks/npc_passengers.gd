extends SceneTree
var game
var w
var errors:=0

func _initialize():
 call_deferred("_test")

func key(code:int):
 var ev:=InputEventKey.new()
 ev.physical_keycode=code
 ev.keycode=code
 ev.pressed=true
 game._input(ev)

func check(ok:bool,msg:String):
 if not ok:
  errors+=1
  push_error(msg)

func _test():
 seed(740134)
 game=load("res://train.tscn").instantiate()
 root.add_child(game)
 await process_frame
 key(KEY_ENTER)
 if game.intro!=null and game.intro.mode=="news":key(KEY_SPACE)
 if game.intro!=null and game.intro.mode=="run":key(KEY_ENTER)
 w=game.watch
 check(w.active,"Reached real Watch entry")
 if not w.active:
  quit(10)
  return
 w.requests.radio=3
 w.requests.ledger=3
 w.mission=4
 w.interval=999.
 w.next_intrusion=999.
 var count:=0
 var eligible:=0
 for n in range(1,31):
  for i in w.wave.slots(n):
   var base:String=w.story.passenger_code(n,i)
   check(w.story.bank.has(base+"A") and w.story.bank.has(base+"B"),"Every live seat has authored identity/dialogue")
   check(FileAccess.file_exists("res://audio/"+base+"A.ogg") and FileAccess.file_exists("res://audio/"+base+"B.ogg"),"Every live seat has both real audio assets")
   count+=1
   if not game.roster._passenger_data(n,i).is_empty():eligible+=1
 check(count==117 and eligible==114, "117 physical slots, 114 unique seated contacts, 3 primary aliases")
 game.car=8
 game.seated=false
 game.player.position=Vector3(0,.05,w.wave.passenger(8,0).z)
 game.stream_rooms()
 for i in 6:await physics_frame
 var key_id:="Pax_08_0"
 var passenger=game.roster.find_actor(key_id)
 check(passenger!=null and passenger.title=="Марат","Author-mapped speaker name at seat")
 if passenger==null:
  quit(11)
  return
 check(game.roster.prompt(key_id).contains("Марат") and game.roster.prompt(key_id).contains("Пассажир поезда"),"Contextual [E] caption includes actual name")
 var body:StaticBody3D=passenger.actor.get_node("PassengerTalkTarget")
 check(body.collision_layer==2 and body.collision_mask==0 and game.player.collision_mask&2==0,"Passenger target does not block movement")
 var line:=body.global_position-(game.cam as Camera3D).global_position
 game.yaw=atan2(-line.x,-line.z)
 game.pitch=asin(line.normalized().y)
 for i in 5:await physics_frame
 check(game.selected==key_id and "Марат" in game.tip.text,"Real player RayCast3D picks passenger and displays name")
 w.story.interrupt()
 w.story.data.queue.clear()
 w.story.data.question=""
 key(KEY_E)
 check(w.story.data.queue.size()==1 and w.story.data.queue.front().ids==["P081A"] and w.story.data.queue.front().slot==0,"Real E routes exact authored line A")
 key(KEY_E)
 check(w.story.data.queue.size()==1,"Repeated E cannot stack or interrupt cues")
 for i in 6:await process_frame
 check(game.voice.cue=="P081A" and game.voice.voice_channel=="near" and game.voice.stream!=null,"Real authored OGG starts in physical near channel")
 w.story.interrupt()
 w.story.data.queue.clear()
 w.cleared=1
 key(KEY_E)
 check(w.story.data.queue.size()==1 and w.story.data.queue.front().ids==["P081B"],"Cleared changed state uses authored line B")
 w.story.interrupt()
 w.story.data.queue.clear()
 w.requests.helper_state=1
 w.requests.neighbor=8
 w.story.data.request_slot=0
 key(KEY_E)
 check(w.story.data.queue.is_empty() and w.requests.helper_state==1,"Named C quest keeps ownership of active helper")
 w.requests.helper_state=0
 w.story.data.swap=[[8,0],[21,0]]
 var expected:String=w.story.bank[w.story.passenger_code(8,0)+"A"].who
 check(expected!="Марат" and game.roster.find_actor(key_id).title==expected,"Seat swap updates focused role without rebuilding hitbox")
 w.story.data.swap=[]
 game.car=9
 game.player.position=Vector3(0,.05,w.wave.passenger(9,0).z)
 game.stream_rooms()
 game.roster.step(0.)
 check(game.roster.find_actor(key_id)==null and game.roster.find_actor("Pax_09_0")!=null,"Streaming invalidates old wagon focus and registers new targets")
 game.car=12
 game.player.position=Vector3(0,.05,w.wave.passenger(12,0).z)
 game.stream_rooms()
 game.roster.step(0.)
 check(game.roster.find_actor("Pax_12_0")==null and game.roster.find_actor("Pax_12_1")==null,"Do not duplicate primary Kolya/Semyon offstage")
 w.story.data.swap=[[12,0],[8,0]]
 check(game.roster.find_actor("Pax_12_0").title=="Марат","Same-room swap can turn alias into eligible passenger")
 w.story.data.swap=[]
 check(game.roster.find_actor("Pax_12_0")==null,"Restoring primary alias disables previous aim collider")
 game.car=15
 game.player.position=Vector3(0,.05,w.wave.passenger(15,0).z)
 game.stream_rooms()
 game.roster.step(0.)
 check(game.roster.find_actor("Pax_15_0")==null,"Do not duplicate primary Sanka")
 w.story.speaker_slot=0
 w.story.play_line("P081A","Марат")
 check(game.voice.voice_channel!="near" and w.story.speaker_slot==-1,"Wrong identity never borrows visible slot location or mouth")
 var crew=game.roster.find_actor("Duty0")
 check(crew.title=="Лёша" and game.roster.prompt("Duty0").contains("дежурный"),"Moving role prompt is additive")
 print("Passenger E native QA: ",errors," failures; ",count," physical seats; ",eligible," generic E contacts; authored A/B, role swaps and streaming checked")
 quit(errors)
