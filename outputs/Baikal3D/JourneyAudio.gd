extends Node
## Interior movement, door foley and moving winter air. Title visuals and sounds are independent.
const ROOT="res://audio/journey_sfx/"
const FOLEY=&"DT Journey foley"
const AIR=&"DT Journey air"
const ALARM=&"DT Journey alerts"
const EFFECTS=&"DT Effects"
const WorldGuide=preload("res://WorldGuide.gd")
var g
var shake=0.
var previous=Vector3.ZERO
var step_distance=0.
var steps_played=0
var door_events=0
var last_surface="wood"
var outside=false
var air_player=AudioStreamPlayer.new()
var foot=AudioStreamPlayer.new()
var door=AudioStreamPlayer3D.new()
var air_eq=AudioEffectLowPassFilter.new()
var data={}
var created=[]
var live=false
var air_gate=AudioStreamPlayer3D.new()
var guide=WorldGuide.new()
var acoustic="inside"
var dialogue_duck=0.
var paused=false
var previous_outside=false

func bus(which: StringName) -> int:
 var idx=AudioServer.get_bus_index(which)
 if idx<0:
  AudioServer.add_bus()
  idx=AudioServer.bus_count-1
  AudioServer.set_bus_name(idx,which)
  created.append(which)
 AudioServer.set_bus_send(idx,EFFECTS if AudioServer.get_bus_index(EFFECTS)>=0 else &"Master")
 return idx

func clip(id: String) -> AudioStreamWAV:
 if not data.has(id):
  data[id]=AudioStreamWAV.load_from_file(ROOT+id+".wav")
 return data[id]

func bind(host):
 g=host
 live=DisplayServer.get_name()!="headless"
 previous=g.player.global_position
 guide.bind(host)
 bus(FOLEY)
 var alerts=bus(ALARM)
 AudioServer.set_bus_volume_db(alerts,-2.)
 g.watch.alarm.bus=ALARM
 var i=bus(AIR)
 air_eq.cutoff_hz=750.
 AudioServer.add_bus_effect(i,air_eq)
 for p in [air_player,foot,door,air_gate]:add_child(p)
 air_gate.bus=AIR
 air_gate.unit_size=1.6
 air_gate.max_distance=7.
 air_gate.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 air_gate.attenuation_filter_cutoff_hz=1750.
 air_gate.attenuation_filter_db=-8.
 air_gate.volume_db=-80.
 air_player.bus=AIR
 foot.bus=FOLEY
 door.bus=FOLEY
 door.unit_size=2.2
 door.max_distance=13.
 door.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 door.volume_db=-18.
 var wind=clip("air_winter_loop")
 if wind:
  wind.loop_mode=AudioStreamWAV.LOOP_FORWARD
  wind.loop_begin=0
  wind.loop_end=wind.data.size()/2
  air_player.stream=wind
  air_gate.stream=wind
 air_player.volume_db=-80.

func stop_sounds():
 live=false
 for player in [air_player,air_gate,foot,door]:
  player.stop()
  player.stream=null

func _exit_tree():
 for id in created:
  var idx=AudioServer.get_bus_index(id)
  if idx>0:AudioServer.remove_bus(idx)

func in_game() -> bool:
 return is_instance_valid(g) and not g.intro and g.running and g.vol> -50 and not (g.watch.active and (g.watch.chart.visible or g.watch.sortie!=null)) and g.watch.console.mode=="" and g.chapter.mode in ["","walk"]

func near_seam(z:float)->float:
 var half_length:float=g.watch.LENGTH*.5
 return roundf((z-half_length)/g.watch.LENGTH)*g.watch.LENGTH+half_length

func tick(delta:float):
 if not is_instance_valid(g):return
 guide.tick(delta) # Visual orientation is independent of audio, including mute.
 var suspended:=not in_game()
 if suspended!=paused:
  paused=suspended
  if suspended:
   foot.stop()
   door.stop()
   step_distance=0.
  air_player.stream_paused=suspended
  air_gate.stream_paused=suspended
 if suspended:return
 outside=bool(g.yard and g.yard.active) or g.chapter.mode=="walk"
 if outside!=previous_outside:
  previous_outside=outside
  step_distance=0.
  previous=g.yard.view.global_position if outside and g.yard and g.yard.active else g.player.global_position
 var humidity=clampf(float(g.weather.wind),0.,1.)
 var foreground=bool(g.voice.speaking() or g.watch.alarm.playing)
 dialogue_duck=move_toward(dialogue_duck,1. if foreground else 0.,delta*(6. if foreground else 1.9))
 var seam:=near_seam(g.player.position.z)
 var distance:=absf(g.player.position.z-seam)
 var leak:=1.-smoothstep(.72,3.8,distance)
 acoustic="outdoors" if outside else "vestibule" if leak>.5 else "inside"
 var target=-32.+humidity*5. if outside else -57.+humidity*5.
 target-=dialogue_duck*5.
 var due=-75. if outside or not g.power and g.tunnel>0. else lerpf(-75.,-42.+humidity*4.,leak)-dialogue_duck*7.
 air_eq.cutoff_hz=lerpf(air_eq.cutoff_hz,2150. if outside else lerpf(590.,1280.,leak),1.-exp(-delta*4.))
 air_player.volume_db=lerpf(air_player.volume_db,target,1.-exp(-delta*3.))
 air_gate.volume_db=lerpf(air_gate.volume_db,due,1.-exp(-delta*5.))
 air_gate.global_position=Vector3(0.,1.40,seam)
 if live and air_player.stream and not air_player.playing:air_player.play()
 if live and air_gate.stream:
  if not outside and leak>.04 and not air_gate.playing:air_gate.play(1.71)
  elif air_gate.playing and air_gate.volume_db< -67. and (outside or leak<=.04):air_gate.stop()

func floor_type(point:Vector3,external:bool)->String:
 if external:return "snow"
 var car_at:=clampi(roundi(15.-point.z/g.watch.LENGTH),0,30)
 return "metal" if absf(near_seam(point.z)-point.z)<.87 or car_at in [0,25] else "wood"

func movement(crouching:bool,running_feet:bool,point:Vector3=Vector3.INF):
 if not is_instance_valid(g):return
 var now:Vector3=g.player.global_position if point==Vector3.INF else point
 var shift=Vector2(now.x-previous.x,now.z-previous.z).length()
 previous=now
 if not in_game() or g.seated or shift>.7:
  step_distance=0.
  return
 if shift<.002:return
 var threshold=.72 if running_feet else .60 if crouching else .66
 step_distance+=shift
 if step_distance<threshold:return
 step_distance=fmod(step_distance,threshold)
 steps_played+=1
 var external=bool(g.yard and g.yard.active) or g.chapter.mode=="walk"
 last_surface=floor_type(now,external)
 foot.stream=clip("step_%s_%d"%[last_surface,1+steps_played%3])
 foot.pitch_scale=[.97,1.03,1.0][steps_played%3]
 foot.volume_db=-15.8 if running_feet else -23.6 if crouching else -17.5
 if last_surface=="metal":foot.volume_db-=.65
 foot.volume_db-=dialogue_duck*4.0
 if live and foot.stream:foot.play()

func panel(at:Vector3, opens:bool):
 if not in_game():return
 door_events+=1
 door.global_position=at
 door.stream=clip("door_open" if opens else "door_close")
 door.pitch_scale=1.02 if opens else .95
 if live and door.stream:door.play()

