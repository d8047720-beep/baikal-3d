extends RefCounted

const STATS=["health","weapon","stock","hits","people","caches","cleared","interval","next_intrusion","calm","stage","distance_run","elapsed","mission","warning","serial"]
const QUEST=["radio","clinic","ledger","repair","focus","gossip","call_in","neighbor","parcel_car","helper_state","helped","voice_id"]
const TRAIN=["car","yaw","pitch","power","blanket","repaired","checked","tea"]

static func path():
 if "--station-rescue-test" in OS.get_cmdline_user_args():return "user://rail-station-debug.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("station_rescue.gd")):return "user://rail-station-check.bin"
 if "--spoons-test" in OS.get_cmdline_user_args():return "user://rail-spoons.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("spoons.gd")):return "user://rail-spoons-check.bin"
 if "--horde-test" in OS.get_cmdline_user_args():return "user://rail-horde-debug.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("horde_wave.gd")):return "user://rail-wave-check.bin"
 if "--script" in OS.get_cmdline_args():
  return "res://rail-sortie-test.bin" if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("sortie.gd")) else "res://rail-test.bin"
 return "user://rail-v1.bin"

static func fetch():
 for suffix in ["",".bak"]:
  var f=FileAccess.open(path()+suffix,FileAccess.READ)
  if not f:continue
  if f.get_length()<36 or f.get_length()>2000000:continue
  var checksum=f.get_buffer(32)
  var bytes=f.get_buffer(f.get_length()-32)
  if checksum!=hash_data(bytes):continue
  var data=bytes_to_var(bytes)
  if data is Dictionary and data.get("schema")==1:return data
 return null

static func hash_data(bytes):
 var h=HashingContext.new()
 h.start(HashingContext.HASH_SHA256)
 h.update(bytes)
 return h.finish()

static func save(w):
 if not w.active or w.wave.busy() or w.lost or w.finished or w.outside() or w.console.mode!="":return false
 var g=w.game
 var data={"schema":1,"length":w.LENGTH,"point":g.player.position,"jobs":w.jobs,"threats":[]}
 if w.station.phase!="":
  if w.station.phase!="ready":return false
  data.shelters=w.station.layout
 data.spoons=w.story.data
 data.wave_done=w.wave.done
 data.missing=w.wave.missing
 for k in STATS:data[k]=w.get(k)
 for k in QUEST:data[k]=w.requests.get(k)
 for k in TRAIN:data[k]=g.get(k)
 for enemy in w.threats:
  var e=enemy.duplicate()
  e.actor=null
  data.threats.append(e)
 var bytes=var_to_bytes(data)
 var target=ProjectSettings.globalize_path(path())
 var file=FileAccess.open(target+".tmp",FileAccess.WRITE)
 if not file:return false
 file.store_buffer(hash_data(bytes))
 file.store_buffer(bytes)
 file.flush()
 var ok=file.get_error()==OK and file.get_position()==bytes.size()+32
 file.close()
 if not ok:return false
 if FileAccess.file_exists(target):
  if FileAccess.file_exists(target+".bak") and DirAccess.remove_absolute(target+".bak")!=OK:return false
  if DirAccess.rename_absolute(target,target+".bak")!=OK:return false
 return DirAccess.rename_absolute(target+".tmp",target)==OK

static func restore(w,data):
 var g=w.game
 for k in STATS:w.set(k,data[k])
 for k in QUEST:w.requests.set(k,data[k])
 for k in TRAIN:g.set(k,data[k])
 w.wave.done=data.get("wave_done",false)
 w.wave.missing=data.get("missing",{})
 w.story.restore(data)
 w.jobs=data.jobs
 w.threats=data.threats
 g.player.position=data.point
 if not data.has("length"):
  g.player.position.z*=w.RATIO
  for enemy in w.threats:enemy.z*=w.RATIO
  if g.blanket==27:g.blanket=16
  if w.mission==2:w.mission=5
 g.stream_rooms()
 for n in g.loaded:
  if n>0:w.refresh(n)
 g.update_all()
 w.equip()
 g.voice.stop()
 g.announce("Рейс восстановлен    /    Вагон №%02d"%g.car,3.)
 if data.has("shelters"):w.station.restore(data.shelters)
 elif w.mission==2:w.start_sortie()
 elif w.mission==3:w.debrief()
