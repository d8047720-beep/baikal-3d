extends AudioStreamPlayer

signal spoken(id)

# Keep legacy effect IDs and time-locked bulletin audio intact. This is the
# explicit, verified archive ID mapping used by Voice Studio, not a heuristic.
const ARCHIVE=["alert","run","hurry","last","go","safe","tea0","tea1","tea2","tea3","tea4",
 "kolya0","kolya1","kolya2","semen0","semen1","semen2","orlov0","orlov1","orlov2","orlov3",
 "orlov4","orlov5","orlov6","orlov7","orlov8","driver0","driver1","driver2","driver3","driver4",
 "plate0","drawing0","roof","shutter","saved","air0","air1","air2","berth","warm","platform30",
 "ask0","ask1","ask2","arrive0","arrive1","letter20","gate","station21","receipt21","kettle21"]
const WIRED=["n34","S01_02","S01_03","S12_01","S12_05","S12_06","S12_09","S12_13",
 "S13_01","S13_03","S13_05","S13_10","S13_11","S13_13","S13_14",
 "S12_02","S12_03","S12_04","S12_10","S13_02","S13_04","S13_06","S13_09","S13_12"]
const CONTEXT_WIRED=["duty_boris_dark","duty_boris_job","duty_boris_tunnel","duty_boris_wait","duty_egor_dark","duty_egor_job","duty_egor_tunnel","duty_egor_wait","duty_fedor_dark","duty_fedor_job","duty_fedor_tunnel","duty_fedor_wait","duty_lesha_dark","duty_lesha_job","duty_lesha_tunnel","duty_lesha_wait","duty_pavel_dark","duty_pavel_job","duty_pavel_tunnel","duty_pavel_wait","duty_vitya_dark","duty_vitya_job","duty_vitya_tunnel","duty_vitya_wait","orlov_req_blanket_carry_main","orlov_req_blanket_find_main","orlov_req_driver_cab_twospoons","orlov_req_nina_twospoons","orlov_req_route"]
const POLISHED_VOICE_IDS=["K12","Lalert","Larrive1","Ldriver3","Lgo","Llast","Lletter20","Lorlov3","Lplate0","Lsemen0","Lshutter","NPC_TIKHON_01","P153B","S01_06","S01_07","S06_08","S07_12","S08_03","S09_05","S11_09","S12_05","S12_09","S12_12","S12_13","S13_10","S13_12","S13_13","ST01_02","ST01_03","ST01_04","ST01_05","n0","n12","n31","outro"]
const PHONE_IDS=["phone_ring","phone_keypad","phone_connect","phone_end"]
const RADIO_IDS=["radio_squelch","radio_confirm"]
const ROUTES={"near":&"DT In-world speech","ui":&"DT Personal speech","radio":&"DT Radio voice","phone":&"DT Phone voice","phone_fx":&"DT Phone buttons","radio_fx":&"DT Radio effects","station_pa":&"DT Station PA"}
const LIP_FPS=30.
var bank={}
var pack={}
var cue=""
var stable_cue=""
var voice_source="missing"
var voice_channel="ui"
var curves={}
var amplitude=[]
var near=AudioStreamPlayer3D.new()
var phone_fx=AudioStreamPlayer.new()
var radio_fx=AudioStreamPlayer.new()
var take_directory_override=""
var pack_directory_override=""
var listener_body: PhysicsBody3D
var script_queue: Array[Dictionary]=[]
var left=0.
var spatial_mix=-2.
var occlusion=0.
var length_effect=0.
var source_time=0.
var regex:=RegEx.new()
var take_regex:=RegEx.new()

