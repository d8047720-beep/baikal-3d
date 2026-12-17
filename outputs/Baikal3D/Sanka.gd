extends Node3D
# GLB files are read directly so the Windows build also works before editor import.
static var templates={}
static var cloth_shader:Shader
static var mist_shader:Shader
static var mist_material:ShaderMaterial
static var mist_quad:QuadMesh
static var driver_materials:Dictionary={}
var brow=0.
var phoneme=0.
var eyes=Vector2.ZERO
var dart=Vector2.ZERO
var fixation=0.
var blink_in=2.
var blink_phase=1.
var motion_rng=RandomNumberGenerator.new()
var details=[]
var headwear
var distant_cap
var wears_cap=false
static var iris_shader:Shader
var hair_mat
var iris_material
var expression_delta=0.
var breath_tree:AnimationTree
var breath_mix=0.
var hair_lag=0.
var last_turn=0.
static var maps={}

var lid_detail=true
var neck_lag=Vector3.ZERO
var skull_scale=1.
var portrait_kind=""
var human_map:BoneMap

var g
var skeleton:Skeleton3D
var playback:AnimationPlayer
var clock=0.
var lift=0.
var mug:Node3D
var routine=0.
var drink=0.
var cap=0.
const BREATH_TRAIL:=12
var puff_batch:MultiMeshInstance3D
var puff_origins:=PackedVector3Array()
var puff_velocities:=PackedVector3Array()
var puff_history:=0
var breath_time=0.
var arms={}
var arm_ik={}
var attention=0.
var gaiter=Node3D.new()
const TABLE=Vector3(.022,.911,.667)
const STORY_GESTURES=preload("res://StoryGestures.gd")
var story_mug_tuck:=0.
var offset=0.
var gaze=Vector3(.09,.23,.17)
var expressions=[]
var joints={}
var rest={}
var axes={}

static func load_body(actor):
 if not templates.has(actor):
  var document=GLTFDocument.new()
  var state=GLTFState.new()
  var error=document.append_from_file("res://"+actor+".glb",state)
  if error!=OK:
   push_error("Could not load "+actor+" "+str(error))
   return null
  var model=document.generate_scene(state)
  var packed=PackedScene.new()
  packed.pack(model)
  templates[actor]=packed
  model.free()
 return templates[actor].instantiate()

static func stock_driver_materials()->Dictionary:
 if not driver_materials.is_empty():return driver_materials
 var source=load_body("Sanka")
 if source==null:return driver_materials
 for obj in source.find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var material=obj.mesh.surface_get_material(i)
   if material!=null:driver_materials[material.resource_name]=material
 source.free()
 return driver_materials

