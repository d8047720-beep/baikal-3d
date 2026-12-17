extends RefCounted
## A versioned, separately stored snapshot of the walkable Chita II platform.
## A quiet save preserves progression and pose; it never restarts a heard cue.
const VERSION := 1
const KIND := "chita_platform"
const MAX_BYTES := 262144
const ACTOR_FLOATS := ["pace","previous_speed","dodge","pack_lag","stride_blend","balance","npc_drive","npc_turn","clock","brow","phoneme","fixation","blink_in","blink_phase","breath_mix","hair_lag","last_turn","expression_delta"]
const ACTOR_VECTORS := ["previous","gaze","neck_lag"]

static func path()->String:
 if "--script" in OS.get_cmdline_args():return "user://chita-station-v1-test.bin"
 return "user://chita-station-v1.bin"

static func _num(v,lo:float,hi:float)->bool:
 return (v is float or v is int) and is_finite(float(v)) and float(v)>=lo and float(v)<=hi

static func _vec(v,limit:float)->bool:
 return v is Vector3 and v.is_finite() and maxf(maxf(absf(v.x),absf(v.y)),absf(v.z))<=limit

static func _quat(v)->bool:
 return v is Quaternion and v.is_finite() and absf(v.length_squared()-1.)<.08

static func _xf(v,limit:float)->bool:
 return v is Transform3D and _vec(v.origin,limit) and _vec(v.basis.x,4.) and _vec(v.basis.y,4.) and _vec(v.basis.z,4.) and v.basis.determinant()>.001

static func _motion_record(row)->bool:
 if not row is Dictionary or not _xf(row.get("root"),100.) or not row.get("visible") is bool:return false
 if not row.get("rng") is int or not row.get("detail") is bool:return false
 if not row.get("headwear") is Array or row.headwear.size()!=2 or not row.headwear[0] is bool or not row.headwear[1] is bool:return false
 if not row.get("state") is Dictionary:return false
 var state:Dictionary=row.state
 for key in ACTOR_FLOATS:
  if not _num(state.get(key),-64.,64.):return false
 for key in ACTOR_VECTORS:
  if not _vec(state.get(key),100.):return false
 for key in ["eyes","dart"]:
  var v=state.get(key)
  if not v is Vector2 or not v.is_finite() or v.length()>8.:return false
 if row.get("pack")!=null and not _xf(row.pack,8.):return false
 if not row.get("anchors") is Dictionary or row.anchors.size()>2:return false
 for key in row.anchors:
  if key not in [".L",".R"] or not _vec(row.anchors[key],1400.):return false
 if not row.get("bones") is Array or row.bones.is_empty() or row.bones.size()>160:return false
 for bone in row.bones:
  if not bone is Array or bone.size()!=3 or not _vec(bone[0],8.) or not _quat(bone[1]) or not _vec(bone[2],4.) or minf(minf(bone[2].x,bone[2].y),bone[2].z)<=.001:return false
 return true

