extends Node3D
# GLB files are read directly so the Windows build also works before editor import.
static var templates={}
var g
var skeleton:Skeleton3D
var playback:AnimationPlayer
var clock=0.
var lift=0.
var mug:Node3D
var routine=0.
var drink=0.
var cap=0.
var puff=[]
var breath_time=0.
var arms={}
var attention=0.
var gaiter=Node3D.new()
const TABLE=Vector3(.022,.911,.667)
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

func setup(builder,actor):
 g=builder.game
 name=actor
 builder.car.add_child(self)
 var body=load_body(actor)
 # The driver GLB shares the portrait and jacket textures with Sanka.
 if actor=="Driver":
  var source=load_body("Sanka")
  var materials={}
  for obj in source.find_children("*","MeshInstance3D",true,false):
   for i in obj.mesh.get_surface_count():
    var material=obj.mesh.surface_get_material(i)
    materials[material.resource_name]=material
  for obj in body.find_children("*","MeshInstance3D",true,false):
   for i in obj.mesh.get_surface_count():
    var key=obj.mesh.surface_get_material(i).resource_name
    if key in materials:obj.mesh.surface_set_material(i,materials[key])
  source.free()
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
   elif key=="Weathered canvas":color=Color(.095,.106,.102) if actor!="Burned" else Color(.143,.118,.098)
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
 # A close-fitting inner collar covers the neck seam during head turns.
 var collar=ShaderMaterial.new()
 collar.shader=cloth
 collar.set_shader_parameter("wool",true)
 collar.set_shader_parameter("pat",g.metal.get_shader_parameter("pat"))
 collar.set_shader_parameter("dye",Vector3(.088,.064,.05) if actor!="Burned" else Vector3(.29,.173,.066))
 var neck=skeleton.get_bone_global_rest(joints.Head).origin
 add_child(gaiter)
 gaiter.position=neck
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
  if j==0:
   gaiter.add_child(fold)
  else:
   fold.position+=neck
   add_child(fold)
 setup_breath()
 for side in [".L",".R"]:
  var links=[]
  for part in ["UpperArm","Forearm","Hand"]:
   links.append(skeleton.get_bone_global_rest(joints[part+side]).origin)
  arms[side]=links
 if "--portraits" in OS.get_cmdline_user_args():print(name," ",clip," ",joints.keys())

func pose(bone,rot):
 var q=axes[bone]
 skeleton.set_bone_pose_rotation(joints[bone],rest[bone]*q.inverse()*Quaternion.from_euler(rot)*q)

func face(dt,look,mouth,squint=0.):
 clock+=dt
 playback.advance(dt)
 gaze=gaze.lerp(look,1.-exp(-dt*5.8))
 pose("Head",gaze)
 gaiter.rotation=gaze*.78
 pose("Jaw",Vector3(.118*mouth,0,0))
 var blink=1.-smoothstep(.013,.109,absf(fmod(clock,3.83)-2.51))
 var horizontal=clampf((look.y-gaze.y)*1.75+.09*sin(floor(clock*1.6)*7.1),-.56,.56)
 var vertical=clampf(gaze.x-.03+.042*cos(clock*2.),-.4,.4)
 for e in expressions:
  var amount=0.
  match e[2]:
   "blink_left","blink_right":amount=maxf(blink,squint)
   "look_left":amount=maxf(0.,horizontal)
   "look_right":amount=maxf(0.,-horizontal)
   "look_up":amount=maxf(0.,vertical)
   "look_down":amount=maxf(0.,-vertical)
  e[0].set_blend_shape_value(e[1],amount)

# Solve the arm in skeleton space. The elbow pole follows the original bend.
func orient(bone,q):
 var i=joints[bone]
 var parent=skeleton.get_bone_global_pose(skeleton.get_bone_parent(i))
 skeleton.set_bone_pose_rotation(i,parent.basis.get_rotation_quaternion().inverse()*q*axes[bone])

func reach_arm(side,target,pole,hand_q):
 var links=arms[side]
 var a=skeleton.get_bone_global_pose(joints["UpperArm"+side]).origin
 var upper=links[1]-links[0]
 var lower=links[2]-links[1]
 var delta=target-a
 var direction=delta.normalized()
 var length=clampf(delta.length(),absf(upper.length()-lower.length())+.001,upper.length()+lower.length()-.001)
 var along=(upper.length_squared()-lower.length_squared()+length*length)/(2.*length)
 var bend=(pole-a).slide(direction).normalized()
 var elbow=a+direction*along+bend*sqrt(maxf(0.,upper.length_squared()-along*along))
 orient("UpperArm"+side,Quaternion(upper.normalized(),(elbow-a).normalized()))
 orient("Forearm"+side,Quaternion(lower.normalized(),(a+direction*length-elbow).normalized()))
 orient("Hand"+side,hand_q)

func setup_breath():
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
 void vertex(){
  MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);

 }
 void fragment(){
  vec2 p=UV*2.-1.;
  float r=dot(p,p)+.055*sin(12.*p.x+sin(7.*p.y))*sin(9.*p.y);
  ALBEDO=vec3(.69,.78,.85);
  ALPHA=.064*pow(max(0.,1.-r),2.);
 }"""
 var mist=ShaderMaterial.new()
 mist.shader=shader
 for i in 12:
  var w=MeshInstance3D.new()
  w.mesh=QuadMesh.new()
  w.material_override=mist
  w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(w)
  w.hide()
  puff.append(w)

func exhale(dt,cold,period):
 if not cold:
  breath_time=0.
  for w in puff:w.hide()
  return
 breath_time=fmod(breath_time+dt,period)
 for i in puff.size():
  var w=puff[i]
  var t=breath_time-i*.052
  w.visible=t>=0 and t<1.12
  if not w.visible:continue
  if t<=dt or not w.has_meta("origin"):
   var id=joints.Head
   var head=skeleton.get_bone_global_pose(id)*skeleton.get_bone_global_rest(id).affine_inverse()
   var mouth=skeleton.get_bone_global_rest(id).origin+Vector3(0,-.013,.126)
   w.set_meta("origin",head*mouth)
   w.set_meta("flow",head.basis*Vector3(.025*sin(i*2.7),-.027,.16))
  w.position=w.get_meta("origin")+w.get_meta("flow")*(1.-exp(-3.*t))+Vector3(.034*sin(i+t*3.)*t,.105*t*t,0)
  w.mesh.size=Vector2(1.3,1.)*(.032+.14*t)
  w.transparency=1.-smoothstep(0.,.11,t)*(1.-smoothstep(.24,1.12,t))

func build(builder):
 setup(builder,"Sanka")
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
 var speaking=g.voice.playing and g.voice.cue in ["safe","tea0","tea2","tea4","roof","shutter","saved"]
 var tunnel=g.tunnel>0.
 var elapsed=34.-g.tunnel
 var alarm=tunnel and elapsed>.55
 var flinch=smoothstep(.55,.65,elapsed)*(1.-smoothstep(.68,1.36,elapsed))
 var speech=g.voice.mouth() if speaking else 0.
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
 reach_arm(".L",wrist,Vector3(.287+.14*cap,.911+.092*cap,.418),hand)
 exhale(dt,not g.power or tunnel,3.8)