func _ready():
 regex.compile("^[a-zA-Z0-9_]{1,48}$")
 take_regex.compile("^[a-zA-Z0-9_]{1,48}_T[0-9]{2,6}\\.wav$")
 reload_voice_pack()
 var path="res://voice_motion.json"
 if FileAccess.file_exists(path):
  var source=JSON.parse_string(FileAccess.get_file_as_string(path))
  if typeof(source)==TYPE_DICTIONARY:curves=source
 curves.merge(JSON.parse_string(FileAccess.get_file_as_string("res://station_motion.json")))
 _install_buses()
 near.bus=ROUTES.near
 near.top_level=true
 near.unit_size=2.1
 near.max_distance=23.0
 near.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 near.attenuation_filter_cutoff_hz=3900.
 near.attenuation_filter_db=-16.
 near.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
 add_child(near)
 add_child(phone_fx)
 add_child(radio_fx)
 phone_fx.bus=ROUTES.phone_fx
 radio_fx.bus=ROUTES.radio_fx

func _install_buses():
 _make_bus(ROUTES.near,-.5)
 _make_bus(ROUTES.ui,-.5)
 _make_bus(ROUTES.radio,-1.7,210.,4400.)
 _make_bus(ROUTES.phone,-2.2,330.,3300.)
 _make_bus(ROUTES.phone_fx,-2.8,120.,6100.)
 _make_bus(ROUTES.radio_fx,-3.3,210.,4900.)
 _make_bus(ROUTES.station_pa,-.2,165.,5600.)

func _make_bus(bus_name: StringName,db: float,high: float=0.,low: float=0.):
 if AudioServer.get_bus_index(bus_name)>=0:return
 AudioServer.add_bus()
 var index=AudioServer.bus_count-1
 AudioServer.set_bus_name(index,bus_name)
 AudioServer.set_bus_send(index,&"Master")
 AudioServer.set_bus_volume_db(index,db)
 if high>0.:
  var hp=AudioEffectHighPassFilter.new()
  hp.cutoff_hz=high
  AudioServer.add_bus_effect(index,hp)
 if low>0.:
  var lp=AudioEffectLowPassFilter.new()
  lp.cutoff_hz=low
  AudioServer.add_bus_effect(index,lp)

func route_bus(kind:String) -> StringName:
 return ROUTES.get(kind,ROUTES.ui)

func bind_listener(body: PhysicsBody3D):
 listener_body=body

func _pack_folder() -> String:
 return pack_directory_override if not pack_directory_override.is_empty() else "res://voice_pack"

func _take_folder() -> String:
 if not take_directory_override.is_empty():return take_directory_override
 var appdata=OS.get_environment("LOCALAPPDATA")
 return "" if appdata.is_empty() else appdata.path_join("DeathTrainVoice").path_join("WAV")

func reload_voice_pack():
 pack={}
 var path=_pack_folder().path_join("manifest.json")
 if not FileAccess.file_exists(path):return
 var book=FileAccess.open(path,FileAccess.READ)
 if not book or book.get_length()>4000000:return
 var data=JSON.parse_string(book.get_as_text())
 if data is Dictionary and int(data.get("schema",data.get("version",0)))==1 and data.get("cues") is Dictionary:
  pack=data.cues

func _read_stream(path:String) -> AudioStream:
 # Portable source installs may retain .import files without an editor cache.
 if FileAccess.file_exists(path):
  if path.ends_with(".wav"):return AudioStreamWAV.load_from_file(path)
  if path.ends_with(".ogg"):return AudioStreamOggVorbis.load_from_file(path)
 if path.begins_with("res://") and ResourceLoader.exists(path):
  return ResourceLoader.load(path) as AudioStream
 return null

func _asset(path:String,changing:bool=false) -> AudioStream:
 var cache_key=path
 if changing:cache_key+=":"+str(FileAccess.get_modified_time(path))
 if not bank.has(cache_key):
  var stream_file=_read_stream(path)
  if stream_file!=null and stream_file.get_length()>.02:
   if bank.size()>110:bank.clear()
   bank[cache_key]=stream_file
 return bank.get(cache_key)

func canonical(id:String) -> String:
 return "L"+id if id in ARCHIVE else id

