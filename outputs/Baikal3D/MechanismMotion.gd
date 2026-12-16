extends RefCounted
# Small presentation overlays. Buttons never participate in physics or game state.
# A matching control on the serviced panel makes the existing interaction visible;
# its indicator and associated logic still update in train.gd on the original tick.
const DOOR_TIME=.29
const PANEL_TIME=.55
var _active_doors: Dictionary={}
var _panel_age: float=-1.

func add_panel_control(g: Node, room: Node3D, at: Vector3, powered: bool):
 var exterior:=Node3D.new()
 exterior.name="PowerControl"
 exterior.position=at
 room.add_child(exterior)
 g.mesh(exterior,Vector3(.017,0,0),Vector3(.058,.206,.138),g.paint("322b27"))
 g.mesh(exterior,Vector3(-.016,0,0),Vector3(.011,.159,.094),g.paint("8c8268"))
 var pivot:=Node3D.new()
 pivot.name="Toggle"
 exterior.add_child(pivot)
 pivot.position.x=-.024
 pivot.rotation.z=.51 if powered else -.51
 g.mesh(pivot,Vector3(-.038,0,0),Vector3(.078,.020,.023),g.paint("473b30"))
 var touch:=Node3D.new()
 touch.name="TouchGrip"
 touch.position=Vector3(-.085,0.,0.)
 pivot.add_child(touch)
 g.mesh(touch,Vector3.RIGHT*.013,Vector3(.038,.062,.047),g.paint("b59875"))

func press_grip(grip: Node3D, side: float):
 if not _active_doors.has(grip.get_instance_id()):
  _active_doors[grip.get_instance_id()]={
   "ref":weakref(grip),"base":grip.position,"angle":grip.rotation.z,"age":0.0,"side":side
  }
 else:
  var row: Dictionary=_active_doors[grip.get_instance_id()]
  row.age=maxf(0.,minf(float(row.age),.069))
  row.side=side

func press_panel(_panel: Node3D):
 _panel_age=0.

func step(dt: float, _doors: Dictionary, panel_car: Node3D, powered: bool):
 if not _active_doors.is_empty():
  for key in _active_doors.keys():
   var row: Dictionary=_active_doors[key]
   var grip: Node3D=row.ref.get_ref()
   if not is_instance_valid(grip):
    _active_doors.erase(key)
    continue
   row.age=float(row.age)+dt
   var age: float=row.age
   var press:=smoothstep(.030,.115,age)*(1.-smoothstep(.145,DOOR_TIME,age))
   var pos: Vector3=row.base
   grip.position=pos+Vector3(0,-.013,-.012*float(row.side))*press
   grip.rotation.z=float(row.angle)-.14*press
   if age>=DOOR_TIME:_active_doors.erase(key)

 if not is_instance_valid(panel_car):
  _panel_age=-1.
  return
 var control: Node3D=panel_car.get_node_or_null("PowerControl")
 if not is_instance_valid(control):return
 var pivot: Node3D=control.get_node("Toggle")
 var settle:=.51 if powered else -.51
 if _panel_age<0.:
  pivot.rotation.z=lerpf(pivot.rotation.z,settle,1.-exp(-dt*12.))
  return
 _panel_age+=dt
 var t:=smoothstep(.066,.235,_panel_age)
 var bob: float=sin((_panel_age-.20)*28.)*smoothstep(.20,.29,_panel_age)*(1.-smoothstep(.29,PANEL_TIME,_panel_age))
 pivot.rotation.z=lerpf(-.51,settle,t)+.066*bob
 if _panel_age>=PANEL_TIME:_panel_age=-1.

# Accepted assistance C: the existing physical case leaves its shelf through
# the gloved hand only if naturally reachable and visible. No inventory or
# quest state depends on this optional visual; looking away stays immediate.
func pick_parcel(g: Node, parcel: Node3D) -> bool:
 if not is_instance_valid(parcel) or not g.cam.current or g.cup or g.torch.visible:return false
 var grip:=Node3D.new()
 grip.name="ParcelGripVisual"
 grip.position=Vector3(.007,.178,0.)
 parcel.add_child(grip)
 var point:=grip.global_position
 var local: Vector3=g.cam.to_local(point)
 if local.z>-.34 or local.length()>1.01 or absf(local.x)>-.57*local.z or absf(local.y)>-.57*local.z:
  grip.queue_free()
  return false
 var ray:=PhysicsRayQueryParameters3D.create(g.cam.global_position,point,1,[g.player.get_rid()])
 var hit: Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty() and g.cam.global_position.distance_to(hit.position)+.048<g.cam.global_position.distance_to(point):
  grip.queue_free()
  return false
 g.hands.fps_touch(point,Vector3.UP,grip,"parcel")
 if g.hands.fps_touch_target!=grip:
  grip.queue_free()
  return false
 # Detach presentation from the streamed shelf before it is unloaded. Keep
 # the same case meshes (not an extra duplicate), then leave the frame.
 var from:=parcel.global_transform
 parcel.reparent(g,true)
 var lamp: OmniLight3D
 for child in parcel.get_children():
  if child is OmniLight3D:lamp=child
 if is_instance_valid(lamp):lamp.hide()
 var target_x:=lerpf(local.x,-.14,.42)
 var move:=g.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
 move.tween_interval(.143)
 move.tween_method(func(t:float):
  if not is_instance_valid(parcel):return
  var a:=smoothstep(0.,1.,t)
  var camera_local:=Vector3(target_x,lerpf(local.y,-.68,a),lerpf(local.z,-.39,a))
  var goal: Vector3=g.cam.to_global(camera_local)
  var raised:=Vector3.UP*.13*sin(PI*a)
  parcel.global_position=from.origin.lerp(goal-grip.position,a)+raised
  parcel.global_basis=from.basis*Basis(Vector3.RIGHT,-.31*a)
 ,0.,1.,.26)
 move.tween_callback(parcel.queue_free)
 return true