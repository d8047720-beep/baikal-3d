extends SceneTree
# Run with Godot --path outputs/Baikal3D --script <absolute path> -- --menu
# Does not start a saved chapter. A GPU run additionally validates live texture bindings.
var g
var failures={}
var acts={}
var visited=[]
var pictures=0
var geometry=0
var instances=0
var boxes=0
var floors=0
var bindings=0
var gpu=false
var seen={}
var finishes={}
var samples={}
var platforms={}
var trace={}
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok:failures[msg]=failures.get(msg,0)+1
func hold(n):
 for i in n:await physics_frame
func image_stats(im,id):
 if not im or im.is_empty():
  check(false,id+" decode failed")
  return
 var min_c=1.
 var max_c=0.
 var count=0
 for x in range(0,im.get_width(),maxi(1,im.get_width()/64)):
  for y in range(0,im.get_height(),maxi(1,im.get_height()/64)):
   var c=im.get_pixel(x,y)
   min_c=minf(min_c,minf(c.r,minf(c.g,c.b)))
   max_c=maxf(max_c,maxf(c.r,maxf(c.g,c.b)))
   if c.a>.01:count+=1
 check(count>0 and max_c>min_c,id+" empty channels")
 print("IMAGE ",id," ",im.get_size())
 pictures+=1
func images():
 image_stats(Image.load_from_file("res://atlas.png"),"atlas")
 for who in ["Driver","Burned","Sanka"]:
  var data=FileAccess.get_file_as_bytes("res://"+who+".glb")
  check(data.decode_u32(8)==data.size(),who+" length")
  var end=20+data.decode_u32(12)
  var doc=JSON.parse_string(data.slice(20,end).get_string_from_utf8())
  for img in doc.get("images",[]):
   var view=doc.bufferViews[int(img.bufferView)]
   var offset=end+8+int(view.get("byteOffset",0))
   var bytes=data.slice(offset,offset+int(view.byteLength))
   var im=Image.new()
   var err=im.load_jpg_from_buffer(bytes) if img.mimeType=="image/jpeg" else im.load_png_from_buffer(bytes)
   check(err==OK,who+" "+img.name)
   image_stats(im,who+"/"+img.name)
  for tex in doc.get("textures",[]):check(int(tex.source)<doc.images.size(),who+" texture index")
 check(pictures==23,"expected atlas and 22 embedded images")

func texture(t,id):
 bindings+=1
 check(t is Texture2D and t.get_width()>0 and t.get_height()>0,"empty map "+id)

func material(m,mesh,i):
 if not m:return
 var key=m.get_instance_id()
 if seen.has(key):return
 seen[key]=true
 var format=mesh.surface_get_format(i) if mesh is ArrayMesh else Mesh.ARRAY_FORMAT_TANGENT|Mesh.ARRAY_FORMAT_TEX_UV
 if m is StandardMaterial3D:
  if m.albedo_texture:
   texture(m.albedo_texture,"albedo")
   check(format&Mesh.ARRAY_FORMAT_TEX_UV!=0,"albedo missing UV")
  if m.normal_enabled:
   texture(m.normal_texture,"normal")
   check(format&Mesh.ARRAY_FORMAT_TANGENT!=0,"normal map missing tangents")
  return
 if not m is ShaderMaterial:return
 check(m.shader!=null,"missing shader")
 if not m.shader:return
 var code=m.shader.code
 if not samples.has(code):
  samples[code]=true
 if "sampler2D pat" in code:texture(m.get_shader_parameter("pat"),"noise")
 if "sampler2D atlas" in code:texture(m.get_shader_parameter("atlas"),"atlas")
 if "sampler2D portrait" in code and (m.get_shader_parameter("face") or m.get_shader_parameter("jacket")):
  texture(m.get_shader_parameter("portrait"),"portrait")
  texture(m.get_shader_parameter("folds"),"folds")
  check(format&Mesh.ARRAY_FORMAT_TEX_UV!=0,"portrait missing UV")
  check(format&Mesh.ARRAY_FORMAT_TANGENT!=0,"portrait missing tangents")
  if m.get_shader_parameter("jacket"):texture(m.get_shader_parameter("orm"),"jacket roughness")