func setup(builder,actor):
 g=builder.game
 name=actor
 builder.car.add_child(self)
 var body=load_body(actor)
 # The driver GLB shares the exact stock portrait and jacket textures with Sanka.
 # Keep immutable references rather than unpacking another copy per passing NPC.
 if actor=="Driver":
  var materials:=stock_driver_materials()
  for obj in body.find_children("*","MeshInstance3D",true,false):
   for i in obj.mesh.get_surface_count():
    var material=obj.mesh.surface_get_material(i)
    if material!=null and materials.has(material.resource_name) and material!=materials[material.resource_name]:
     obj.mesh.surface_set_material(i,materials[material.resource_name])
 add_child(body)
 portrait_kind=actor
 if not cloth_shader:
  cloth_shader=Shader.new()
  cloth_shader.code=FileAccess.get_file_as_string("res://actor.gdshader")
 var cloth=cloth_shader
 for obj in body.find_children("*","MeshInstance3D",true,false):
  if obj.name=="KnitCap":headwear=obj
  if obj.name=="CapDistance":
   distant_cap=obj
   obj.hide()
  if obj.name.begins_with("Portrait") and (obj.name.contains("Teeth") or obj.name.contains("Tongue") or obj.name.contains("Eyelash") or obj.name.contains("Eyebrow")):
   details.append(obj)
  for index in obj.get_blend_shape_count():
   expressions.append([obj,index,obj.mesh.get_blend_shape_name(index)])
  for i in obj.mesh.get_surface_count():
   var src=obj.mesh.surface_get_material(i)
   if not src:continue
   var key=src.resource_name
   if key.begins_with("Portrait ") and key!="Portrait Skin":
    if key.contains("Hair") or key.contains("Eyebrow") or key.contains("Eyelash"):
     src.metallic_specular=.04
     src.roughness=.92
     src.cull_mode=BaseMaterial3D.CULL_DISABLED
     if key.contains("Hair"):
      src.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
      src.alpha_scissor_threshold=.28
      hair_mat=src.duplicate()
      obj.set_surface_override_material(i,hair_mat)
     else:
      src.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
      obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if key=="Portrait Eye":
     src.albedo_color=Color(.58,.54,.49)
     src.roughness=.46
     src.metallic_specular=.13
    if key=="Portrait Cornea":
     src.metallic_specular=.24
     src.roughness=.28
    if key=="Portrait Iris":
     if not iris_shader:
      iris_shader=Shader.new()
      iris_shader.code=FileAccess.get_file_as_string("res://iris.gdshader")
     iris_material=ShaderMaterial.new()
     iris_material.shader=iris_shader
     iris_material.set_shader_parameter("pigment",src.albedo_texture)
     obj.set_surface_override_material(i,iris_material)
    continue
   if key.begins_with("Ember") or key=="Old brass":continue
   var m=ShaderMaterial.new()
   m.shader=cloth
   var color=src.albedo_color.srgb_to_linear()
   if key=="Hands":color=Color(.244,.146,.1)
   elif key=="Weathered canvas":color=Color(.095,.106,.102) if actor!="Burned" else Color(.143,.118,.098)
   elif key=="Oxide red wool":color=Color(.205,.083,.045)
   elif key=="Wool":color=Color(.089,.069,.056)
   elif key in ["Hair","Chestnut","Boot leather","Skin"]:color=color.lerp(src.albedo_color,.32)
   m.set_shader_parameter("dye",Vector3(color.r,color.g,color.b))
   m.set_shader_parameter("face",key=="Portrait Skin")
   m.set_shader_parameter("jacket",key=="Depot jacket")
   m.set_shader_parameter("infected",actor=="Burned")
   m.set_shader_parameter("wool",key=="Oxide red wool")
   m.set_shader_parameter("denim",key=="Rail denim")
   m.set_shader_parameter("hands",key=="Hands")
   if key in ["Depot jacket","Rail denim"]:
    var fabric_map=src.roughness_texture if src.roughness_texture else src.metallic_texture
    if fabric_map:m.set_shader_parameter("orm",fabric_map)
   if src.normal_texture:m.set_shader_parameter("folds",src.normal_texture)
   if src.albedo_texture:m.set_shader_parameter("portrait",src.albedo_texture)
   m.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
   obj.set_surface_override_material(i,m)
 skeleton=body.find_children("*","Skeleton3D",true,false)[0]
 playback=body.find_children("*","AnimationPlayer",true,false)[0]
 var clip=playback.get_animation_list()[0]
 playback.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 playback.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 playback.play(clip)
 for i in skeleton.get_bone_count():
  var bone=skeleton.get_bone_name(i).replace("_",".")
  joints[bone]=i
  rest[bone]=skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
  axes[bone]=skeleton.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion()
 if not maps.has(actor):
  human_map=BoneMap.new()
  human_map.profile=SkeletonProfileHumanoid.new()
  var names={"Hips":"Pelvis","Spine":"Spine","Neck":"Neck","Head":"Head","Jaw":"Jaw"}
  for side in ["Left","Right"]:
   for entry in [["UpperArm","UpperArm"],["LowerArm","Forearm"],["Hand","Hand"],["UpperLeg","Thigh"],["LowerLeg","Shin"],["Foot","Boot"],["Eye","Eye"]]:
    names[side+entry[0]]=entry[1]+(".L" if side=="Left" else ".R")
  for key in names:
   human_map.set_skeleton_bone_name(key,skeleton.get_bone_name(joints[names[key]]))
  maps[actor]=human_map
 else:human_map=maps[actor]
 # A close-fitting inner collar covers the neck seam during head turns.
 var collar=ShaderMaterial.new()
 collar.shader=cloth
 collar.set_shader_parameter("wool",true)
 collar.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
 collar.set_shader_parameter("dye",Vector3(.088,.064,.05) if actor!="Burned" else Vector3(.29,.173,.066))
 var neck=skeleton.get_bone_global_rest(joints.Head).origin
 socket("Neck").add_child(gaiter)
 gaiter.scale=Vector3(.92,.9,.91)
 gaiter.position=Vector3(0,-.013,0)+neck-skeleton.get_bone_global_rest(joints.Neck).origin
 g.mesh(gaiter,Vector3(0,-.022,-.019),Vector3(.163,.116,.169),collar,2)
 for j in 3:
  var fold=MeshInstance3D.new()
  fold.mesh=TorusMesh.new()
  fold.mesh.inner_radius=.052+j*.009
  fold.mesh.outer_radius=.109+j*.009
  fold.position=Vector3(.004,-.014-.026*j,-.033)
  fold.rotation=Vector3(.22,.0,-.076+.059*j)
  fold.scale.z=1.12
  fold.material_override=collar
  gaiter.add_child(fold)
 for side in [".L",".R"]:
  var links=[]
  for part in ["UpperArm","Forearm","Hand"]:
   links.append(skeleton.get_bone_global_rest(joints[part+side]).origin)
  arms[side]=links
  var upper:Vector3=links[1]-links[0]
  var lower:Vector3=links[2]-links[1]
  var upper_len:float=upper.length()
  var lower_len:float=lower.length()
  arm_ik[side]=[upper.normalized(),lower.normalized(),absf(upper_len-lower_len)+.001,upper_len+lower_len-.001,upper.length_squared(),lower.length_squared()]
 if "--portraits" in OS.get_cmdline_user_args():print(name," ",clip," ",joints.keys())

