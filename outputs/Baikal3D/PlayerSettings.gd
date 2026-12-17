extends RefCounted
## High-level preferences only. Checkpoints, legacy quick toggles and the old
## options.cfg keep their existing formats. This file is never a savegame.
const FILE := "user://player_prefs.cfg"
const SECTION := "player"
const VERSION := 1
const F_CAPS := [0,30,45,60,90,120]
const MODE_WINDOWED := 0
const MODE_FULLSCREEN := 1
const MIX_NAMES := {
 "voice_volume": &"DT Voice", "effects_volume": &"DT Effects", "music_volume": &"DT Music"
}
const SPEECH_ROUTES := [&"DT In-world speech",&"DT Personal speech",&"DT Radio voice",&"DT Phone voice",&"DT Station PA"]
const EFFECT_ROUTES := [&"DT Radio effects",&"DT Phone buttons"]
# Match shipped script owners and their concrete player fields, never names or generic Master nodes.
# The opening films, legacy composite, speech and existing submix sends are deliberately excluded.
const DIRECT_MASTER_MIX := {
 "res://Breach.gd":{"roof":"effects_volume"},
 "res://Chapter.gd":{"noise":"effects_volume"},
 "res://Duty.gd":{"footfall":"effects_volume"},
 "res://Giant.gd":{"growl":"effects_volume"},
 "res://HordeWave.gd":{"score":"music_volume"},
 "res://Karymskaya.gd":{"impact_sound":"effects_volume","crash":"effects_volume","wind":"effects_volume"},
 "res://Platform.gd":{"wind":"effects_volume","foot":"effects_volume","device":"effects_volume"},
 "res://Sortie.gd":{"music":"music_volume"},
 "res://TwoSpoons.gd":{"sounds":"effects_volume"}
}
const BINDINGS := {
 "move_forward":KEY_W, "move_back":KEY_S, "move_left":KEY_A, "move_right":KEY_D,
 "sprint":KEY_SHIFT, "crouch":KEY_CTRL, "interact":KEY_E, "seat":KEY_SPACE,
 "flashlight":KEY_F, "item_return":KEY_R
}
# These are retained across the older story, phone, menus and conditionals.
const LOCKED := [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,
 KEY_F1,KEY_F2,KEY_F3,KEY_F5,KEY_F6,KEY_F8,KEY_F9,KEY_F11,KEY_F12,KEY_ALT,
 KEY_B,KEY_C,KEY_G,KEY_H,KEY_I,KEY_J,KEY_K,KEY_M,KEY_N,KEY_P,KEY_Q,KEY_T,KEY_V,KEY_X,KEY_Y,KEY_Z]
const DEFAULTS := {
 "mouse_sensitivity":1.0, "mouse_acceleration":0.0, "look_deadzone":.21, "invert_vertical":false,
 "subtitle_scale":1.0, "subtitle_backdrop":false, "master_volume":1.0,"voice_volume":1.0,"effects_volume":1.0,"music_volume":1.0,
 "screen_mode":MODE_WINDOWED,"window_width":1280,"window_height":720,"fps_cap":0,
 "display_override":false, "render_percent":100, "msaa_3d":2, "keys":BINDINGS
}
const LIMITS := {
 "mouse_sensitivity":Vector2(.25,3.),"mouse_acceleration":Vector2(0.,1.),
 "look_deadzone":Vector2(.08,.44),"subtitle_scale":Vector2(.8,1.6),
 "master_volume":Vector2(0.,1.),"voice_volume":Vector2(0.,1.),
 "effects_volume":Vector2(0.,1.),"music_volume":Vector2(0.,1.)
}
var _values: Dictionary=DEFAULTS.duplicate(true)
var load_result: int=OK
var _route_tree: WeakRef
var _route_added: Callable

func get_value(key: String) -> Variant:
 var value: Variant=_values.get(key)
 return value.duplicate(true) if value is Dictionary else value

func edit_snapshot() -> Dictionary:
 return _values.duplicate(true)

func default_snapshot() -> Dictionary:
 return DEFAULTS.duplicate(true)

func export_controls() -> Dictionary:
 return {
  "mouse_sensitivity":get_value("mouse_sensitivity"),
  "mouse_acceleration":get_value("mouse_acceleration"),
  "look_deadzone":get_value("look_deadzone"),"invert_vertical":get_value("invert_vertical"),
  "keys":get_value("keys"),
 }

