extends PhysicalBoneSimulator3D

# Physical proxies exist only for the short interval after an actor falls.
# The render mesh and its authored skin are left on the existing skeleton.
var actor
var rig
var bodies={}
var index
var age=0.
var kick=Vector3.ZERO

func segment(key,end,radius,mass_value,swing,twist):
 var idx=index[key]
 var pose=rig.get_bone_global_rest(idx)
 var tail=rig.get_bone_global_rest(index[end]).origin if end!="" else pose*Vector3(0,.154,0)
 var delta=pose.affine_inverse()*tail
 var length=maxf(delta.length(),.1)
 var bone=PhysicalBone3D.new()
 bone.name="Physics"+key.replace(".","")
 bone.bone_name=rig.get_bone_name(idx)
 bone.mass=mass_value
 bone.linear_damp=.64
 bone.angular_damp=3.4
 bone.collision_layer=0
 bone.collision_mask=1
 bone.friction=.86
 var proxy=CollisionShape3D.new()
 var hull=CapsuleShape3D.new()
 hull.radius=radius
 hull.height=maxf(radius*2.,length+.038)
 proxy.shape=hull
 bone.add_child(proxy)
 add_child(bone)
 bone.body_offset=Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),delta*.5)
 if key!="Pelvis":
  bone.joint_type=PhysicalBone3D.JOINT_TYPE_CONE
  bone.set("joint_constraints/swing_span",swing)
  bone.set("joint_constraints/twist_span",twist)
 bodies[key]=bone

func begin(runner,velocity):
 actor=runner
 rig=actor.skeleton
 index=actor.joints
 rig.add_child(self)
 influence=0.
 kick=velocity
 segment("Pelvis","Spine",.129,12.,0.,0.)
 segment("Spine","Neck",.144,25.,37.,22.)
 if rig.get_bone_pose_scale(index.Head).x>.1:segment("Head","",.104,5.,34.,32.)
 for side in [".L",".R"]:
  segment("UpperArm"+side,"Forearm"+side,.062,2.7,64.,29.)
  segment("Forearm"+side,"Hand"+side,.049,1.9,48.,14.)
  segment("Thigh"+side,"Shin"+side,.085,8.,55.,21.)
  segment("Shin"+side,"Boot"+side,.064,4.,42.,12.)
 physical_bones_start_simulation()

func _physics_process(dt):
 if not actor:return
 if age>2.2:
  set_physics_process(false)
  return
 if age==0.:
  bodies.Spine.apply_central_impulse(kick*24.)
  bodies.Pelvis.apply_central_impulse(kick*5.)
 age+=dt
 influence=smoothstep(0.,.14,age)