func pose(bone,rot):
 var q=axes[bone]
 skeleton.set_bone_pose_rotation(joints[bone],rest[bone]*q.inverse()*Quaternion.from_euler(rot)*q)

func face(dt,look,mouth,squint=0.):
 clock+=dt
 if breath_tree:
  breath_mix=lerpf(breath_mix,clampf(mouth+.8*squint,0.,1.),1.-exp(-dt*3.1))
  breath_tree.set("parameters/blend_position",breath_mix)
  breath_tree.advance(dt)
  skeleton.set_bone_pose_scale(joints.Head,Vector3.ONE*skull_scale)
 elif playback.is_playing():
  playback.advance(dt)
  skeleton.set_bone_pose_scale(joints.Head,Vector3.ONE*skull_scale)
 var distance_sq=0.
 var camera=get_viewport().get_camera_3d()
 if camera:distance_sq=global_position.distance_squared_to(camera.global_position)
 var limit=[4.5,8.,14.][g.character_quality]
 var detailed=distance_sq<pow(limit+(.65 if lid_detail else 0.),2)
 if headwear and distant_cap and wears_cap and is_visible_in_tree() and name!="Asleep":
  # Slight camera/rail movement must not alternate two very different meshes every frame.
  var cap_dist:float=limit*.56+(.36 if headwear.visible else -.23)
  var fine:bool=distance_sq<cap_dist*cap_dist
  if fine!=headwear.visible:
   headwear.visible=fine
   distant_cap.visible=not fine
 if detailed!=lid_detail:
  lid_detail=detailed
  for mesh in details:mesh.visible=detailed
 var blend_weight=1.-exp(-dt*6.8)
 gaze=gaze.lerp(look.clamp(Vector3(-.72,-1.23,-.52),Vector3(.78,1.23,.52)),blend_weight)
 var nod=Vector3(.009*sin(clock*1.83+offset),.012*sin(clock*1.1),0)
 var neck_turn=gaze*Vector3(.23,.29,.26)
 pose("Neck",neck_turn+nod)
 pose("Head",gaze-neck_turn)
 neck_lag=neck_lag.lerp(gaze,1.-exp(-dt*4.))
 gaiter.rotation=neck_lag*.26
 phoneme=lerpf(phoneme,clampf(mouth,0.,1.),1.-exp(-dt*18.))
 pose("Jaw",Vector3(.167*phoneme,0,.008*sin(clock*7.)*phoneme))
 if not detailed:return
 expression_delta+=dt
 if distance_sq>10. and expression_delta<[.10,.066,.033][g.character_quality]:return
 dt=expression_delta
 expression_delta=0.
 hair_lag=lerpf(hair_lag,clampf((last_turn-gaze.y)*.3/maxf(.012,dt)+.11*sin(clock*2.+offset),-.85,.85),1.-exp(-dt*9.))
 last_turn=gaze.y
 brow=lerpf(brow,clampf(squint*1.9+phoneme*.45+.09*sin(clock*1.61),0.,1.),blend_weight)
 blink_in-=dt
 blink_phase+=dt
 fixation-=dt
 if fixation<=0.:
  fixation=motion_rng.randf_range(.35,1.7)
  dart=Vector2(motion_rng.randf_range(-.09,.09),motion_rng.randf_range(-.045,.045))
 if blink_in<=0.:
  blink_phase=0.
  blink_in=motion_rng.randf_range(2.2,5.9)
 var blink=smoothstep(.0,.063,blink_phase)*(1.-smoothstep(.085,.204,blink_phase))
 var tracking=Vector2(look.y-gaze.y,look.x-gaze.x)*1.32
 eyes=eyes.lerp((tracking+dart).limit_length(.38),1.-exp(-dt*26.))
 for e in expressions:
  var amount=0.
  match e[2]:
   "blink_left","blink_right":amount=maxf(blink,squint*.68)
   "look_left":amount=maxf(0.,eyes.x)
   "look_right":amount=maxf(0.,-eyes.x)
   "look_up":amount=maxf(0.,-eyes.y)
   "look_down":amount=maxf(0.,eyes.y)
   "hair_lag":amount=hair_lag
   "concern":amount=brow
   "round_lips":amount=phoneme*(.52+.37*sin(clock*11.+offset))
   _:continue
  e[0].set_blend_shape_value(e[1],amount)