func set_value(key: String, value: Variant) -> bool:
 if not DEFAULTS.has(key):return false
 _values[key]=_validated(key,value)
 return true

func replace_values(values: Dictionary) -> void:
 for key in DEFAULTS:
  _values[key]=_validated(key,values.get(key,DEFAULTS[key]))

func allowed_bind(key: int) -> bool:
 if key in LOCKED:return false
 if key>=KEY_A and key<=KEY_Z:return true
 return key in [KEY_SHIFT,KEY_CTRL,KEY_SPACE,KEY_COMMA,KEY_PERIOD,KEY_MINUS,KEY_EQUAL]

func assign_binding(keys: Dictionary, action: String, key: int) -> bool:
 if not BINDINGS.has(action) or not allowed_bind(key):return false
 for other in BINDINGS:
  if other!=action and int(keys.get(other,BINDINGS[other]))==key:return false
 keys[action]=key
 return true

func _validated(key: String, value: Variant) -> Variant:
 if LIMITS.has(key):
  if not (value is float or value is int):return DEFAULTS[key]
  var n:=float(value)
  if not is_finite(n):return DEFAULTS[key]
  var bounds: Vector2=LIMITS[key]
  return clampf(n,bounds.x,bounds.y)
 if key in ["invert_vertical","display_override","subtitle_backdrop"]:
  return value if value is bool else DEFAULTS[key]
 if key=="screen_mode":
  return value if value is int and value in [MODE_WINDOWED,MODE_FULLSCREEN] else MODE_WINDOWED
 if key=="fps_cap":
  return value if value is int and value in F_CAPS else 0
 if key=="render_percent":
  return value if value is int and value in [75,85,100] else 100
 if key=="msaa_3d":
  return value if value is int and value in [0,1,2] else 2
 if key=="window_width":
  return clampi(value,880,3840) if value is int else DEFAULTS[key]
 if key=="window_height":
  return clampi(value,495,2160) if value is int else DEFAULTS[key]
 if key=="keys":
  var out: Dictionary=BINDINGS.duplicate()
  if not value is Dictionary:return out
  for action in BINDINGS:
   var desired: Variant=value.get(action)
   if desired is int and allowed_bind(desired):out[action]=desired
  # Restore valid complete maps as-is, regardless of the order in which the
  # user freed and reassigned keys. A malformed duplicate falls back.
  for pass_index in BINDINGS.size():
   var first:={}
   var conflict:=false
   for action in BINDINGS:
    var assigned: int=out[action]
    if not first.has(assigned):
     first[assigned]=action
     continue
    var prev: String=first[assigned]
    var reset: String=prev if assigned==BINDINGS[action] else action
    out[reset]=BINDINGS[reset]
    conflict=true
    break
   if not conflict:return out
  return BINDINGS.duplicate()
 return DEFAULTS[key]

func load_from_disk() -> int:
 var data:=ConfigFile.new()
 var result:=data.load(FILE)
 load_result=result
 if result==ERR_FILE_NOT_FOUND:
  _values=DEFAULTS.duplicate(true)
  return OK
 if result!=OK:return result
 if data.get_value("format","schema",VERSION)!=VERSION:
  load_result=ERR_FILE_UNRECOGNIZED
  return load_result
 var loaded:={}
 for key in DEFAULTS:
  loaded[key]=data.get_value(SECTION,key,DEFAULTS[key])
 replace_values(loaded)
 return OK

func save_to_disk() -> int:
 # Do not destroy preferences from a later revision of the project.
 if load_result==ERR_FILE_UNRECOGNIZED:return load_result
 var data:=ConfigFile.new()
 data.set_value("format","schema",VERSION)
 for key in DEFAULTS:
  data.set_value(SECTION,key,_values[key])
 var pending:=FILE+".%d.tmp"%OS.get_process_id()
 var status:=data.save(pending)
 if status!=OK:return status
 status=DirAccess.rename_absolute(pending,FILE)
 if status!=OK and FileAccess.file_exists(pending):DirAccess.remove_absolute(pending)
 if status==OK:load_result=OK
 return status