func _selected(id:String) -> AudioStream:
 var folder=_take_folder()
 if folder.is_empty():return null
 var pointer=folder.path_join(id+".best")
 var f=FileAccess.open(pointer,FileAccess.READ) if FileAccess.file_exists(pointer) else null
 if not f or f.get_length()>420:return null
 var entry=f.get_as_text().strip_edges().trim_prefix(String.chr(65279))
 if not entry.begins_with(id+"_T") or take_regex.search(entry)==null:return null
 return _asset(folder.path_join(entry),true)

func _synthetic(id:String) -> AudioStream:
 var row=pack.get(id,{})
 var file_name="";var sub=""
 if row is Dictionary:
  file_name=str(row.get("file",""))
 elif row is String:file_name=row
 # Only authored relative basenames or the single manifest wave subfolder
 # may resolve. No absolute/file URLs or arbitrary path traversal.
 if file_name.begins_with("wav/"):sub="wav/";file_name=file_name.trim_prefix("wav/")
 elif file_name.begins_with("ogg/"):sub="ogg/";file_name=file_name.trim_prefix("ogg/")
 elif file_name.begins_with("retakes/"):sub="retakes/";file_name=file_name.trim_prefix("retakes/")
 if file_name not in [id+".wav",id+".ogg"] or (sub=="retakes/" and file_name!=id+".wav"):return null
 return _asset(_pack_folder().path_join(sub+file_name))

func resolve(id:String) -> Dictionary:
 var key=canonical(id)
 if regex.search(key)==null:return {"id":key,"source":"missing","stream":null}
 if key=="CHITA_PA_ALERT":
  var pa=_asset("res://voice_pack/retakes/Lalert.wav")
  if pa!=null:return {"id":"Lalert","source":"synthetic","stream":pa}
  return resolve("alert")
 var archived=key.begins_with("L") and key.substr(1) in ARCHIVE
 var opted=archived or key in WIRED or key in CONTEXT_WIRED or key in POLISHED_VOICE_IDS
 # A user must explicitly select a take to override authored recording + lips.
 if opted:
  var chosen=_selected(key)
  if chosen!=null:return {"id":key,"source":"recorded","stream":chosen}
 var clip_name=key.substr(1) if archived else key
 var authored=_asset("res://audio/"+clip_name+".ogg")
 # The authored Two Spoons recording and its measured lip curve stay together.
 if authored!=null:return {"id":key,"source":"legacy","stream":authored}
 if key=="n34":
  return {"id":key,"source":"legacy","stream":_asset("res://audio/bulletin.ogg"),"from":160.89,"length":7.11}
 if opted:
  var generated=_synthetic(key)
  if generated!=null:return {"id":key,"source":"synthetic","stream":generated}
 return {"id":key,"source":"missing","stream":null}

func clip(id):
 # Use the approved first sentence only in the opening broadcast. The
 # original OGG is retained for unrelated legacy cues such as the phone.
 if str(id)=="bulletin":
  var approved=_asset("res://audio/bulletin_approved.wav")
  if approved!=null and absf(approved.get_length()-168.)<.002:return approved
 # Source-free UI/effect callers still obtain the same bundled assets.
 return resolve(str(id)).stream

func say(id):
 var k=str(id)
 var radio=k.begins_with("alarm") or k.begins_with("S03_0") or k.begins_with("S12_") or k in ["S02_09","S06_06","S11_12","S13_13","S13_14","invite","confirm","answer","departureTime","callout"]
 say_channel(k,"radio" if radio else "ui")

func say_at(id:String,position:Vector3):
 say_channel(id,"near",position)

func say_channel(id:String,kind:String,position:Vector3=Vector3.ZERO):
 script_queue.clear()
 _play_voice(id,kind,position)

func say_many(lines:Array):
 stop_voice()
 append_voice(lines)

# A fast valid choice should not cut off the current scripted exchange.
func append_voice(lines:Array):
 for item in lines:
  if item is Dictionary and item.get("id") is String:script_queue.append(item)
 if left<=0.:_next_voice()