func scan(root):
 for node in root.find_children("*","CollisionShape3D",true,false):
  boxes+=1
  check(node.shape and node.global_transform.is_finite(),"missing collision")
  if node.shape is BoxShape3D:check(node.shape.size[node.shape.size.min_axis_index()]>0.,"empty box")
 for node in root.find_children("*","GeometryInstance3D",true,false):
  var mesh
  if node is MultiMeshInstance3D:
   var batch=node.multimesh
   if not batch:continue
   mesh=batch.mesh
   for i in batch.instance_count:
    if node.material_override==g.metal:
     var kind=roundi(batch.get_instance_color(i).a*8.)
     finishes[kind]=finishes.get(kind,0)+1
    var t=batch.get_instance_transform(i)
    check(t.is_finite() and absf(t.basis.determinant())>1e-14,"invalid instance "+str(root.name))
   instances+=batch.instance_count
  elif node is MeshInstance3D or node is CPUParticles3D:mesh=node.mesh
  else:continue
  if not mesh:continue
  geometry+=1
  check(node.global_transform.is_finite(),"invalid transform")
  for i in mesh.get_surface_count():
   var mat=node.material_override
   if not mat and node is MeshInstance3D:mat=node.get_surface_override_material(i)
   if not mat:mat=mesh.surface_get_material(i)
   if gpu:material(mat,mesh,i)

func ray(a,b):
 return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,[g.player.get_rid()]))
func reach(node,n):
 var action=str(node.get_meta("act",""))
 if not action or action=="door":return
 var p=node.global_position
 var found=false
 for offset in [0.,-.66,.66,-1.15,1.15]:
  for height in [1.61,1.13]:
   var start=Vector3(signf(p.x)*1.02,height,p.z+offset)
   if start.distance_to(p)>g.aim.target_position.length():continue
   var h=ray(start,p)
   if h and h.collider==node:
    found=true
    break
  if found:break
 acts[action]=acts.get(action,0)+1
 if not found:trace["%02d "%n+action]=trace.get("%02d "%n+action,0)+1

func verify_platform(platform):
 for body in platform.find_children("*","StaticBody3D",true,false):
  var act=body.get_meta("act","")
  if not act:continue
  var local=platform.to_local(body.global_position)
  for angle in 12:
   var delta=Vector3(sin(TAU*angle/12.),0,cos(TAU*angle/12.))
   for dist in [.92,1.58,2.1]:
    var base=Vector3(local.x,0.,local.z)+delta*dist
    if base.z>14.44 or base.z< -8.67 or base.x< -29. or base.x>36.:continue
    if base.z<0 and absf(base.x)>10.:continue
    var a=platform.to_global(base+Vector3.UP*1.63)
    if a.distance_to(body.global_position)>platform.ray.target_position.length():continue
    var hit=ray(a,body.global_position)
    if hit and hit.collider==body:
     platforms[act]=true
     break
   if platforms.has(act):break
 for act in ["ask0","ask1","ask2","board","cases","barrier","tea","station_radio","ticket","breaker","phone","times","notice"]:
  check(platforms.has(act),"station target "+act)

func focus(n,offset,point,action):
 g.car=n
 g.stream_rooms()
 var base=g.watch.center(n)
 offset*=g.watch.RATIO
 point.z*=g.watch.RATIO
 g.seated=false
 g.sitmix=0.
 g.player.position=Vector3(1.02*signf(point.x),.01,base+offset)
 var delta=point-Vector3(0,1.61,offset)
 g.yaw=atan2(-delta.x,-delta.z)
 g.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length())
 await hold(7)
 check(g.selected==action,"focus "+action+" got "+str(g.selected))
 if gpu and "--shots" in OS.get_cmdline_user_args() and action in ["doctor","blanket","panel"]:
  await RenderingServer.frame_post_draw
  g.capture_frame("audit23-"+action)
 if g.selected==action and action!="rest" and action!="motor":g.interact()

func service():
 g.running=true
 g.chapter.writing=false
 await focus(17,1.58,Vector3(-1.,1.61,1.5),"rest")
 check(g.blanket==17,"upper bunk pickup")
 await focus(17,1.58,Vector3(-1.,.637,1.5),"blanket")
 check(g.blanket==-1 and not g.loaded[17].get_node("Blanket").visible,"blanket removal")
 g.power=false
 g.repaired=false
 g.torch.visible=true
 g.update_all()
 await focus(25,4.5,Vector3(1.,1.32,4.5),"motor")
 check(not g.power,"wrong cabinet")
 await focus(25,7.44,Vector3(1.,1.34,7.5),"panel")
 check(g.power and g.repaired,"main switch")
 g.torch.visible=false
 await focus(16,1.5,Vector3(-1.,.62,1.5),"rest")
 check(g.blanket==-1,"unrelated bed")
 await focus(16,4.35,Vector3(-1.3,1.32,4.5),"doctor")
 check(g.blanket==16 and g.loaded[16].get_node("Blanket").visible,"blanket arrival")
 print("SERVICE ",g.blanket," ",g.repaired)