# Solve the arm in skeleton space. The elbow pole follows the original bend.
func orient(bone,q):
 var i=joints[bone]
 var parent=skeleton.get_bone_global_pose(skeleton.get_bone_parent(i))
 skeleton.set_bone_pose_rotation(i,parent.basis.get_rotation_quaternion().inverse()*q*axes[bone])

func reach_arm(side,target,pole,hand_q):
 var rig:Array=arm_ik[side]
 var a=skeleton.get_bone_global_pose(joints["UpperArm"+side]).origin
 var delta=target-a
 var direction=delta.normalized()
 var length=clampf(delta.length(),rig[2],rig[3])
 var along=(rig[4]-rig[5]+length*length)/(2.*length)
 var bend=(pole-a).slide(direction).normalized()
 var elbow=a+direction*along+bend*sqrt(maxf(0.,rig[4]-along*along))
 orient("UpperArm"+side,Quaternion(rig[0],(elbow-a).normalized()))
 orient("Forearm"+side,Quaternion(rig[1],(a+direction*length-elbow).normalized()))
 orient("Hand"+side,hand_q)

func setup_breath():
 if mist_shader==null:
  mist_shader=Shader.new()
  mist_shader.code="""shader_type spatial;
 render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
 varying float breath_alpha;
 void vertex(){
  breath_alpha=INSTANCE_CUSTOM.r;
  VERTEX.xy*=INSTANCE_CUSTOM.g;
  MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
 }
 void fragment(){
  vec2 p=UV*2.-1.;
  float r=dot(p,p)+.055*sin(12.*p.x+sin(7.*p.y))*sin(9.*p.y);
  ALBEDO=vec3(.69,.78,.85);
  ALPHA=.064*breath_alpha*pow(max(0.,1.-r),2.);
 }"""
  mist_quad=QuadMesh.new()
  mist_quad.size=Vector2(1.3,1.)
  mist_material=ShaderMaterial.new()
  mist_material.shader=mist_shader
 var data:=MultiMesh.new()
 data.transform_format=MultiMesh.TRANSFORM_3D
 data.use_custom_data=true
 data.mesh=mist_quad
 data.instance_count=BREATH_TRAIL
 data.visible_instance_count=0
 data.custom_aabb=AABB(Vector3(-1.12,-1.7,-1.12),Vector3(2.24,4.0,2.52))
 puff_batch=MultiMeshInstance3D.new()
 puff_batch.name="ColdBreath"
 puff_batch.multimesh=data
 puff_batch.material_override=mist_material
 puff_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(puff_batch)
 puff_batch.hide()
 puff_origins.resize(BREATH_TRAIL)
 puff_velocities.resize(BREATH_TRAIL)