static func valid(data)->bool:
 if not data is Dictionary or data.get("schema")!=VERSION or data.get("kind")!=KIND:return false
 if not _num(data.get("age"),.38,24.) or not _num(data.get("time"),0.,TAU):return false
 if not data.get("saved_unix_sec") is int or not _num(data.saved_unix_sec,1577836800.,4102444800.):return false
 var pos=data.get("pos")
 if not _vec(pos,24.) or not _num(pos.x,2.5199,8.7401) or not _num(pos.y,.9499,1.2411) or not _num(pos.z,-19.9001,20.0001):return false
 if not _num(data.get("yaw"),-PI,PI) or not _num(data.get("pitch"),-1.34001,1.34001):return false
 if not _xf(data.get("eye"),25.) or data.eye.origin.distance_to(pos+Vector3.UP*1.61)>.10:return false
 if not _num(data.get("distance"),0.,140.) or not _num(data.get("foot"),0.,.881):return false
 if not _num(data.get("watched"),0.,float(data.age)+.001) or not data.get("witnessed") is bool or data.witnessed!=(float(data.watched)>=.42):return false
 if not data.get("rng") is int or not _num(data.get("bed_time"),0.,360.) or not _num(data.get("bed_db"),-80.,-12.):return false
 if not data.get("status") is String or data.status.length()>160 or not data.get("goal") is String or data.goal.length()>160:return false
 if not data.get("heard") is Array or data.heard.size()>6:return false
 var ids:Dictionary={}
 for id in data.heard:
  if not id is int or id<0 or id>=6 or ids.has(id):return false
  ids[id]=true
 for field in ["gesture_mix","gesture_mouth","gesture_target"]:
  if not data.get(field) is Dictionary or data[field].size()>8:return false
  for i in data[field]:
   if not i is int or i<0 or i>=8:return false
   if field=="gesture_target":
    if not _vec(data[field][i],1400.):return false
   elif not _num(data[field][i],0.,1.001):return false
 if not data.get("crowd") is Array or data.crowd.size()!=11:return false
 for row in data.crowd:
  if not _motion_record(row):return false
 for i in [8,9,10]:
  var p:Vector3=data.crowd[i].root.origin
  if Vector2(pos.x-p.x,pos.z-p.z).length()<1.25:return false
 return true

static func can_save(intro)->bool:
 if not is_instance_valid(intro) or intro.mode!="run" or intro.auto or intro.postroll_bridge!=null:return false
 if not is_instance_valid(intro.game) or intro.game.intro!=intro or intro.game.watch.active:return false
 if intro.age<.38 or intro.age>24. or intro.danger>0. or intro.last_call:return false
 var v=intro.game.voice
 if v.left>.001 or v.speaking() or not v.script_queue.is_empty() or intro.caption_time>.001 or intro.subtitle.text!="":return false
 if intro.station_speaker>=0 or intro.station_seconds>0. or intro.station_voice.playing or intro.fx.playing or intro.steps.playing:return false
 if intro.crowd.size()!=11:return false
 for i in [8,9,10]:
  var p:Vector3=intro.crowd[i].position
  if Vector2(intro.pos.x-p.x,intro.pos.z-p.z).length()<1.25:return false
 return true

static func _runner_record(actor)->Dictionary:
 var state:Dictionary={}
 for key in ACTOR_FLOATS:state[key]=actor.get(key)
 for key in ACTOR_VECTORS:state[key]=actor.get(key)
 for key in ["eyes","dart"]:state[key]=actor.get(key)
 var bones:Array=[]
 var sk:Skeleton3D=actor.skeleton
 for b in sk.get_bone_count():bones.append([sk.get_bone_pose_position(b),sk.get_bone_pose_rotation(b),sk.get_bone_pose_scale(b)])
 return {"root":actor.transform,"visible":actor.visible,"anchors":actor.anchors.duplicate(),"state":state,"rng":actor.motion_rng.state,
  "pack":actor.pack.transform if is_instance_valid(actor.pack) else null,"bones":bones,"detail":actor.lid_detail,
  "headwear":[actor.headwear.visible if is_instance_valid(actor.headwear) else false,actor.distant_cap.visible if is_instance_valid(actor.distant_cap) else false]}

static func capture(intro)->Dictionary:
 if not can_save(intro):return {}
 var crowd:Array=[]
 for actor in intro.crowd:crowd.append(_runner_record(actor))
 var heard:Array=intro.station_heard.keys()
 heard.sort()
 var data={"schema":VERSION,"kind":KIND,"saved_unix_sec":int(Time.get_unix_time_from_system()),"age":intro.age,"time":fposmod(intro.time,TAU),"pos":intro.pos,
  "yaw":wrapf(intro.yaw,-PI,PI),"pitch":intro.pitch,"eye":intro.eye.transform,"distance":intro.distance,"foot":intro.foot,
  "watched":intro.watched,"witnessed":intro.witnessed,"heard":heard,
  "gesture_mix":intro.station_gesture_mix.duplicate(),"gesture_mouth":intro.station_gesture_mouth.duplicate(),"gesture_target":intro.station_gesture_target.duplicate(),
  "rng":intro.rng.state,"bed_time":maxf(0.,intro.bed.get_playback_position()),"bed_db":intro.bed.volume_db,"status":intro.status.text,"goal":intro.goal.text,"crowd":crowd}
 return data if valid(data) else {}