func ensure_mix_buses() -> void:
 for key in MIX_NAMES:
  var label: StringName=MIX_NAMES[key]
  if AudioServer.get_bus_index(label)>=0:continue
  # The target bus must sit LEFT of the source. Inserting category buses
  # at index 1 also handles scene reloads where the voice routes already exist.
  AudioServer.add_bus(1)
  AudioServer.set_bus_name(1,label)
  AudioServer.set_bus_send(1,&"Master")

func _send(source: StringName, target: StringName) -> void:
 var from:=AudioServer.get_bus_index(source)
 var to:=AudioServer.get_bus_index(target)
 if from>0 and to>=0 and from>to:AudioServer.set_bus_send(from,target)

func bind_player(player: Node, category: String) -> void:
 if not is_instance_valid(player) or not MIX_NAMES.has(category):return
 if not (player is AudioStreamPlayer or player is AudioStreamPlayer3D or player is AudioStreamPlayer2D):return
 var destination: StringName=MIX_NAMES[category]
 if AudioServer.get_bus_index(destination)>=0:player.bus=destination

func _disconnect_routes() -> void:
 if _route_tree!=null:
  var tree: SceneTree=_route_tree.get_ref()
  if is_instance_valid(tree) and _route_added.is_valid() and tree.node_added.is_connected(_route_added):
   tree.node_added.disconnect(_route_added)
 _route_tree=null
 _route_added=Callable()

func _assign_direct_master(player: Node, game_ref: WeakRef) -> void:
 var game: Node=game_ref.get_ref()
 if not is_instance_valid(player) or not is_instance_valid(game) or not is_instance_valid(player.get_parent()):return
 if not (player is AudioStreamPlayer or player is AudioStreamPlayer3D or player is AudioStreamPlayer2D):return
 if not game.is_ancestor_of(player) or player.bus!=&"Master":return
 var owner_node: Node=player.get_parent()
 if owner_node==game and player is AudioStreamPlayer3D:
  # Wave pool players are deliberately parented to the game, not their owning controller.
  var watch=game.get("watch")
  if is_instance_valid(watch) and is_instance_valid(watch.wave) and watch.wave.pool.has(player):
   bind_player(player,"effects_volume")
  return
 var script: Script=owner_node.get_script()
 if script==null:return
 var fields: Dictionary=DIRECT_MASTER_MIX.get(script.resource_path,{})
 for field in fields:
  if owner_node.get(field)==player:
   bind_player(player,fields[field])
   return

func _on_audio_added(node: Node, game_ref: WeakRef) -> void:
 if not (node is AudioStreamPlayer or node is AudioStreamPlayer3D or node is AudioStreamPlayer2D):return
 if node.bus!=&"Master":return
 _assign_direct_master(node,game_ref)
 # The wave pool registers its spatial players immediately after adding them.
 if node.bus==&"Master" and node is AudioStreamPlayer3D and node.get_parent()==game_ref.get_ref():
  _assign_direct_master.call_deferred(node,game_ref)

func _route_existing_and_future(game: Node) -> void:
 var tree:=game.get_tree()
 if tree==null:return
 _disconnect_routes()
 var game_ref: WeakRef=weakref(game)
 _route_tree=weakref(tree)
 _route_added=_on_audio_added.bind(game_ref)
 tree.node_added.connect(_route_added)
 if not game.tree_exiting.is_connected(_disconnect_routes):
  game.tree_exiting.connect(_disconnect_routes,CONNECT_ONE_SHOT)
 # Only these players already exist before link_game_audio() at startup.
 var chapter=game.get("chapter")
 if is_instance_valid(chapter):_assign_direct_master(chapter.noise,game_ref)
 var breach=game.get("breach")
 if is_instance_valid(breach):_assign_direct_master(breach.roof,game_ref)
 var roster=game.get("roster")
 if is_instance_valid(roster):
  for actor in roster.workers:
   if is_instance_valid(actor):_assign_direct_master(actor.footfall,game_ref)

func link_game_audio(game: Node) -> void:
 ensure_mix_buses()
 for bus in SPEECH_ROUTES:_send(bus,MIX_NAMES.voice_volume)
 for bus in EFFECT_ROUTES:_send(bus,MIX_NAMES.effects_volume)
 if game.rail_bus!="":_send(StringName(game.rail_bus),MIX_NAMES.effects_volume)
 for player in [game.knock,game.chapter.ambience,game.chapter.click,game.watch.alarm,game.watch.audio,game.watch.voices]:
  bind_player(player,"effects_volume")
 _route_existing_and_future(game)

