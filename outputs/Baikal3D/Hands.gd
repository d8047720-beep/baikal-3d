extends Node3D
# Dimensions of glove sections are in millimetres, relative to the glass.
var g
var left=Node3D.new()
var right=Node3D.new()
var lift=0.
var sipping=0.
var clock=0.
var returning=false
var pending=false
var cloth
var leather
var trim

func fabric(color,rough):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=rough
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.metallic_specular=.22
 var noise=FastNoiseLite.new()
 noise.frequency=.26
 noise.seed=351
 var im=noise.get_image(512,512)
 im.generate_mipmaps()
 m.roughness_texture=ImageTexture.create_from_image(im)
 m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 im.clear_mipmaps()
 im.bump_map_to_normal_map(.92)
 im.generate_mipmaps()
 m.normal_enabled=true
 m.normal_texture=ImageTexture.create_from_image(im)
 m.normal_scale=.23
 return m

# Sweep rounded cross sections along the curled fingers and tapered sleeve.
func sweep(parent,rows,mat,folds=0.):
 # Interpolate glove profiles to round knuckles without inflating the grip.
 if rows.size()>=4:
  var profile=[]
  for j in rows.size()-1:
   profile.append(rows[j])
   var half=[]
   for k in 5:
    var a=rows[maxi(0,j-1)][k]
    var b=rows[j][k]
    var c=rows[j+1][k]
    var d=rows[mini(rows.size()-1,j+2)][k]
    half.append(clampf((9.*(b+c)-a-d)/16.,minf(b,c),maxf(b,c)))
   profile.append(half)
  profile.append(rows.back())
  rows=profile
 var centers=[]
 for r in rows:centers.append(Vector3(r[0],r[1],r[2]))
 var axes=[]
 for i in rows.size():
  var dir=(centers[mini(rows.size()-1,i+1)]-centers[maxi(i-1,0)]).normalized()
  var across=dir.cross(Vector3.UP).normalized()
  axes.append([across,across.cross(dir)])
 var obj=MeshInstance3D.new()
 obj.mesh=g.sleeper.grid(24,rows.size()-1,func(u,v):
  var i=roundi(v*(rows.size()-1))
  var a=-u*TAU
  var r=rows[i]
  var bump=1.+folds*(sin(7.*a+v*5.)+.6*sin(3.*a-v*9.))
  return .001*(centers[i]+(axes[i][0]*cos(a)*r[3]+axes[i][1]*sin(a)*r[4])*bump))
 obj.material_override=mat
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)

func sleeve(parent,x,y,z,side):
 var rings=[]
 for r in [[-16,22],[0,33],[5,39],[10,38],[14,39],[19,38],[25,41],[30,42],[34,53],[42,60],[49,59],[55,56],[68,65],[86,69],[105,64],[124,73],[150,70],[220,77],[380,85]]:
  var t=r[0]
  rings.append([x+side*t*.48,y-t*.48,z+t,r[1],r[1]*.92])
 sweep(parent,rings.slice(0,9),leather,.015)
 sweep(parent,rings.slice(8),cloth,.059)
 for i in [2,4,9]:
  var a=rings[i].duplicate()
  a[3]+=1
  a[4]+=1
  var b=a.duplicate()
  b[2]+=1.4
  sweep(parent,[a,b],trim,.015)

func build(game):
 g=game
 name="Held"
 g.cam.add_child(self)
 fps_mug.name="VisualMug"
 add_child(fps_mug)
 g.sleeper.make_mug(fps_mug)
 add_child(fps_cup_hands)
 fps_cup_hands.add_child(right)
 fps_cup_hands.add_child(fps_support)
 fps_support.add_child(left)
 cloth=fabric("2d3837",.92)
 leather=fabric("493329",.61)
 trim=fabric("ab865a",.78)
 sleeve(right,144,-32,58,1)
 sleeve(left,-91,-51,62,-1)
 sweep(right,[[144,-32,64,33,28],[135,-18,42,29,39],[126,-10,17,25,48],[119,-6,-6,19,45],[116,-6,-18,9,38]],leather,.024)
 sweep(left,[[-92,-51,66,33,30],[-84,-36,43,30,40],[-76,-22,13,22,44],[-67,-19,-13,15,43],[-63,-17,-24,8,36]],leather,.025)
 for i in 4:
  var y=21-21*i
  var r=[11,11.6,10.8,9.3][i]
  var end=9-i*2
  sweep(right,[[125,y,3,r,r],[118,y,-14,r+1,r],[103,y,-23,r,r],[86,y,-21,r,r],[76,y,-14,r,r],[74,y,-3,r,r],[76,y,end,r*.76,r*.78],[78,y,end+4,0,0]],leather)
  sweep(left,[[-72,y-10,1,r,r],[-65,y-10,-20,r+1,r],[-53,y-11,-40,r,r],[-34,y-12,-55,r,r],[-16-i*4,y-13,-63,r*.89,r*.91],[-10-i*4,y-13,-64,0,0]],leather)
 sweep(right,[[136,1,39,14,20],[119,18,33,19,20],[102,32,24,16,15],[87,40,13,13,13],[74,42,5,12,12],[67,42,2,9,10],[63,41,1,6,6],[61,40,0,0,0]],leather)
 sweep(left,[[-87,-15,44,19,20],[-68,0,41,20,19],[-52,10,46,15,15],[-33,12,56,13,13],[-18,9,63,12,12],[-11,8,64,10,10],[-7,6,64,7,7],[-4,5,64,0,0]],leather)
 fps_build()
 fps_left_tail=fps_sleeve_tail(fps_support,-91,-51,62,-1)
 fps_right_tail=fps_sleeve_tail(fps_cup_hands,144,-32,58,1)
 hide()

