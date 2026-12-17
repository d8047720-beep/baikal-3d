extends Node3D
# Exterior only. All clips are in-place, travel is controlled by Watch.
var player:AnimationPlayer
var variant=0
var age=0.
var delay=0.
var facing=false
var gait=1.
var growl=AudioStreamPlayer3D.new()
var game
var rig: Skeleton3D
var visual_angles: Dictionary = {}
var plant_positions: Dictionary = {}
var plant_previous_phase: Dictionary = {}
var visual_turn_lag := 0.
var visual_clip := ""
var visual_saved: Dictionary = {}

func build(parent,kind):
 variant=kind
 game=parent.g
 growl.stream=game.voice.clip("growl")
 growl.position=Vector3.UP*(3.7 if kind==0 else 2.9)
 growl.pitch_scale=.61 if kind==0 else .8
 growl.unit_size=8.
 growl.max_distance=50.
 add_child(growl)
 parent.add_child(self)
 name="Giant"+str(kind)
 var body=preload("res://Sanka.gd").load_body("Giant")
 add_child(body)
 body.scale=Vector3(2.57,2.2,2.26) if kind==0 else Vector3(1.59,1.72,1.6)
 gait=.77 if kind==0 else 1.02
 player=body.find_children("*","AnimationPlayer",true,false)[0]
 rig=body.find_children("*","Skeleton3D",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for clip in ["Stalk","Breathe"]:
  player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 for obj in body.find_children("*","MeshInstance3D",true,false):
  var src=obj.mesh.surface_get_material(0)
  var mat=ShaderMaterial.new()
  mat.shader=Shader.new()
  mat.shader.code=FileAccess.get_file_as_string("res://giant.gdshader")
  mat.set_shader_parameter("hide_map",src.albedo_texture)
  mat.set_shader_parameter("detail",src.roughness_texture if src.roughness_texture else src.metallic_texture)
  mat.set_shader_parameter("pale",float(kind))
  obj.set_surface_override_material(0,mat)
  obj.extra_cull_margin=3.
 if kind==0:crest(body.find_children("*","Skeleton3D",true,false)[0])
 play("Breathe")
 player.advance(.28*kind)

func crest(skeleton_root):
 var horn=StandardMaterial3D.new()
 horn.albedo_color=Color("28252a")
 horn.roughness=.78
 var tip=StandardMaterial3D.new()
 tip.albedo_color=Color("140e14")
 for joint in ["skull","chest"]:
  var mount=BoneAttachment3D.new()
  skeleton_root.add_child(mount)
  mount.bone_name=joint
  for s in [-1,1]:
   for i in (3 if joint=="skull" else 6):
    var point=Vector3(s*.053,-.018+.034*i,.089) if joint=="skull" else Vector3(s*(.177-.019*i),.004+.019*i,.186)
    var axis=Vector3(s*(.64-.068*i),.23+.085*i,1.).normalized()
    var length=(.239 if joint=="skull" else .289)*(1.-i*.11)
    var radius=.029 if joint=="skull" else .044
    for j in 4:
     var tube=MeshInstance3D.new()
     var mesh=CylinderMesh.new()
     mesh.radial_segments=9
     mesh.rings=1
     mesh.height=length*.29
     mesh.bottom_radius=radius*(1.-j*.25)
     mesh.top_radius=radius*(.75-j*.25)
     tube.mesh=mesh
     tube.material_override=tip if j>=2 else horn
     mount.add_child(tube)
     tube.position=point+axis*length*.125
     tube.quaternion=Quaternion(Vector3.UP,axis)
     point+=axis*length*.25
     axis=(axis+Vector3(-.17*s,.128,0)).normalized()

func play(clip,rate=1.):
 if player.current_animation!=clip:
  player.play(clip,.22,rate)
  if clip in ["Lunge","Howl"] and game.vol>-50 and DisplayServer.get_name()!="headless":
   growl.volume_db=game.vol
   growl.play()

func silence_giant():
 growl.stop()
 growl.stream=null

func pursue(dt,dest):
 # Replay calls player.advance() directly, never this gameplay presentation path.
 _restore_presentation()
 var old_yaw:=float(rotation.y)
 growl.volume_db=game.vol
 var delta_pos=dest-position
 delta_pos.y=0.
 var dist=delta_pos.length()
 var direction=delta_pos.normalized()
 if dist>.01:
  var target=atan2(direction.x,direction.z)
  rotation.y=lerp_angle(rotation.y,target,minf(1.,dt*5.)) if facing else target
  facing=true
 age+=dt
 delay-=dt
 if not (player.is_playing() and player.current_animation in ["Lunge","Howl"]):
  if dist<3.35 and delay<=0.:
   play("Lunge")
   delay=2.8
  elif age<2. and variant==0:
   play("Howl")
  elif dist>2.45:
   play("Stalk",gait)
   position+=direction*minf(dist-2.45,dt*1.52)
   position.x=maxf(4.95 if variant==0 else 4.26,position.x)
  else:play("Breathe")
 player.advance(dt)
 if dt>0. and game.intro==null:_follow_presentation(dt,wrapf(rotation.y-old_yaw,-PI,PI))
 return dist<3.35

## Cosmetic post-mixer corrections. The world position, state timing, and all four authored assets are untouched.
func _follow_presentation(dt:float,yaw_step:float) -> void:
 if not is_instance_valid(rig):return
 var now:=str(player.current_animation)
 var d:=clampf(dt,.001,.12)
 if now!=visual_clip:
  visual_clip=now
  plant_positions.clear()
  plant_previous_phase.clear()
 var bearing:=clampf(yaw_step/d*.072,-.14,.14)
 visual_turn_lag=lerpf(visual_turn_lag,bearing,1.-exp(-d*5.8))
 if now not in ["Stalk","Breathe"]:
  # Legacy Lunge/Howl clip silhouettes and authored cues do not get additive treatment.
  return
 var phase:=player.current_animation_position/maxf(.001,player.current_animation_length)
 var asymmetry:=.78 if variant==0 else 1.0
 var wave:=sin(TAU*phase)*asymmetry
 var incl:=cos(TAU*phase)
 _turn_bone("chest",Vector3(.024*wave,-visual_turn_lag*.39,.046*wave if now=="Stalk" else .019*wave))
 _turn_bone("neck",Vector3(-.018*wave,-visual_turn_lag*.21,-.022*wave))
 _turn_bone("skull",Vector3(.014*incl,visual_turn_lag*.32,-.022*wave))
 if now=="Stalk":
  for label in ["L","R"]:
   var offset:=0. if label=="L" else .5
   var limb_phase:=fposmod(phase+offset,1.)
   if limb_phase>=.50:
    plant_positions.erase(label)
    plant_previous_phase[label]=limb_phase
    continue
   _settle_foot(label,limb_phase)

func _turn_bone(label:String,angles:Vector3) -> void:
 var i:=rig.find_bone(label)
 if i<0:return
 if not visual_angles.has(label):
  visual_angles[label]=rig.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion()
 var axis:Quaternion=visual_angles[label]
 _save_native(i)
 var native:=rig.get_bone_pose_rotation(i)
 rig.set_bone_pose_rotation(i,(native*axis.inverse()*Quaternion.from_euler(angles)*axis).normalized())

func _settle_foot(label:String,phase:float) -> void:
 var foot:=rig.find_bone("foot"+label)
 var hock:=rig.find_bone("hock"+label)
 if foot<0 or hock<0:return
 var actual:=rig.to_global(rig.get_bone_global_pose(foot).origin)
 var old_phase:=float(plant_previous_phase.get(label,phase))
 plant_previous_phase[label]=phase
 if not plant_positions.has(label) or old_phase>phase:
  plant_positions[label]=actual
  return
 var world_error:Vector3=plant_positions[label]-actual
 # Leave authored floor height and foot pitch intact; release over the final quarter of support.
 world_error.y=0.
 var soft:=smoothstep(.015,.092,phase)*(1.-smoothstep(.37,.50,phase))
 var delta:Vector3=world_error.limit_length(.18 if variant==0 else .14)*soft
 if delta.length_squared()<.0000001:return
 # Spread at most a small correction over the digitigrade lower chain; no leg rewrites.
 _translate_visual(hock,delta*.59)
 _translate_visual(foot,delta*.41)

func _translate_visual(bone:int,offset_world:Vector3) -> void:
 var parent:=rig.get_bone_parent(bone)
 if parent<0:return
 _save_native(bone)
 var global_parent:=rig.get_bone_global_pose(parent)
 var delta:Vector3=global_parent.basis.inverse()*(rig.global_basis.inverse()*offset_world)
 rig.set_bone_pose_position(bone,rig.get_bone_pose_position(bone)+delta)
 
func _save_native(bone:int) -> void:
 if not visual_saved.has(bone):
  visual_saved[bone]=[rig.get_bone_pose_position(bone),rig.get_bone_pose_rotation(bone)]

func _restore_presentation() -> void:
 if visual_saved.is_empty() or not is_instance_valid(rig):return
 # Some imported position tracks are constant and the mixer does not reapply them.
 # Restoring the pre-layer pose avoids offset buildup even on clips with constant joints.
 for bone in visual_saved:
  var native:Array=visual_saved[bone]
  rig.set_bone_pose_position(bone,native[0])
  rig.set_bone_pose_rotation(bone,native[1])
 visual_saved.clear()