func _next_voice():
 while not script_queue.is_empty():
  var row=script_queue.pop_front()
  if _play_voice(str(row.id),str(row.get("channel","ui")),row.get("position",Vector3.ZERO)):
   return

func _play_voice(id:String,kind:String,position:Vector3) -> bool:
 stop()
 near.stop()
 var file=resolve(id)
 cue=id
 stable_cue=file.id
 voice_source=file.source
 voice_channel=kind
 stream=file.stream
 amplitude=curves.get(id,[]) if file.source=="legacy" else []
 if file.source=="synthetic":
  var row=pack.get(stable_cue,{})
  if row is Dictionary and row.get("mouth") is Array:amplitude=row.mouth
 source_time=float(file.get("from",0.))
 length_effect=float(file.get("length",stream.get_length() if stream!=null else 0.))
 left=length_effect
 pitch_scale=1.
 if stream==null:return false
 spoken.emit(id)
 if kind=="near":
  near.global_position=position
  near.stream=stream
  near.stream_paused=stream_paused
  near.volume_db=volume_db
  occlusion=0.
  if DisplayServer.get_name()!="headless":near.play(source_time)
 else:
  bus=route_bus(kind)
  if kind=="phone":stream_paused=false
  if DisplayServer.get_name()!="headless":play(source_time)
 return true

func stop_voice():
 stop()
 near.stop()
 script_queue.clear()
 left=0.

func speaking():
 return playing or near.playing

func play_effect(id:String) -> bool:
 if id not in PHONE_IDS and id not in RADIO_IDS:return false
 var node=phone_fx if id in PHONE_IDS else radio_fx
 var sound=_asset("res://voice_sfx/"+id+".wav")
 if sound==null:return false
 node.stream=sound
 node.volume_db=minf(-1.,volume_db-.7)
 if DisplayServer.get_name()!="headless":node.play()
 return true

func _process(dt):
 if left>0. and not stream_paused:
  left=maxf(0.,left-dt)
  if left<=0.:
   stop()
   near.stop()
   _next_voice()
 if phone_fx.playing:phone_fx.volume_db=minf(-1.,volume_db-.7)
 if radio_fx.playing:radio_fx.volume_db=minf(-1.,volume_db-.7)
 if voice_channel!="near" or near.stream==null:return
 near.stream_paused=stream_paused
 var obstruction=0.
 var view=get_viewport().get_camera_3d()
 if view!=null and view.global_position.distance_squared_to(near.global_position)>3.2 and speaking():
  var query=PhysicsRayQueryParameters3D.create(view.global_position,near.global_position,1)
  if is_instance_valid(listener_body):query.exclude=[listener_body.get_rid()]
  var hit=view.get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and view.global_position.distance_to(hit.position) < view.global_position.distance_to(near.global_position)-.45:
   obstruction=1.
 occlusion=lerpf(occlusion,obstruction,1.-exp(-dt*7.))
 near.volume_db=volume_db-occlusion*9.
 near.attenuation_filter_cutoff_hz=lerpf(3900.,1800.,occlusion)

# Only the prechecked legacy take gets its precomputed lip data.
# New takes use an innocuous animation envelope, without analyzing recordings.
func mouth():
 if not speaking() or stream_paused:return 0.
 var elapsed=(near.get_playback_position() if voice_channel=="near" else get_playback_position())-source_time
 if amplitude.is_empty():
  return (0.25+.14*sin(elapsed*29.))*smoothstep(0.,.11,elapsed)*(1.-smoothstep(maxf(.12,length_effect-.16),maxf(.14,length_effect),elapsed))
 var i=floori(elapsed*LIP_FPS)
 if i<0 or i+1>=amplitude.size():return 0.
 return lerpf(amplitude[i],amplitude[i+1],fposmod(elapsed*LIP_FPS,1.))*.01
