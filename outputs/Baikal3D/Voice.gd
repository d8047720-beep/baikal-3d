extends AudioStreamPlayer
var bank={}

func clip(id):
 if not bank.has(id):
  bank[id]=AudioStreamOggVorbis.load_from_file("res://audio/"+id+".ogg")
 return bank[id]

func say(id):
 stop()
 stream=clip(id)
 pitch_scale=1.07
 if id.begins_with("driver"):pitch_scale=.84
 elif id.begins_with("orlov") or id=="go":pitch_scale=.93
 elif id.begins_with("semen"):pitch_scale=.89
 elif id.begins_with("kolya"):pitch_scale=1.13
 elif id in ["tea1","tea3","plate0","drawing0"]:pitch_scale=.99
 elif id=="alert":pitch_scale=1.
 elif id in ["hurry","run","last","shutter"]:pitch_scale=1.16
 if DisplayServer.get_name()!="headless":play()