static func compatible(intro,data)->bool:
 if not valid(data) or intro.crowd.size()!=data.crowd.size():return false
 for i in intro.crowd.size():
  if intro.crowd[i].skeleton.get_bone_count()!=data.crowd[i].bones.size():return false
 return true

static func restore_crowd(intro,data)->void:
 for i in intro.crowd.size():
  var actor=intro.crowd[i]
  var row:Dictionary=data.crowd[i]
  actor.transform=row.root
  actor.visible=row.visible
  actor.anchors=row.anchors.duplicate()
  for key in row.state:actor.set(key,row.state[key])
  actor.motion_rng.state=row.rng
  if is_instance_valid(actor.pack) and row.pack!=null:actor.pack.transform=row.pack
  actor.lid_detail=row.detail
  for mesh in actor.details:mesh.visible=row.detail
  if is_instance_valid(actor.headwear):actor.headwear.visible=row.headwear[0]
  if is_instance_valid(actor.distant_cap):actor.distant_cap.visible=row.headwear[1]
  var sk:Skeleton3D=actor.skeleton
  for b in row.bones.size():
   var pose:Array=row.bones[b]
   sk.set_bone_pose_position(b,pose[0])
   sk.set_bone_pose_rotation(b,pose[1])
   sk.set_bone_pose_scale(b,pose[2])

static func _hash(bytes:PackedByteArray)->PackedByteArray:
 var ctx:=HashingContext.new()
 ctx.start(HashingContext.HASH_SHA256)
 ctx.update(bytes)
 return ctx.finish()

static func _read(p:String):
 var file:=FileAccess.open(p,FileAccess.READ)
 if not file or file.get_length()<=32 or file.get_length()>MAX_BYTES:return null
 var checksum:=file.get_buffer(32)
 var bytes:=file.get_buffer(file.get_length()-32)
 file.close()
 if checksum!=_hash(bytes):return null
 var data=bytes_to_var(bytes)
 return data if valid(data) else null

static func fetch():
 var data=_read(path())
 return data if data!=null else _read(path()+".bak")

static func newest_valid_mtime()->int:
 var data=fetch()
 return data.saved_unix_sec if data!=null else 0

static func save(intro)->bool:
 var packet:=capture(intro)
 if packet.is_empty():return false
 var bytes:=var_to_bytes(packet)
 if bytes.size()+32>MAX_BYTES:return false
 var target:=ProjectSettings.globalize_path(path())
 var backup:=target+".bak"
 var tmp:=target+"."+Crypto.new().generate_random_bytes(8).hex_encode()+".tmp"
 var file:=FileAccess.open(tmp,FileAccess.WRITE)
 if not file:return false
 file.store_buffer(_hash(bytes))
 file.store_buffer(bytes)
 file.flush()
 var ok:=file.get_error()==OK and file.get_position()==bytes.size()+32
 file.close()
 if ok and FileAccess.file_exists(target):
  if _read(target)!=null:
   if FileAccess.file_exists(backup):ok=DirAccess.remove_absolute(backup)==OK
   if ok:ok=DirAccess.rename_absolute(target,backup)==OK
  else:
   # Never rotate a corrupt primary over the last valid backup.
   ok=DirAccess.remove_absolute(target)==OK
 if ok:ok=DirAccess.rename_absolute(tmp,target)==OK
 if not ok and FileAccess.file_exists(tmp):DirAccess.remove_absolute(tmp)
 return ok