# Original logical timing: the complete pickup/return, sip and swallow durations stay unchanged.
func take():
 returning=false
 pending=false
 fps_near_table_on_move=fps_desk_reachable(fps_table_mug())
 fps_clear_touch()
 g.sleeper.level(fps_mug)
 visible=true
 advance(0.,0.)

func release():
 pending=true

func reset():
 hide()
 lift=0.
 sipping=0.
 pending=false
 returning=false
 fps_near_table_on_move=false
 fps_sync_mug()

func fps_touch_active()->bool:
 return fps_touch_age>=0. and fps_reach.visible

func sip():
 if pending or returning or lift<1. or sipping>0.:return false
 sipping=1.48
 return true

func advance(dt,_walking):
 if not visible:return
 clock+=dt
 if not returning and pending and sipping<=0.:
  returning=true
  fps_near_table_on_move=fps_desk_reachable(fps_table_mug())
 lift=move_toward(lift,0. if returning else 1.,dt*1.48)
 if returning and lift<=0.:
  g.put_back()
  return
 var before=sipping
 sipping=maxf(0.,sipping-dt)
 if before>.68 and sipping<=.68:g.swallow()
 var phase=1.48-sipping
 var drink=smoothstep(0.,.61,phase)*(1.-smoothstep(.87,1.48,phase))
 var tilt=smoothstep(.33,.86,phase)*(1.-smoothstep(.88,1.36,phase))
 var grip=smoothstep(0.,FPS_GRIP_AT,lift)
 var weight=smoothstep(FPS_GRIP_AT,1.,lift)
 var table=fps_table_mug()
 var real_desk=fps_near_table_on_move and is_instance_valid(table)
 var from=FPS_GLASS_REST
 var from_basis=Quaternion.IDENTITY
 if real_desk:
  from=g.cam.to_local(table.global_position)
  from_basis=(g.cam.global_basis.inverse()*table.global_basis).orthonormalized().get_rotation_quaternion()
 var idle=Vector3(.065,-.123,-.445)+Vector3(.004*sin(clock*1.6),.004*cos(clock*2.),0)+fps_motion*.56
 idle.y-=.036*(1.-g.sitmix)
 var dest=idle.lerp(Vector3(.008,-.107,-.175),drink)
 position=from.lerp(dest,weight)+Vector3(0,.039,0)*sin(PI*weight)
 quaternion=from_basis.slerp(Quaternion.from_euler(Vector3(clampf(-g.pitch,-.32,.32)*.62+.59*tilt-fps_turn_lag.y*.42,-.08-fps_turn_lag.x*.56,.022*sin(clock*1.7))),weight)
 # Zero relative grip poses from contact through drink. No dual motion for held mesh vs palm.
 right.position=Vector3(.139,-.223,.188)*(1.-grip)
 var support=smoothstep(.35,.84,weight)
 left.position=Vector3(-.187,-.414,.102)*(1.-support)
 right.rotation=Vector3(-.29,.19,-.17)*(1.-grip)
 left.rotation=Vector3(-.23,-.17,.165)*(1.-support)
 fps_support.visible=support>.024
 fps_left_tail.transform=left.transform
 fps_right_tail.transform=right.transform
 fps_mug.visible=not fps_mug_on_table() and position.z<-.118
 fps_cup_hands.visible=position.z<-.123
 fps_sync_mug()

# Right-handed grip around the flashlight barrel. Local -Z follows the lens.
var flashlight=Node3D.new()
var raised=0.
var spill=OmniLight3D.new()