func link_intro_audio(intro: Node) -> void:
 bind_player(intro.title_music,"music_volume")
 for p in [intro.bed,intro.steps,intro.fx,intro.title_train]:bind_player(p,"effects_volume")
 # station_voice keeps its original spatial speech submix.

func apply_mix() -> void:
 ensure_mix_buses()
 # Keep the existing quick mute toggle's master mute flag independent.
 AudioServer.set_bus_volume_db(0,_db(float(_values.master_volume)))
 for key in MIX_NAMES:
  var idx:=AudioServer.get_bus_index(MIX_NAMES[key])
  if idx>=0:AudioServer.set_bus_volume_db(idx,_db(float(_values[key])))

func _db(gain: float) -> float:
 return -80. if gain<=.0001 else linear_to_db(gain)

func apply_frame_cap(force: bool=false) -> void:
 if force or int(_values.fps_cap)>0:Engine.max_fps=int(_values.fps_cap)

func apply_render(view: Viewport) -> void:
 if not is_instance_valid(view):return
 # Keep the Compatibility renderer; only the 3D buffer is scaled. The 2D
 # interface and the player's input coordinates remain at full resolution.
 var scale:=float(_values.render_percent)/100.
 if not is_equal_approx(view.scaling_3d_scale,scale):
  view.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
  view.scaling_3d_scale=scale
 var samples:=int(_values.msaa_3d)
 if view.msaa_3d!=samples:view.msaa_3d=samples as Viewport.MSAA

func window_snapshot() -> Dictionary:
 if DisplayServer.get_name()=="headless":return {}
 return {"mode":DisplayServer.window_get_mode(),"size":DisplayServer.window_get_size(),"position":DisplayServer.window_get_position()}

func restore_window(previous: Dictionary) -> void:
 if DisplayServer.get_name()=="headless" or previous.is_empty():return
 var destination: int=previous.mode
 if destination==DisplayServer.WINDOW_MODE_WINDOWED:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
  DisplayServer.window_set_size(previous.size)
  DisplayServer.window_set_position(previous.position)
 else:DisplayServer.window_set_mode(destination)

func apply_window(force: bool=false) -> void:
 if not force and not bool(_values.display_override):return
 if DisplayServer.get_name()=="headless":return
 if _values.screen_mode==MODE_FULLSCREEN:
  if DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_FULLSCREEN:
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 var width:=int(_values.window_width)
 var height:=int(_values.window_height)
 var usable:=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
 if usable.size.x>0:width=mini(width,usable.size.x)
 if usable.size.y>0:height=mini(height,usable.size.y)
 var size:=Vector2i(width,height)
 if DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_WINDOWED:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 if DisplayServer.window_get_size()!=size:
  DisplayServer.window_set_size(size)

static func subtitle_style()->StyleBoxFlat:
 var s:=StyleBoxFlat.new()
 s.bg_color=Color(0.026,.041,.046,.88)
 s.set_corner_radius_all(2)
 s.content_margin_left=12
 s.content_margin_right=12
 return s

func apply_subtitle(label: Label, normal: int) -> void:
 if not is_instance_valid(label):return
 var base: Dictionary=label.get_meta(&"dt_subtitle_base",{})
 if base.is_empty():
  base={"size":label.size,"y":label.position.y,
   "wrap":label.autowrap_mode,"has_box":label.has_theme_stylebox_override("normal"),
   "box":label.get_theme_stylebox("normal")}
  label.set_meta(&"dt_subtitle_base",base)
 var size:=clampi(roundi(normal*float(_values.subtitle_scale)),10,52)
 var grow:=clampi(2*(size-normal),0,30)
 label.add_theme_font_size_override("font_size",size)
 # Expand upwards so the authored lower edge never crowds the nearby prompt.
 var original: Vector2=base.size
 label.position.y=float(base.y)-grow
 label.size=original+Vector2(0,grow)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if grow>0 else base.wrap
 if _values.subtitle_backdrop:
  label.add_theme_stylebox_override("normal",subtitle_style())
 elif base.has_box:
  label.add_theme_stylebox_override("normal",base.box)
 else:
  label.remove_theme_stylebox_override("normal")