func hide_breath():
 if puff_batch!=null and puff_batch.visible:
  puff_batch.hide()
  puff_batch.multimesh.visible_instance_count=0
 puff_history=0

func exhale(dt,cold,period):
 if not cold:
  breath_time=0.
  hide_breath()
  return
 # Keep the authored phase even while camera distance suppresses presentation.
 breath_time=fmod(breath_time+dt,period)
 var camera:=get_viewport().get_camera_3d()
 var bound:float=[6.8,10.5,15.][clampi(int(g.character_quality),0,2)]
 var distance_sq:float=camera.global_position.distance_squared_to(global_position) if camera!=null else INF
 if not is_visible_in_tree() or distance_sq>=bound*bound:
  hide_breath()
  return
 var begin:=bound-2.0
 var fade:=1.-smoothstep(begin*begin,bound*bound,distance_sq)
 if puff_batch==null:setup_breath()
 var data:=puff_batch.multimesh
 var was_hold:=puff_history
 puff_history=0
 var count:=0
 var have_head:=false
 var head:=Transform3D.IDENTITY
 var mouth:=Vector3.ZERO
 var id:int=joints.Head
 for i in BREATH_TRAIL:
  var t:float=breath_time-i*.052
  if t<0. or t>=1.12:continue
  var flag:=1<<i
  puff_history|=flag
  if t<=dt or not (was_hold&flag):
   if not have_head:
    head=skeleton.get_bone_global_pose(id)*skeleton.get_bone_global_rest(id).affine_inverse()
    mouth=skeleton.get_bone_global_rest(id).origin+Vector3(0,-.013,.126)
    have_head=true
   puff_origins[i]=head*mouth
   puff_velocities[i]=head.basis*Vector3(.025*sin(i*2.7),-.027,.16)
  var alpha:=smoothstep(0.,.11,t)*(1.-smoothstep(.24,1.12,t))*fade
  if alpha<=.001:continue
  var point:=puff_origins[i]+puff_velocities[i]*(1.-exp(-3.*t))+Vector3(.034*sin(i+t*3.)*t,.105*t*t,0)
  data.set_instance_transform(count,Transform3D(Basis.IDENTITY,point))
  # Shader-driven alpha also works in OpenGL Compatibility, unlike geometry transparency.
  data.set_instance_custom_data(count,Color(alpha,.032+.14*t,0.,1.))
  count+=1
 if count!=data.visible_instance_count:data.visible_instance_count=count
 puff_batch.visible=count>0

func build(builder):
 setup(builder,"Sanka")
 dress(0)
 position=Vector3(-.974,0,.62)
 mug=Node3D.new()
 add_child(mug)
 mug.position=TABLE
 g.make_cup(mug)
 mug.scale=Vector3.ONE*.92
 for part in mug.get_children():
  if part.mesh is CylinderMesh:
   part.mesh=part.mesh.duplicate()
   part.mesh.radial_segments=40
 for i in [3,4,5]:
  var handle=mug.get_child(i)
  handle.position=handle.position.rotated(Vector3.UP,.76)
  handle.rotation.y=.76
 mug.get_child(0).material_override.albedo_color=Color("476668")

