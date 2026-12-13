extends AudioStreamPlayer
var bank={}
var cue=""
var curves={}
var amplitude=[]
const LIP_FPS=30.

func _ready():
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
 cue=id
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