func run():
 if "--menu" not in OS.get_cmdline_user_args():
  push_error("Use -- --menu")
  quit(2)
  return
 gpu=DisplayServer.get_name()!="headless"
 if "--shots" in OS.get_cmdline_user_args() and gpu:
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../../work"))
 images()
 g=load("res://train.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 g.set_process_input(false)
 await hold(9)
 scan(g.yard)
 if gpu:texture(g.yard.view.environment.sky.sky_material.get_shader_parameter("pat"),"sky")
 g.intro.finish(false)
 g.running=false
 g.hud.hide()
 await hold(4)
 scan(g.roster.car)
 scan(g.cam)
 scan(g.pines)
 for n in 31:
  g.car=n
  g.stream_rooms()
  var room=g.loaded[n]
  var z=room.position.z
  g.player.position=Vector3(0,.01,z+3.45)
  g.player.rotation.y=0.
  g.cam.rotation.x=-.14
  if n==0:g.player.rotation.y=PI
  for door in g.doors.values():door.position.x=0.
  await hold(3)
  scan(room)
  visited.append(n)
  var deck=ray(Vector3(0,.24,z),Vector3(0,-.2,z))
  check(not deck.is_empty() and deck.collider.get_child(0).shape.size.x>=5.43,"deck width "+str(n))
  for x in [-1.12,-.27,0.,.27,1.12]:
   for step in 72:
    var at=Vector3(x,.24,z+(-8.875+.25*step)*g.watch.RATIO)
    var h=ray(at,at-Vector3.UP*.43)
    check(h and absf(h.position.y)<.025,"floor "+str(n))
    floors+=1
  for s in [-1,1]:
   for h in [.39,1.12,1.61]:
    var hit=ray(Vector3(0,h,z),Vector3(0,h,z+s*9.36*g.watch.RATIO))
    check(hit and absf(hit.position.z-z)>=(7.1 if n==0 and s==1 else 8.67)*g.watch.RATIO,"aisle "+str(n))
  if n<30:
   check(g.doors.has(n),"door "+str(n))
   g.doors[n].position.x=1.81
   await hold(1)
   for x in [-.72,-.29,0.,.29,.72]:
    var at=Vector3(x,1.1,z-8.4*g.watch.RATIO)
    check(ray(at,at-Vector3.BACK*1.2).is_empty(),"open door "+str(n))
  for body in room.find_children("*","StaticBody3D",true,false):reach(body,n)
  if "--shots" in OS.get_cmdline_user_args() and gpu:
   await RenderingServer.frame_post_draw
   g.capture_frame("audit23-%02d"%n)
 await service()
 g.chapter.preview_stop()
 g.chapter.leave_train()
 await hold(8)
 var platform=g.chapter.platform
 scan(platform)
 verify_platform(platform)
 for x in range(-27,36):
  for z in range(1,15):
   var a=platform.to_global(Vector3(x,.15,z))
   var h=ray(a,a-Vector3.UP*.3)
   check(h and absf(h.position.y-.95)<.02,"platform floor")
   floors+=1
 g.chapter.board_train()
 await hold(5)
 if gpu:
  for i in 5:check(finishes.get(i,0)>0,"missing material class "+str(i))
 print("FINISHES ",finishes)
 print("SHADERS ",samples.size())
 print("VISITED ",visited)
 print("PROBES ",floors," BOXES ",boxes," RENDERERS ",geometry," INSTANCES ",instances," MAPS ",bindings)
 print("ACTIONS ",acts)
 print("STATION ",platforms.keys())
 print("OFF_AXIS ",trace)
 check(trace.is_empty(),"train target")
 check(acts.panel==1 and acts.doctor==2 and acts.blanket==1,"unique service points")
 print("FAILURES ",failures)
 if not failures.is_empty():
  quit(1)
  return
 print("WORLD_CHECK_OK")
 g.shutdown()