func animate(dt):
 var speaking=g.voice.speaking() and g.voice.cue in ["safe","tea0","tea2","tea4","roof","shutter","saved"]
 var tunnel=g.tunnel>0.
 var elapsed=34.-g.tunnel
 var alarm=tunnel and elapsed>.55
 var flinch=smoothstep(.55,.65,elapsed)*(1.-smoothstep(.68,1.36,elapsed))
 var speech=g.voice.mouth() if speaking else 0.
 if g.watch.active and g.watch.requests.speaker=="Санька" and g.watch.requests.speaker_time>0.:
  speaking=true
  speech=g.voice.mouth()
 var busy=tunnel or speaking or (g.info.text.begins_with("Дима") and g.timer>0.)
 if busy:
  routine=0.
 else:
  routine=fmod(routine+dt,22.)
 var sip=smoothstep(1.6,2.77,routine)*(1.-smoothstep(3.96,5.25,routine))
 var touch=smoothstep(7.5,8.48,routine)*(1.-smoothstep(9.12,10.15,routine))
 drink=move_toward(drink,sip,dt*1.6)
 cap=move_toward(cap,touch,dt*1.9)
 var window=smoothstep(12.,13.,routine)*(1.-smoothstep(15.,16.2,routine))
 attention=move_toward(attention,1. if busy or g.seated else 0.,dt*2.)
 var to_player=to_local(g.cam.global_position)-Vector3(-.028,1.278,.324)
 var look=lerpf(.39,clampf(atan2(to_player.x,to_player.z),-1.,1.),attention)
 var nod=lerpf(.16,clampf(-atan2(to_player.y,Vector2(to_player.x,to_player.z).length()),-.35,.22),attention)
 look=lerpf(look,-.81,window)
 nod+=cap*(.10+.044*sin(clock*11.))+.027*sin(clock*1.6)+speech*.069
 if alarm:
  look=-.76 if elapsed<5. else .95
  nod=-.32-.21*flinch if elapsed<5. else -.12
 var tilt=smoothstep(.78,1.,drink)*(.945+.055*sin(clock*8.))
 face(dt,Vector3(lerpf(nod,-.095,tilt),lerpf(look,.12,drink),.105-.19*cap-.18*flinch),speech*(1.-drink),.24*tilt+.45*flinch+.12*speech)
 var gesture=.72*maxf(0.,sin(clock*2.35)) if speaking else 0.
 lift=lerpf(lift,maxf(flinch,gesture),1.-exp(-dt*9.))
 pose("Forearm.R",Vector3(-.42*lift,.105*lift,0))
 pose("Hand.R",Vector3(.16*lift,0,-.31*lift))
 var arc=sin(PI*drink)
 mug.position=TABLE.lerp(Vector3(-.008,1.152,.531),drink)+Vector3(.026,.05,.058)*arc
 mug.rotation.x=-.48*tilt
 var grasp=mug.position+mug.quaternion*Vector3(.125,-.007,-.009)
 var wrist=grasp.lerp(Vector3(.197,1.284+.013*sin(clock*11.),.423),cap)
 wrist+=Vector3(.135,.035,.092)*sin(PI*cap)
 var hand=mug.quaternion.slerp(Quaternion.from_euler(Vector3(.0,-.56,-.63)),cap)
 # Story dialogue/tunnel and either authored contact own the hand. Idle may release it.
 if drink>.00005 or cap>.00005:
  story_mug_tuck=0.
 elif busy:
  story_mug_tuck=move_toward(story_mug_tuck,0.,dt*4.4)
 else:
  var target_tuck:=STORY_GESTURES.mug_idle_tuck(routine)
  story_mug_tuck=move_toward(story_mug_tuck,target_tuck,dt*4.4)
 if story_mug_tuck>.00001:
  wrist+=STORY_GESTURES.setdown_offset(story_mug_tuck)
  hand=hand.slerp(Quaternion.from_euler(Vector3(-.12,-.15,.095)),story_mug_tuck)
 reach_arm(".L",wrist,Vector3(.287+.14*cap,.911+.092*cap,.418),hand)
 exhale(dt,not g.power or tunnel,3.8)

