extends Node3D
# GLB files are read directly so the Windows build also works before editor import.
static var templates={}
var g
var skeleton:Skeleton3D
var playback:AnimationPlayer
var clock=0.
var lift=0.
var gaze=Vector3(.09,.23,.17)
var expressions=[]
var joints={}
var rest={}
var axes={}

func setup(builder,actor):
 g=builder.game
 name=actor
 builder.car.add_child(self)
 if not templates.has(actor):
  var document=GLTFDocument.new()
  var state=GLTFState.new()
  var error=document.append_from_file("res://"+actor+".glb",state)
  if error!=OK:
   push_error("Could not load "+actor+" "+str(error))
   return
  var model=document.generate_scene(state)
  var packed=PackedScene.new()
  packed.pack(model)
  templates[actor]=packed
  model.free()
 var body=templates[actor].instantiate()
 add_child(body)
 var cloth=Shader.new()
 cloth.code=FileAccess.get_file_as_string("res://actor.gdshader")
 for obj in body.find_children("*","MeshInstance3D",true,false):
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
     src.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
     src.alpha_scissor_threshold=.32
     src.cull_mode=BaseMaterial3D.CULL_DISABLED
    if key=="Portrait Eye":src.albedo_color=Color(.56,.48,.42)
    if key=="Portrait Cornea":src.metallic_specular=.12
    if key=="Portrait Iris":src.albedo_color=Color(.26,.205,.157)
    continue
   if key.begins_with("Ember") or key=="Old brass":continue
   var m=ShaderMaterial.new()
   m.shader=cloth
   var color=src.albedo_color.srgb_to_linear()
   if key=="Hands":color=Color(.19,.109,.074)
   elif key=="Weathered canvas":color=Color(.095,.106,.102) if actor=="Sanka" else Color(.143,.118,.098)
   elif key=="Oxide red wool":color=Color(.205,.083,.045)
   elif key=="Wool":color=Color(.089,.069,.056)
   elif key in ["Hair","Chestnut","Boot leather","Skin"]:color=color.lerp(src.albedo_color,.32)
   m.set_shader_parameter("dye",Vector3(color.r,color.g,color.b))
   m.set_shader_parameter("face",key=="Portrait Skin")
   m.set_shader_parameter("jacket",key=="Depot jacket")
   m.set_shader_parameter("infected",actor=="Burned")
   m.set_shader_parameter("wool",key=="Oxide red wool")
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
 if "--portraits" in OS.get_cmdline_user_args():print(name," ",clip," ",joints.keys())

func pose(bone,rot):
 var q=axes[bone]
 skeleton.set_bone_pose_rotation(joints[bone],rest[bone]*q.inverse()*Quaternion.from_euler(rot)*q)

func face(dt,look,mouth):
 clock+=dt
 playback.advance(dt)
 gaze=gaze.lerp(look,1.-exp(-dt*5.8))
 pose("Head",gaze)
 pose("Jaw",Vector3(.118*mouth,0,0))
 var blink=1.-smoothstep(.013,.109,absf(fmod(clock,3.83)-2.51))
 var horizontal=clampf((look.y-gaze.y)*1.75+.09*sin(floor(clock*1.6)*7.1),-.56,.56)
 var vertical=clampf(gaze.x-.03+.042*cos(clock*2.),-.4,.4)
 for e in expressions:
  var amount=0.
  match e[2]:
   "blink_left","blink_right":amount=blink
   "look_left":amount=maxf(0.,horizontal)
   "look_right":amount=maxf(0.,-horizontal)
   "look_up":amount=maxf(0.,vertical)
   "look_down":amount=maxf(0.,-vertical)
  e[0].set_blend_shape_value(e[1],amount)

func build(builder):
 setup(builder,"Sanka")
 position=Vector3(-.974,0,.62)

func animate(dt):
 var speaking=g.info.text.begins_with("Санька") and g.timer>1.3
 var speech=absf(sin(clock*12.)*cos(clock*5.)) if speaking else 0.
 var look=.207 if g.seated else .49
 var nod=.055 if g.tea else .184
 if g.tunnel>0.:
  look=-.83 if g.tunnel>29. else .95
  nod=-.23
 face(dt,Vector3(nod+.013*sin(clock*1.6)+speech*.052,look+.026*sin(clock),.17 if g.tunnel<=0. else -.05),speech)

 var startle=1.-smoothstep(.0,1.3,absf(g.tunnel-33.1))
 var gesture=.42*maxf(0.,sin(clock*2.35)) if speaking else 0.
 lift=lerpf(lift,maxf(startle,gesture),1.-exp(-dt*6.))
 pose("Forearm.R",Vector3(-.25*lift,.067*lift,0))
 pose("Hand.R",Vector3(.115*lift,0,-.17*lift))
