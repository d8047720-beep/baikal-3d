extends RefCounted
## Physical keyboard + Godot InputMap controller overlay; no synthetic key events.
const DEFAULT_KEYS:Dictionary={
 &"move_forward":KEY_W, &"move_back":KEY_S, &"move_left":KEY_A, &"move_right":KEY_D,
 &"sprint":KEY_SHIFT, &"crouch":KEY_CTRL, &"interact":KEY_E, &"seat":KEY_SPACE,
 &"flashlight":KEY_F, &"item_return":KEY_R,
}
const RESERVED_KEYS:=[KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,
 KEY_F1,KEY_F2,KEY_F3,KEY_F5,KEY_F6,KEY_F8,KEY_F9,KEY_F11,KEY_F12,KEY_ALT,
 KEY_B,KEY_C,KEY_G,KEY_H,KEY_I,KEY_J,KEY_K,KEY_M,KEY_N,KEY_P,KEY_Q,KEY_T,KEY_V,KEY_X,KEY_Y,KEY_Z]
const PAD_BUTTONS:Dictionary={
 &"interact":JOY_BUTTON_A, &"seat":JOY_BUTTON_X, &"flashlight":JOY_BUTTON_Y,
 &"item_return":JOY_BUTTON_B, &"sprint":JOY_BUTTON_LEFT_STICK, &"crouch":JOY_BUTTON_RIGHT_STICK,
 &"pause":JOY_BUTTON_START,
}
const MOVE_AXES:Dictionary={
 &"move_forward":[JOY_AXIS_LEFT_Y,-1.], &"move_back":[JOY_AXIS_LEFT_Y,1.],
 &"move_left":[JOY_AXIS_LEFT_X,-1.], &"move_right":[JOY_AXIS_LEFT_X,1.],
}
const LOOK_AXES:Dictionary={
 &"look_up":[JOY_AXIS_RIGHT_Y,-1.], &"look_down":[JOY_AXIS_RIGHT_Y,1.],
 &"look_left":[JOY_AXIS_RIGHT_X,-1.], &"look_right":[JOY_AXIS_RIGHT_X,1.],
}
const MOUSE_RAD:=.0022
const MAX_MOUSE_PACKET:=550.0
const MAX_STICK_RATE:=2.34
var mouse_sensitivity:=1.
var mouse_acceleration:=0.
var look_deadzone:=.21
var invert_vertical:=false
var keys:Dictionary={}
var scope_owner:StringName=&""
var focused:=true
var neutral_before_move:=false
var guard_next_mouse:=false

static func action_name(action:StringName)->StringName:
 return StringName("dt_"+str(action))

static func _supported_key(keycode:int)->bool:
 if keycode in RESERVED_KEYS:return false
 return (keycode>=KEY_A and keycode<=KEY_Z) or keycode in [KEY_SHIFT,KEY_CTRL,KEY_SPACE,KEY_COMMA,KEY_PERIOD,KEY_MINUS,KEY_EQUAL]

static func validate_key(action:StringName,keycode:int,others:Dictionary={})->bool:
 if not DEFAULT_KEYS.has(action) or not _supported_key(keycode):return false
 for ident: StringName in DEFAULT_KEYS:
  if ident!=action and int(others.get(ident,DEFAULT_KEYS[ident]))==keycode:return false
 return true

static func _resolved_keys(raw:Variant)->Dictionary:
 var result:=DEFAULT_KEYS.duplicate()
 if not raw is Dictionary:return result
 for action: StringName in DEFAULT_KEYS:
  var entry:Variant=raw.get(action,raw.get(str(action),DEFAULT_KEYS[action]))
  if entry is int and _supported_key(entry):result[action]=entry
 # Resolve the full map, not defaults one action at a time: an explicitly freed W can be reassigned.
 for attempt in DEFAULT_KEYS.size():
  var owners:Dictionary={}
  var again:=false
  for action: StringName in DEFAULT_KEYS:
   var assigned:=int(result[action])
   if not owners.has(assigned):
    owners[assigned]=action
    continue
   var reset:StringName=owners[assigned] if assigned==int(DEFAULT_KEYS[action]) else action
   result[reset]=DEFAULT_KEYS[reset]
   again=true
   break
  if not again:return result
 return DEFAULT_KEYS.duplicate()

static func _read_float(map:Dictionary,setting_key:String,minimum:float,maximum:float,fallback:float)->float:
 var value:Variant=map.get(setting_key,fallback)
 if not (value is float or value is int) or not is_finite(float(value)):return fallback
 return clampf(float(value),minimum,maximum)

func configure(cfg:Dictionary)->void:
 mouse_sensitivity=_read_float(cfg,"mouse_sensitivity",.25,3.,1.)
 mouse_acceleration=_read_float(cfg,"mouse_acceleration",0.,1.,0.)
 look_deadzone=_read_float(cfg,"look_deadzone",.08,.44,.21)
 invert_vertical=bool(cfg.get("invert_vertical",false)) if cfg.get("invert_vertical",false) is bool else false
 keys=_resolved_keys(cfg.get("keys",{}))
 for action: StringName in DEFAULT_KEYS:_install(action)
 _install(&"pause")
 for action: StringName in LOOK_AXES:_install(action)

func rebind(action:StringName,event:InputEvent)->bool:
 if not (event is InputEventKey) or event.echo or event.alt_pressed or event.meta_pressed:return false
 var keycode:int=event.physical_keycode
 if not validate_key(action,keycode,keys):return false
 keys[action]=keycode
 _install(action)
 cancel_scope()
 return true