# Express fittings in the original portrait axes while following the posed bone.
func socket(bone):
 var bone_link=BoneAttachment3D.new()
 skeleton.add_child(bone_link)
 bone_link.bone_idx=joints[bone]
 var pivot=Node3D.new()
 bone_link.add_child(pivot)
 pivot.basis=skeleton.get_bone_global_rest(joints[bone]).basis.inverse()
 return pivot

func trim_material(hex):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.roughness=.72
 if hex=="9b8054" or hex=="bc9052":
  m.metallic=.64
  m.roughness=.41
 return m

func apply_portrait(id):
 wears_cap=id<8 or id%4 in [0,1]
 if headwear:headwear.visible=wears_cap
 if distant_cap:distant_cap.hide()
 if hair_mat:
  hair_mat.albedo_color=Color(["55392b","39271e","664636","33292a","726251","47311e"][posmod(id,6)])
 motion_rng.seed=7919+abs(id)*811
 fixation=motion_rng.randf_range(.1,.8)
 blink_in=motion_rng.randf_range(.7,3.8)
 if iris_material:
  iris_material.set_shader_parameter("tint",Color(["593f28","4d635e","68452c","454f32","405775"][posmod(id,5)]))
 for e in expressions:
  match e[2]:
   "nose_width","nose_length","chin","jaw_width","cheekbones","lips","mouth_width","ear_size":
    var v=motion_rng.randf_range(-.74,.74)
    if portrait_kind=="Burned":v*=.35
    e[0].set_blend_shape_value(e[1],v)
 # Uniform scaling about the skull base keeps the eyes, jaw and accessories aligned.
 skull_scale=motion_rng.randf_range(.925,.974)
 skeleton.set_bone_pose_scale(joints.Head,Vector3.ONE*skull_scale)

func breathing_graph():
 # Blend the imported rest performance with a faster, heavier respiratory cycle.
 var library=AnimationLibrary.new()
 var base=playback.get_animation_list()[0]
 var alert=playback.get_animation(base).duplicate()
 for track in alert.get_track_count():
  for idx in alert.track_get_key_count(track):
   alert.track_set_key_time(track,idx,alert.track_get_key_time(track,idx)*.66)
   if alert.track_get_type(track)==Animation.TYPE_ROTATION_3D and str(alert.track_get_path(track)).ends_with(":Spine"):
    var q=alert.track_get_key_value(track,idx)
    alert.track_set_key_value(track,idx,rest.Spine.slerp(q,1.6))
 alert.length*=.66
 library.add_animation("Alert",alert)
 playback.add_animation_library("Portrait",library)
 playback.stop()
 breath_tree=AnimationTree.new()
 var space=AnimationNodeBlendSpace1D.new()
 space.min_space=0.
 space.max_space=1.
 for i in 2:
  var clip_node=AnimationNodeAnimation.new()
  clip_node.animation=base if i==0 else "Portrait/Alert"
  space.add_blend_point(clip_node,float(i))
 breath_tree.tree_root=space
 breath_tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 playback.get_parent().add_child(breath_tree)
 breath_tree.anim_player=breath_tree.get_path_to(playback)
 breath_tree.active=true