func finish(color,metal):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.metallic=metal
 m.roughness=.44
 return m

func fitting(p,size,m,kind=1):
 var part=g.mesh(flashlight,p,size,m,kind)
 if kind==1:part.rotation.x=PI*.5
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return part

func build_torch():
 g.cam.add_child(flashlight)
 flashlight.name="PocketLight"
 flashlight.hide()
 var steel=finish("48504b",.45)
 var black=finish("191d1b",.16)
 var brass=finish("ba8550",.55)
 var button=finish("a93619",.15)
 fitting(Vector3.ZERO,Vector3(.043,.193,.043),steel)
 for i in 12:
  fitting(Vector3(0,0,.058-i*.01),Vector3(.046,.004,.046),black)
 for band in [[.094,.05,.014,black],[.085,.049,.004,brass],[-.072,.05,.014,brass],[-.087,.058,.02,steel],[-.11,.077,.034,black],[-.128,.078,.006,brass],[-.136,.081,.012,black]]:
  fitting(Vector3(0,0,band[0]),Vector3(band[1],band[2],band[1]),band[3])
 for i in 24:
  var a=TAU*i/24.
  fitting(Vector3(sin(a)*.038,cos(a)*.038,-.111),Vector3(.004,.024,.004),steel)
 fitting(Vector3(0,.022,-.048),Vector3(.019,.007,.035),black,0)
 fitting(Vector3(0,.028,-.051),Vector3(.013,.006,.014),button,0)
 sleeve(flashlight,64,-43,64,1)
 sweep(flashlight,[[69,-46,76,30,31],[56,-29,51,29,39],[39,-12,28,21,45],[35,-8,-10,17,45],[32,-10,-35,12,39]],leather,.018)
 for i in 4:
  var z=-33+22*i
  var r=11.6-i*.6
  sweep(flashlight,[[39,-16,z,r,r],[24,-29,z,r,r],[1,-33,z,r,r],[-21,-26,z,r,r],[-31,-9,z,r,r],[-30,7,z,r,r],[-23,20,z,9,9],[-18,23,z,5,5],[-16,24,z,0,0]],leather)
 sweep(flashlight,[[52,2,33,16,19],[38,16,21,18,19],[22,27,6,16,16],[7,34,-13,13,13],[2,36,-27,11,11],[1,36,-35,7,7],[1,35,-38,0,0]],leather)
 flashlight.add_child(spill)
 spill.position=Vector3(-.05,.076,.036)
 spill.light_color=Color("c6d6ee")
 spill.light_energy=.034
 spill.omni_range=.245

func hold_light(dt,_walking):
 var use=g.torch.visible and not g.cup
 raised=move_toward(raised,1. if use else 0.,dt*3.65)
 flashlight.visible=raised>0. and not g.cup
 if not flashlight.visible:
  g.torch.position=Vector3(.15,-.11,0)
  g.torch.rotation=Vector3.ZERO
  return
 var t=smoothstep(0.,1.,raised)
 # Check the offset hand as well as the centre ray. Retract next to walls.
 var origin=g.cam.global_position
 var reach=Vector3(.17,-.124,-.56)
 var query=PhysicsRayQueryParameters3D.create(origin,g.cam.to_global(reach),1,[g.player.get_rid()])
 var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
 var clearance=1.
 if not hit.is_empty():clearance=smoothstep(.22,.57,origin.distance_to(hit.position))
 var drift=Vector3(.004*g.ride.sway,.005*g.ride.shock+.0027*sin(g.watch.draw_age*1.76),0)+fps_motion*.82
 flashlight.position=Vector3(.183,-.128,-.308)+drift+Vector3(.06,-.29,.1)*(1.-t)+Vector3(-.065,-.19,.25)*(1.-clearance)
 flashlight.rotation=Vector3(.107-.58*(1.-t)-fps_turn_lag.y*.55,.145-fps_turn_lag.x*.7,.09+.025*g.ride.sway)
 g.torch.position=Vector3(0,0,-.045).lerp(flashlight.transform*Vector3(0,0,-.15),clearance*t)
 var distance=2.8
 if g.aim.is_colliding():distance=clampf(origin.distance_to(g.aim.get_collision_point()),.58,2.8)
 g.torch.look_at(g.cam.to_global(Vector3(0,0,-distance)),g.cam.global_basis.y)

