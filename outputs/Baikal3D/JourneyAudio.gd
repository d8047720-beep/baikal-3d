extends Node
## Interior movement, door foley and moving winter air. Title visuals and sounds are independent.
const ROOT="res://audio/journey_sfx/"
const FOLEY=&"DT Journey foley"
const AIR=&"DT Journey air"
const ALARM=&"DT Journey alerts"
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

func bus(which: StringName) -> int:
 var idx=AudioServer.get_bus_index(which)
 if idx<0:
  AudioServer.add_bus()
  idx=AudioServer.bus_count-1
  AudioServer.set_bus_name(idx,which)
  AudioServer.set_bus_send(idx,&"Master")
  created.append(which)
 return idx

func clip(id: String) -> AudioStreamWAV:
 if not data.has(id):
  data[id]=AudioStreamWAV.load_from_file(ROOT+id+".wav")
 return data[id]

func bind(host):
 g=host
 live=DisplayServer.get_name()!="headless"
 previous=g.player.global_position
 bus(FOLEY)
 var alerts=bus(ALARM)
 AudioServer.set_bus_volume_db(alerts,-2.)
 g.watch.alarm.bus=ALARM
 var i=bus(AIR)
 air_eq.cutoff_hz=750.
 AudioServer.add_bus_effect(i,air_eq)
 for p in [air_player,foot,door]:add_child(p)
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
 air_player.volume_db=-80.

func _exit_tree():
 for id in created:
  var idx=AudioServer.get_bus_index(id)
  if idx>0:AudioServer.remove_bus(idx)

func in_game() -> bool:
 return is_instance_valid(g) and not g.intro and g.running and g.vol> -50 and not (g.watch.active and (g.watch.chart.visible)) and g.watch.console.mode==""

func tick(delta:float):
 if not is_instance_valid(g):return
 if not in_game():
  if air_player.playing:air_player.stop()
  return
 outside=bool(g.yard and g.yard.active) or g.chapter.mode=="walk"
 var humidity=clampf(float(g.weather.wind),0.,1.)
 var foreground=bool(g.voice.speaking() or g.watch.alarm.playing)
 var bridge=absf(fposmod(g.player.position.z+g.watch.LENGTH*.5,g.watch.LENGTH)-g.watch.LENGTH*.5)>g.watch.LENGTH*.42
 var target=-32.+humidity*5. if outside else -49.+humidity*5. if bridge else -57.+humidity*5.
 if foreground:target-=5.
 air_eq.cutoff_hz=lerpf(air_eq.cutoff_hz,2150. if outside else 920. if bridge else 560.,1.-exp(-delta*4.))
 air_player.volume_db=lerpf(air_player.volume_db,target,1.-exp(-delta*3.))
 if live and air_player.stream and not air_player.playing:air_player.play()

func movement(crouching:bool,running_feet:bool,point:Vector3=Vector3.INF):
 if not is_instance_valid(g):return
 var now:Vector3=g.player.global_position if point==Vector3.INF else point
 var shift=Vector2(now.x-previous.x,now.z-previous.z).length()
 previous=now
 if not in_game() or g.seated or shift<.002 or shift>.7:return
 var threshold=.72 if running_feet else .60 if crouching else .66
 step_distance+=shift
 if step_distance<threshold:return
 step_distance=fmod(step_distance,threshold)
 steps_played+=1
 var join=absf(fposmod(now.z+g.watch.LENGTH*.5,g.watch.LENGTH)-g.watch.LENGTH*.5)>g.watch.LENGTH*.41
 last_surface="snow" if outside else "metal" if join or g.car==0 or g.car==25 else "wood"
 foot.stream=clip("step_%s_%d"%[last_surface,1+steps_played%3])
 foot.pitch_scale=[.97,1.03,1.0][steps_played%3]
 foot.volume_db=-18. if running_feet else -24. if crouching else -20.
 if g.voice.speaking():foot.volume_db-=2.
 if live and foot.stream:foot.play()

func panel(at:Vector3, opens:bool):
 if not in_game():return
 door_events+=1
 door.global_position=at
 door.stream=clip("door_open" if opens else "door_close")
 door.pitch_scale=1.02 if opens else .95
 if live and door.stream:door.play()

