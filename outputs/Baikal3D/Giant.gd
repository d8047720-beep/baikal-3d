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

func crest(rig):
 var horn=StandardMaterial3D.new()
 horn.albedo_color=Color("28252a")
 horn.roughness=.78
 var tip=StandardMaterial3D.new()
 tip.albedo_color=Color("140e14")
 for joint in ["skull","chest"]:
  var mount=BoneAttachment3D.new()
  rig.add_child(mount)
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
 return dist<3.35