# Local FPS posing only; no camera/actor motion, FOV, input or gameplay writes.
const FPS_GRIP_AT=0.28
const FPS_GLASS_REST=Vector3(.10,-.59,-.48)
const FPS_TIP=Vector3(-.037,.001,-.059)
var fps_mug=Node3D.new()
var fps_idle=Node3D.new()
var fps_idle_left: Node3D
var fps_idle_right: Node3D
var fps_reach=Node3D.new()
var fps_touch_target: Node3D
var fps_touch_local=Vector3.ZERO
var fps_touch_world=Vector3.ZERO
var fps_touch_normal=Vector3.BACK
var fps_touch_age=-1.
var fps_touch_kind=""
var fps_turn_lag=Vector2.ZERO
var fps_motion=Vector3.ZERO
var fps_speed=0.
var fps_stride=0.
var fps_duck=0.
var fps_thrust=0.
var fps_prev_look=Vector2.ZERO
var fps_look_ready=false
var fps_idle_mix=0.
var fps_desk_available=false
var fps_near_table_on_move=false
var fps_mechanism=Node3D.new()
var fps_control_hand: Node3D

func fps_build():
 # Clones are independent. Watch still clones the unchanged right and left grip templates.
 g.cam.add_child(fps_idle)
 fps_idle.name="FPSFreeHands"
 fps_idle.hide()
 fps_idle_right=right.duplicate()
 fps_idle_left=left.duplicate()
 fps_idle.add_child(fps_idle_right)
 fps_idle.add_child(fps_idle_left)
 g.cam.add_child(fps_reach)
 fps_reach.name="FPSContact"
 fps_reach.add_child(left.duplicate())
 fps_reach.hide()
 g.cam.add_child(fps_mechanism)
 fps_mechanism.name="FPSMechanism"
 fps_control_hand=left.duplicate()
 fps_mechanism.add_child(fps_control_hand)
 fps_mechanism.hide()

func fps_table_mug():
 var room=g.loaded.get(15)
 if not is_instance_valid(room):return null
 return room.get_node_or_null("Mug")

func fps_desk_reachable(mug):
 if not is_instance_valid(mug):return false
 var point=g.cam.to_local(mug.global_position)
 return point.z<-.15 and point.length()<1.52 and absf(point.x)<-point.z*.92

func fps_mug_on_table():
 return not g.cup or (fps_near_table_on_move and lift<=FPS_GRIP_AT)

func fps_sync_mug():
 var table=fps_table_mug()
 if is_instance_valid(table):table.visible=fps_mug_on_table()

func fps_clear_touch():
 fps_touch_age=-1.
 fps_touch_target=null
 fps_reach.hide()

func fps_touch(world_position: Vector3, world_normal: Vector3, target: Node3D=null, kind="panel"):
 if not g.running or g.cup or not g.cam.current:return
 var local_point=g.cam.to_local(world_position)
 if local_point.length()>1.03 or local_point.z>-.28:return
 if absf(local_point.x)>-local_point.z*.73 or absf(local_point.y)>-local_point.z*.62:return
 fps_touch_world=world_position
 fps_touch_normal=world_normal.normalized()
 fps_touch_target=target
 fps_touch_local=target.to_local(world_position) if is_instance_valid(target) else Vector3.ZERO
 fps_touch_kind=kind
 fps_touch_age=0.

func fps_contact_tick(dt):
 if fps_touch_age<0.:return
 fps_touch_age+=dt
 if not g.cam.current or g.cup or g.torch.visible or fps_touch_age>=.42:
  fps_clear_touch()
  return
 var p=fps_touch_target.to_global(fps_touch_local) if is_instance_valid(fps_touch_target) else fps_touch_world
 var local_point=g.cam.to_local(p)
 if local_point.z>-.22 or local_point.length()>1.11:
  fps_clear_touch()
  return
 var origin=g.cam.global_position
 var query=PhysicsRayQueryParameters3D.create(origin,p+fps_touch_normal*.025,1,[g.player.get_rid()])
 var hit=g.get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty() and origin.distance_to(hit.position)+.064<origin.distance_to(p) and hit.collider!=fps_touch_target:
  fps_clear_touch()
  return
 var reach=smoothstep(0.,.18,fps_touch_age)*(1.-smoothstep(.24,.42,fps_touch_age))
 var hand_basis=Basis.from_euler(Vector3(-.22,.13,-.39 if fps_touch_kind=="door" else -.24))
 var finger_plane=g.cam.to_local(p+fps_touch_normal*.035)
 fps_reach.transform=Transform3D(hand_basis,Vector3(-.23,-.52,-.43).lerp(finger_plane-hand_basis*FPS_TIP,reach))
 fps_reach.visible=true

func fps_locomotion()->Vector3:
 return fps_motion

