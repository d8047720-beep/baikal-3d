extends SceneTree
var game
var car
var camera
var light
func _initialize():
 run.call_deferred()

func surface(color):
 return game.paint(color)

func shot(tag,at,target,zoom):
 camera.position=at
 camera.look_at(car.to_global(target))
 camera.fov=zoom
 if DisplayServer.get_name()=="headless":return
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("res://../../work/portrait-"+tag+".jpg",.96)

func run():
 game=load("res://train.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.set_physics_process(false)
 game.hud.hide()
 game.running=false
 car=Node3D.new()
 game.add_child(car)
 car.position.z=660.
 camera=Camera3D.new()
 car.add_child(camera)
 camera.current=true
 camera.environment=Environment.new()
 var env=camera.environment
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("252935")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b1c7e4")
 env.ambient_light_energy=.42
 game.mesh(car,Vector3(0,-.05,0),Vector3(10,.1,10),game.paint("383c42"))
 light=OmniLight3D.new()
 car.add_child(light)
 light.position=Vector3(-1.,2.34,1.56)
 light.light_energy=3.
 light.light_color=Color("ffe2c1")
 light.omni_range=5.
 var actors=[]
 for i in 5:
  var actor=preload("res://Runner.gd").new()
  actor.spawn(self,i,i==4)
  actors.append(actor)
  actor.blink_in=4.
  for j in 35:actor.move_runner(.03,Vector3((i-2)*.77,0,0),Vector3.BACK,Vector3.BACK*2.,false)
  for k in actor.joints:
   assert(actor.skeleton.get_bone_global_pose(actor.joints[k]).is_finite())
  assert(actor.expressions.size()>=17)
 camera.position=Vector3(0,1.5,6.)
 for detail in 3:
  game.character_quality=detail
  actors[1].face(.1,Vector3.ZERO,0.)
  assert(actors[1].headwear.visible==(detail==2))
  assert(actors[1].distant_cap.visible==(detail!=2))
 game.character_quality=1
 camera.position=Vector3(0,1.5,2.)
 for a in actors:a.face(.1,Vector3.ZERO,0.)
 await shot("front",Vector3(0,1.1,4.7),Vector3(0,.94,0),28.)
 await shot("face",Vector3(0,1.69,1.03),Vector3(0,1.63,.02),28.)
 await shot("side",Vector3(.64,1.67,.63),Vector3(0,1.63,0),32.)
 for i in 5:
  var a=actors[i]
  for j in 54:
   a.move_runner(.02,Vector3((i-2)*.77,0,(-54+j)*.02*(1.+i)),Vector3.BACK,Vector3.BACK*2.,false)
  if i==4:a.strike_pose(.6,0.)
 await shot("stride",Vector3(2.,.98,4.),Vector3(0,.94,0),33.)
 light.light_color=Color("ffb880")
 light.light_energy=.78
 env.ambient_light_energy=.085
 await shot("night",Vector3(1.46,1.66,1.4),Vector3(1.54,1.52,0),34.)
 for i in 5:
  var a=actors[i]
  if i==4:a.hide()
  else:
   a.move_runner(0.,Vector3((i-2)*.77,0,0),Vector3.BACK,Vector3.ZERO,false)
   for j in 35:a.passenger_pose(.025,Vector3(0,1.5,2),i==2,true)
 light.light_energy=2.
 env.ambient_light_energy=.28
 await shot("panic",Vector3(-.25,1.56,1.7),Vector3(-.25,1.4,0),38.)
 game.solid(Vector3(0,-.05,0),Vector3(10,.1,10),"",car)
 var casualty=actors[4]
 casualty.show()
 casualty.move_runner(0.,Vector3(1.54,0,0),Vector3.BACK,Vector3.ZERO,false)
 var fall=preload("res://Fall.gd").new()
 fall.begin(casualty,Vector3(.32,.08,-1.23))
 for i in 92:await physics_frame
 var hip=fall.bodies.Pelvis
 print("FALL ",hip.get_bone_id()," ",hip.global_position," ",fall.bodies.Spine.get("joint_constraints/swing_span"))
 await shot("fall",Vector3(3.,1.64,1.35),Vector3(1.54,.35,-.65),50.)
 assert(hip.get_bone_id()>=0 and hip.global_position.y<.56 and hip.global_position.y>-.05)
 print("PORTRAITS PASS")
 game.shutdown()