func binding_label(action:StringName)->String:
 var keycode:=int(keys.get(action,DEFAULT_KEYS.get(action,KEY_NONE)))
 return OS.get_keycode_string(keycode) if keycode!=KEY_NONE else ""

func _install(action:StringName)->void:
 var name:=action_name(action)
 if not InputMap.has_action(name):InputMap.add_action(name)
 else:
  Input.action_release(name)
  InputMap.action_erase_events(name)
 InputMap.action_set_deadzone(name,look_deadzone if LOOK_AXES.has(action) else .19 if MOVE_AXES.has(action) else .5)
 if keys.has(action):
  var event:=InputEventKey.new()
  event.physical_keycode=int(keys[action]) as Key
  InputMap.action_add_event(name,event)
 if PAD_BUTTONS.has(action):
  var button:=InputEventJoypadButton.new()
  button.device=-1
  button.button_index=int(PAD_BUTTONS[action]) as JoyButton
  InputMap.action_add_event(name,button)
 var spec:Variant=MOVE_AXES.get(action,LOOK_AXES.get(action,null))
 if spec!=null:
  var axis:=InputEventJoypadMotion.new()
  axis.device=-1
  axis.axis=int(spec[0]) as JoyAxis
  axis.axis_value=float(spec[1])
  InputMap.action_add_event(name,axis)

static func raw_key(event:InputEvent)->int:
 return event.physical_keycode if event is InputEventKey and event.pressed and not event.echo else KEY_NONE

func key(event:InputEvent)->int:
 # Pass canonical gameplay role identifiers to existing code, not fabricated OS events.
 if event is InputEventJoypadButton:
  if not focused or not event.pressed:return KEY_NONE
  if event.is_action_pressed(action_name(&"pause")):return KEY_ESCAPE
  for a: StringName in PAD_BUTTONS:
   if not DEFAULT_KEYS.has(a) or MOVE_AXES.has(a) or a in [&"crouch",&"sprint"]:continue
   if event.is_action_pressed(action_name(a)):return int(DEFAULT_KEYS[a])
  return KEY_NONE
 var raw:=raw_key(event)
 if raw==KEY_NONE:return KEY_NONE
 for a: StringName in keys:
  if int(keys[a])==raw:return int(DEFAULT_KEYS[a])
 # Don't retain the old binding alongside a changed key, except in genuine legacy menu states.
 if raw in DEFAULT_KEYS.values():return KEY_NONE
 return raw

func set_focused(value:bool)->void:
 if value==focused:return
 focused=value
 cancel_scope()
 guard_next_mouse=true
 neutral_before_move=true

func blocked_after_focus()->bool:
 if not focused:return true
 if not neutral_before_move:return false
 for a: StringName in MOVE_AXES:
  if Input.get_action_raw_strength(action_name(a))>.22:return true
 for a: StringName in [&"crouch",&"sprint"]:
  if Input.is_action_pressed(action_name(a)):return true
 for a: StringName in LOOK_AXES:
  if Input.get_action_raw_strength(action_name(a))>look_deadzone:return true
 neutral_before_move=false
 return false

func movement(with_arrows:=false)->Vector3:
 if blocked_after_focus():return Vector3.ZERO
 var p:=Input.get_vector(action_name(&"move_left"),action_name(&"move_right"),
  action_name(&"move_forward"),action_name(&"move_back"),.19)
 if with_arrows:
  # Exterior historically accepted W/A/S/D and arrow keys. Reading physical arrows avoids
  # counting the same left stick twice via the engine's ui_* actions.
  p+=Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT)),
   float(Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_UP)))
  p=p.limit_length(1.)
 return Vector3(p.x,0.,p.y)

func held(action:StringName)->bool:
 return not blocked_after_focus() and Input.is_action_pressed(action_name(action))

func mouse_look(event:InputEventMouseMotion)->Vector2:
 if not focused:return Vector2.ZERO
 var raw:=event.screen_relative
 # Preserve manually authored QA/old explicit InputEventMouseMotion packets which have no screen unit.
 if raw==Vector2.ZERO and event.relative!=Vector2.ZERO:raw=event.relative
 if not raw.is_finite():return Vector2.ZERO
 if guard_next_mouse:
  guard_next_mouse=false
  if raw.length()>180.:return Vector2.ZERO
 var motion:=raw.limit_length(MAX_MOUSE_PACKET)
 var speed:float=event.screen_velocity.length()
 if not is_finite(speed):speed=0.
 var gain:=1.+mouse_acceleration*smoothstep(380.,3200.,speed)
 return Vector2(motion.x,motion.y*(-1. if invert_vertical else 1.))*(mouse_sensitivity*MOUSE_RAD*gain)

func stick_look(dt:float)->Vector2:
 if blocked_after_focus():return Vector2.ZERO
 var axes:=Input.get_vector(action_name(&"look_left"),action_name(&"look_right"),action_name(&"look_up"),action_name(&"look_down"),look_deadzone)
 return Vector2(axes.x,axes.y*(-1. if invert_vertical else 1.))*(MAX_STICK_RATE*clampf(dt,0.,.10)*mouse_sensitivity)

func scope_active(owner:StringName)->bool:
 return owner!=&"" and focused and scope_owner==owner

func set_scope(owner:StringName)->void:
 scope_owner=owner if focused else &""

func cancel_scope()->void:
 scope_owner=&""
