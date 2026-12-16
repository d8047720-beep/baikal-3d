extends RefCounted
## Additive choreography only: no timers that gate gameplay, no node motion, no audio playback.
const MUG_RETREAT:=Vector3(.074,.073,-.114)

static func mug_idle_tuck(routine:float)->float:
 var contact:=maxf(smoothstep(.76,1.56,routine)*(1.-smoothstep(5.26,6.03,routine)),smoothstep(6.84,7.44,routine)*(1.-smoothstep(10.21,10.76,routine)))
 # Within-cycle fade at either end prevents the empty hand snapping at idle wrap or re-entry.
 return (1.-contact)*smoothstep(.0,.37,routine)*(1.-smoothstep(21.54,22.,routine))

static func setdown_offset(tuck:float)->Vector3:
 return MUG_RETREAT*tuck+Vector3.UP*(.022*sin(PI*tuck))

static func station_reach(actor:Node3D, amplitude:float, alternate:bool)->void:
 # Only called after the original gait / plantar solve; blend its actual two-bone solution.
 # This is an outstretched hand, not a fictional grip on a prop.
 if amplitude<=0.:return
 var sk:Skeleton3D=actor.skeleton
 var bones:=[actor.joints["Spine"],actor.joints["UpperArm.R"],actor.joints["Forearm.R"],actor.joints["Hand.R"]]
 var rotations:Array[Quaternion]=[]
 for j in bones:rotations.append(sk.get_bone_pose_rotation(j))
 actor.pose("Spine",Vector3(-.69,0,0))
 actor.reach_arm(".R",Vector3(-.18,1.30 if alternate else .50,.40),Vector3(-.36,.79,-.08),Quaternion.IDENTITY)
 for j in range(bones.size()):
  var i:int=bones[j]
  sk.set_bone_pose_rotation(i,rotations[j].slerp(sk.get_bone_pose_rotation(i),amplitude).normalized())

static func _add_rotation(actor:Node3D,bone:String,rotation:Vector3)->void:
 var sk:Skeleton3D=actor.skeleton
 var i:int=actor.joints[bone]
 var authored:Quaternion=sk.get_bone_pose_rotation(i)
 var basis:Quaternion=actor.axes[bone]
 sk.set_bone_pose_rotation(i,(authored*basis.inverse()*Quaternion.from_euler(rotation)*basis).normalized())

static func station_listener(actor:Node3D, eye:Vector3, weight:float, mouth:float, tilt:float)->void:
 if weight<=.0001:return
 # Add to the walking face pose without advancing breathing/clock twice.
 var relative:Vector3=actor.to_local(eye)-Vector3(.0,1.36,.0)
 var yaw:=clampf(atan2(relative.x,relative.z),-.62,.62)*weight
 var pitch:=clampf(-atan2(relative.y,maxf(.23,Vector2(relative.x,relative.z).length())),-.23,.20)*weight
 _add_rotation(actor,"Neck",Vector3(pitch*.22,yaw*.27,tilt*.014*weight))
 _add_rotation(actor,"Head",Vector3(pitch*.56-.018*tilt*weight,yaw*.69,.019*tilt*weight))
 if mouth>0.:
  _add_rotation(actor,"Jaw",Vector3(.07*clampf(mouth,0.,1.)*weight,0,0))

static func local_voice_movement(audio:AudioStreamPlayer3D)->float:
 if not audio.playing or audio.stream_paused or audio.stream==null:return 0.
 var elapsed:=audio.get_playback_position()
 var duration:=audio.stream.get_length()
 if duration<=.02 or elapsed>=duration:return 0.
 # Mild open/close envelope under the actual playback clock; not phoneme synchronization.
 var pulses:=.33+.18*sin(elapsed*17.0)+.08*sin(elapsed*32.0)
 return pulses*smoothstep(.0,.09,elapsed)*(1.-smoothstep(maxf(.12,duration-.18),maxf(.14,duration),elapsed))
