extends RefCounted

const STATS=["health","weapon","stock","hits","people","caches","cleared","interval","next_intrusion","calm","stage","distance_run","elapsed","mission","warning","serial"]
const QUEST=["radio","clinic","ledger","repair","focus","gossip","call_in","neighbor","parcel_car","helper_state","helped","voice_id"]
const TRAIN=["car","yaw","pitch","power","blanket","repaired","checked","tea"]

static func path():
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("station_rescue.gd")):return "user://rail-station-check.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("station_walk.gd")):return "user://rail-station-walk-check.bin"
 if "--station-rescue-test" in OS.get_cmdline_user_args():return "user://rail-station-debug.bin"
 if "--spoons-test" in OS.get_cmdline_user_args():return "user://rail-spoons.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("spoons.gd")):return "user://rail-spoons-check.bin"
 if "--horde-test" in OS.get_cmdline_user_args():return "user://rail-horde-debug.bin"
 if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("horde_wave.gd")):return "user://rail-wave-check.bin"
 if "--script" in OS.get_cmdline_args():
  return "res://rail-sortie-test.bin" if Array(OS.get_cmdline_args()).any(func(a):return a.ends_with("sortie.gd")) else "res://rail-test.bin"
 return "user://rail-v1.bin"

static func fetch():
 var checkpoint=fetch_checkpoint()
 return checkpoint if checkpoint!=null else fetch_station_result()

# Only timestamp packets that Restore can actually read, including a matching
# evacuation result. A broken primary must not make its older backup look new.
static func newest_valid_mtime()->int:
 var source:={}
 var checkpoint=fetch_checkpoint(source)
 var run_id=checkpoint.get("run_id","") if checkpoint!=null else null
 fetch_station_result(run_id,source)
 return source.get("mtime",0)

static func fetch_checkpoint(source=null):
 for suffix in ["",".bak"]:
  var f=FileAccess.open(path()+suffix,FileAccess.READ)
  if not f:continue
  if f.get_length()<36 or f.get_length()>2000000:continue
  var checksum=f.get_buffer(32)
  var bytes=f.get_buffer(f.get_length()-32)
  if checksum!=hash_data(bytes):continue
  var data=bytes_to_var(bytes)
  if data is Dictionary and data.get("schema")==1:
   if source!=null:source.mtime=FileAccess.get_modified_time(path()+suffix)
   return data
 return null

static func result_path():
 return path()+".station-result"

static func valid_station_result(data):
 if not data is Dictionary or data.get("schema")!=1 or data.get("type")!="station_evacuation":return false
 var rescued=data.get("rescued")
 if not rescued is Dictionary or rescued.size()!=6:return false
 for id in rescued:
  if not id is String or not id.begins_with("K") or not id.substr(1).is_valid_int():return false
  if not rescued[id] is int or rescued[id]<1 or rescued[id]>30:return false
 var seconds=data.get("seconds")
 return data.get("layout") is Array and seconds is int and seconds>=0 and data.get("population") is int and data.get("repairs") is int and data.get("writer") is String and data.get("outcome_text") is String

static func fetch_station_result(run_id=null,source=null):
 for suffix in ["",".bak"]:
  var f=FileAccess.open(result_path()+suffix,FileAccess.READ)
  if not f or f.get_length()<36 or f.get_length()>2000000:continue
  var checksum=f.get_buffer(32)
  var bytes=f.get_buffer(f.get_length()-32)
  if checksum!=hash_data(bytes):continue
  var data=bytes_to_var(bytes)
  if valid_station_result(data) and (run_id==null or data.get("run_id","")==run_id):
   if source!=null:source.mtime=maxi(source.get("mtime",0),FileAccess.get_modified_time(result_path()+suffix))
   return data
 return null

static func save_station_result(data):
 if not valid_station_result(data):return false
 if fetch_station_result(data.get("run_id",""))!=null:return true
 var target=ProjectSettings.globalize_path(result_path())
 var bytes=var_to_bytes(data)
 if not write_packet(target+".tmp",bytes):return false
 if FileAccess.file_exists(target):
  if FileAccess.file_exists(target+".bak") and DirAccess.remove_absolute(target+".bak")!=OK:return false
  if DirAccess.rename_absolute(target,target+".bak")!=OK:return false
 return DirAccess.rename_absolute(target+".tmp",target)==OK

static func write_packet(target,bytes):
 var file=FileAccess.open(target,FileAccess.WRITE)
 if not file:return false
 file.store_buffer(hash_data(bytes))
 file.store_buffer(bytes)
 file.flush()
 var ok=file.get_error()==OK and file.get_position()==bytes.size()+32
 file.close()
 return ok

static func hash_data(bytes):
 var h=HashingContext.new()
 h.start(HashingContext.HASH_SHA256)
 h.update(bytes)
 return h.finish()

static func save(w):
 if not w.active or w.wave.busy() or w.lost or w.finished or w.outside() or w.console.mode!="":return false
 var g=w.game
 var data={"schema":1,"run_id":w.run_id,"length":w.LENGTH,"point":g.player.position,"jobs":w.jobs,"threats":[]}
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
 var retry=w.get_tree().has_meta("retry_station_checkpoint")
 if retry:w.get_tree().remove_meta("retry_station_checkpoint")
 w.run_id=data.get("run_id","")
 if not retry and w.show_station_result():return
 if not data.has("point"):return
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