func fps_turn()->Vector2:
 return fps_turn_lag

func fps_tick(dt, wish: Vector3, speed: float, down: bool, sprint: bool):
 # Real velocity drives gait, wish only supplies a small anticipation on start.
 var look=Vector2(g.yaw,g.pitch)
 var turn=Vector2.ZERO
 if fps_look_ready and dt>.00001:
  turn=Vector2(wrapf(look.x-fps_prev_look.x,-PI,PI),look.y-fps_prev_look.y)/dt
 fps_look_ready=true
 fps_prev_look=look
 fps_turn_lag=fps_turn_lag.lerp(Vector2(clampf(turn.x*.019,-.050,.050),clampf(turn.y*.014,-.040,.040)),1.-exp(-dt*12.))
 var last_speed=fps_speed
 fps_speed=lerpf(fps_speed,speed,1.-exp(-dt*11.))
 fps_thrust=lerpf(fps_thrust,clampf((fps_speed-last_speed)*2.1,-.38,.38),1.-exp(-dt*9.))
 fps_duck=lerpf(fps_duck,float(down),1.-exp(-dt*9.))
 fps_stride=fmod(fps_stride+dt*maxf(0.,fps_speed)*(3.1 if sprint else 3.8),TAU)
 var effort=clampf(fps_speed/4.5,0.,1.)
 var amplitude=lerpf(.009,.027,effort)
 fps_motion=Vector3(.010*wish.x+sin(fps_stride)*amplitude*effort-fps_turn_lag.x*.17,
  -fps_duck*.025+cos(2.*fps_stride)*amplitude*effort*.68-fps_turn_lag.y*.15,
  fps_thrust*.035+effort*(.013 if sprint else 0.))
 fps_contact_tick(dt)
 var occupied=g.cup or flashlight.visible or fps_reach.visible or g.seated or (is_instance_valid(g.watch.viewmodel) and g.watch.viewmodel.visible)
 var show_hands=not occupied and g.cam.current and not g.watch.outside()
 fps_idle_mix=move_toward(fps_idle_mix,1. if show_hands and (effort>.08 or fps_duck>.12 or fps_turn_lag.length()>.02) else 0.,dt*5.2)
 fps_idle.visible=show_hands and fps_idle_mix>.01
 if not fps_idle.visible:return
 var entry=smoothstep(0.,1.,fps_idle_mix)
 for hand in [fps_idle_left,fps_idle_right]:
  var side=-1. if hand==fps_idle_left else 1.
  var step=sin(fps_stride+side*PI*.5)*effort
  hand.position=Vector3(side*.139,-.255+.052*entry+.018*step,-.365-.046*step)+fps_motion
  hand.rotation=Vector3(-.30+.24*step-fps_turn_lag.y,side*.17-fps_turn_lag.x,side*.21)

func fps_control_hide():
 fps_mechanism.hide()
 if fps_mechanism.get_parent()!=g.cam:fps_mechanism.reparent(g.cam,false)

func fps_present_control(camera: Camera3D,pivot: Vector3, outward: Vector3, blend: float, twist=0.):
 if not is_instance_valid(camera) or not camera.current or blend<=.012:
  fps_control_hide()
  return
 var target=camera.to_local(pivot+outward.normalized()*.037)
 if target.z>=-.13 or camera.is_position_behind(pivot) or not camera.is_position_in_frustum(pivot):
  fps_control_hide()
  return
 if fps_mechanism.get_parent()!=camera:fps_mechanism.reparent(camera,false)
 var hand_basis=Basis.from_euler(Vector3(-.16,.19,-.42+twist))
 var wrist=target-hand_basis*FPS_TIP
 var entry=smoothstep(0.,1.,blend)
 fps_mechanism.transform=Transform3D(hand_basis,wrist+Vector3(.05,-.46,.17)*(1.-entry))
 fps_mechanism.visible=true
var fps_cup_hands=Node3D.new()

# Longer sleeve only on the owned tea viewmodel, never the Watch/torch templates.
func fps_sleeve_tail(parent: Node3D, x: float,y: float,z: float,side: float):
 var part=Node3D.new()
 parent.add_child(part)
 var rings=[]
 for r in [[333.,81.],[380.,85.],[480.,91.],[605.,100.],[760.,110.],[910.,113.],[1045.,118.]]:
  var t=r[0]
  rings.append([x+side*t*.48,y-t*.48,z+t,r[1],r[1]*.92])
 sweep(part,rings,cloth,.039)
 return part

var fps_support=Node3D.new()
var fps_left_tail: Node3D
var fps_right_tail: Node3D