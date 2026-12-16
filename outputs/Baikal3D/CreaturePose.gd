extends RefCounted
## Purely cosmetic, upper-body CC0 additive owner. Caller first runs native IK/poses.
const CURVES_PATH := "res://CreatureCurves.json"
const BONES := ["Spine","Neck","Head"]
static var source: Dictionary = {}
static var looked_up := false

static func _curves() -> Dictionary:
 if not looked_up:
  looked_up=true
  if FileAccess.file_exists(CURVES_PATH):
   var bank=JSON.parse_string(FileAccess.get_file_as_string(CURVES_PATH))
   if bank is Dictionary and bank.get("version",0)==1 and bank.get("motion") is Dictionary:
    source=bank.motion
 return source

static func _sample(v:Array,phase:float)->Vector3:
 if v.size()<2:return Vector3.ZERO
 var ix:=fposmod(phase,1.)*float(v.size()-1)
 var j:=mini(floori(ix),v.size()-2)
 var a:Array=v[j]
 var b:Array=v[j+1]
 if a.size()!=3 or b.size()!=3:return Vector3.ZERO
 return Vector3(float(a[0]),float(a[1]),float(a[2])).lerp(Vector3(float(b[0]),float(b[1]),float(b[2])),ix-float(j))

static func overlay_actor(actor,step_seconds:float,anticipation:float=0.,recoil:float=0.) -> void:
 if not is_instance_valid(actor) or not actor.infected or not is_instance_valid(actor.skeleton):return
 if not is_instance_valid(actor.g) or actor.g.intro!=null:return
 if step_seconds<=0.:return
 var raw:=_curves()
 if raw.is_empty():return
 var expected_walk:=smoothstep(.17,1.42,float(actor.previous_speed))
 var old:Vector2=actor.get_meta(&"creature_visual_motion",Vector2(expected_walk,0.))
 var seconds:=clampf(step_seconds,.001,.12)
 var move_mix:=lerpf(old.x,expected_walk,1.-exp(-seconds*6.8))
 var target_reaction:=clampf(recoil,0.,1.)
 var relax:=lerpf(old.y,target_reaction,1.-exp(-seconds*(13. if target_reaction>old.y else 7.)))
 actor.set_meta(&"creature_visual_motion",Vector2(move_mix,relax))
 var light_only:=1.-smoothstep(.08,.72,clampf(anticipation,0.,1.))
 var phase_walk:=float(actor.pace)+.025*float(actor.runner_id%7)
 var phase_idle:=float(actor.clock)*.53+.233*float(actor.runner_id)
 for label in BONES:
  if not actor.joints.has(label) or not actor.axes.has(label):continue
  var shaped:=_sample(raw.idle.angles[label],phase_idle).lerp(_sample(raw.walk.angles[label],phase_walk),move_mix)
  var f:=.87 if label=="Spine" else .62 if label=="Neck" else .72
  shaped*=f*light_only
  # Live non-graphic recovery follows the existing stun; no effect on hits or their timing.
  if label!="Spine":
   var side:=1. if int(actor.runner_id)%2==0 else -1.
   shaped+=Vector3(-.06*relax,0.,side*.044*relax)*(1. if label=="Head" else .47)
  _add(actor,label,shaped.limit_length(.126))

static func _add(actor,label:String,shape:Vector3)->void:
 var bone_idx:int=actor.joints[label]
 var bone_axes:Quaternion=actor.axes[label]
 var native:Quaternion=actor.skeleton.get_bone_pose_rotation(bone_idx)
 actor.skeleton.set_bone_pose_rotation(bone_idx,(native*bone_axes.inverse()*Quaternion.from_euler(shape)*bone_axes).normalized())