func dress(id,coat=Vector3.ZERO):
 if playback.is_playing():breathing_graph()
 apply_portrait(id)
 offset=fposmod(id*.813+.53,2.13)
 var variants=["884132","4c6069","796249","966540","486048","554239","347071","4c6385"]
 var color=Color(variants[posmod(id,8)]).srgb_to_linear()
 var fabric=gaiter.get_child(0).material_override
 fabric.set_shader_parameter("dye",Vector3(color.r,color.g,color.b))
 for obj in find_children("*","MeshInstance3D",true,false):
  if not obj.mesh:continue
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if not mat is ShaderMaterial:continue
   var key=obj.mesh.surface_get_material(i).resource_name
   if key in ["Portrait Skin","Hands"]:
    mat.set_shader_parameter("age",.16+.55*fposmod(offset,1.))
    mat.set_shader_parameter("complexion",offset)
    mat.set_shader_parameter("stubble",.53 if id in [1,2,4,6,9,12,14,23,26] else .06)
   if key=="Depot jacket" and coat!=Vector3.ZERO:mat.set_shader_parameter("uniform_color",coat)
   if key in ["Wool","Oxide red wool","Weathered canvas","Tweed"] and coat!=Vector3.ZERO:mat.set_shader_parameter("dye",coat*.71)
   if id<0 and key in ["Portrait Skin","Hands"]:mat.set_shader_parameter("reaction",.79)
 var head=socket("Head")
 var metal=trim_material("9b8054")
 var dark=trim_material("251f1c")
 if id<0:
  for s in [-1,1]:
   var shard=Vector3(.073*s,.043,.082)
   for i in 4:
    var end=shard+Vector3(.007*s,-.013,-.012+.006*sin(i*2.))
    var ridge=g.mesh(head,(shard+end)*.5,Vector3(.009,.027,.014),dark,2)
    ridge.rotation=Vector3(.52,0,.37*s)
    shard=end
  return
 # A ribbed scarf with a tucked, asymmetric end.
 for j in 3:
  var hem=g.mesh(gaiter,Vector3(-.011,-.081-.017*j,.018),Vector3(.267-.006*j,.062,.197),fabric,2)
  hem.rotation.z=-.13+.061*j
 if id in [1,6,9,12,22,25] or (id>26 and id%11==0):
  # Leather ear defenders, hinged arms and brass rivets.
  for s in [-1,1]:
   g.mesh(head,Vector3(.108*s,.077,-.012),Vector3(.018,.163,.029),dark,2).rotation.x=.12
   g.mesh(head,Vector3(.103*s,.032,-.014),Vector3(.058,.115,.098),fabric,2)
   g.mesh(head,Vector3(.13*s,.038,-.014),Vector3(.013,.072,.062),dark,2)
   g.mesh(head,Vector3(.137*s,.038,-.014),Vector3(.01,.015,.015),metal,2)
 elif id in [3,7,10,13,20,24] or (id>26 and id%9==0):
  # Dust goggles kept on the forehead.
  for s in [-1,1]:
   var loc=Vector3(.046*s,.153,.102)
   var trim=g.mesh(head,loc,Vector3(.091,.071,.047),dark,2)
   trim.rotation.y=s*.27
   g.mesh(head,loc+Vector3(.004*s,0,.014),Vector3(.077,.059,.038),metal,2).rotation.y=s*.27
   g.mesh(head,loc+Vector3(.006*s,0,.022),Vector3(.068,.05,.028),trim_material("27383e"),2).rotation.y=s*.27
   g.mesh(head,Vector3(.105*s,.146,.018),Vector3(.018,.029,.15),dark,2).rotation.y=-s*.18
  g.mesh(head,Vector3(0,.15,.116),Vector3(.031,.017,.012),dark)
 elif id in [4,5,14,21]:
  g.mesh(head,Vector3(.005,.193,-.014),Vector3(.235,.17,.262),fabric,2)
  for j in 3:
   g.mesh(head,Vector3(0,.136+j*.012,-.008),Vector3(.247,.058,.274),fabric,2)
 # Double stitched shoulder patches and tailored cuffs.
 for s in [-1,1]:
  var side=".L" if s==1 else ".R"
  var sleeve=socket("UpperArm"+side)
  var axis=(arms[side][1]-arms[side][0]).normalized()
  var band=g.mesh(sleeve,axis*.153,Vector3(.178,.069,.178),fabric,1)
  band.quaternion=Quaternion(Vector3.UP,axis)
  for d in [-1.,1.]:
   var seam=g.mesh(sleeve,axis*(.153+.026*d),Vector3(.18,.005,.18),metal,1)
   seam.quaternion=band.quaternion
  var cuff=socket("Forearm"+side)
  var lower=arms[side][2]-arms[side][1]
  var trim=g.mesh(cuff,lower*.864,Vector3(.119,.059,.115),fabric,1)
  trim.quaternion=Quaternion(Vector3.UP,lower.normalized())
