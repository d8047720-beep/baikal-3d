extends AudioStreamPlayer
var bank={}
signal spoken(id)
var cue=""
var curves={}
var amplitude=[]
const LIP_FPS=30.

var radio_bus=""
func _ready():
 if DisplayServer.get_name()!="headless":
  radio_bus="Intercom"+str(get_instance_id())
  var idx=AudioServer.bus_count
  AudioServer.add_bus()
  AudioServer.set_bus_name(idx,radio_bus)
  var low=AudioEffectLowPassFilter.new()
  low.cutoff_hz=4100.
  var high=AudioEffectHighPassFilter.new()
  high.cutoff_hz=220.
  AudioServer.add_bus_effect(idx,high)
  AudioServer.add_bus_effect(idx,low)
 var path="res://voice_motion.json"
 if FileAccess.file_exists(path):
  var source=JSON.parse_string(FileAccess.get_file_as_string(path))
  if typeof(source)==TYPE_DICTIONARY:curves=source

func clip(id):
 if not bank.has(id):
  bank[id]=AudioStreamOggVorbis.load_from_file("res://audio/"+id+".ogg")
 return bank[id]

func say(id):
 stop()
 var radio=id.begins_with("alarm") or id.begins_with("S03_0") or id.begins_with("S12_") or id in ["S02_09","S06_06","S11_12","S13_13","S13_14","invite","confirm","answer","departureTime","callout"]
 bus=radio_bus if radio and radio_bus!="" else "Master"
 cue=id
 spoken.emit(id)
 amplitude=curves.get(id,[])
 stream=clip(id)
 pitch_scale=1.
 if DisplayServer.get_name()!="headless":play()

# Interpolate the measured energy of this exact line, including silences.
func mouth():
 if not playing or stream_paused or amplitude.is_empty():return 0.
 var elapsed=get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
 var sample=maxf(0.,elapsed*LIP_FPS)
 var i=floori(sample)
 if i>=amplitude.size()-1:return 0.
 return lerpf(amplitude[i],amplitude[i+1],sample-i)*.01

func _exit_tree():
 if radio_bus!="":
  var idx=AudioServer.get_bus_index(radio_bus)
  if idx>0:AudioServer.remove_bus(idx)
