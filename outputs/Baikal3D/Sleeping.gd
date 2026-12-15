extends "res://Sanka.gd"
var blanket
var pillow

func lie_down(builder,point):
 setup(builder,"Sanka")
 name="Asleep"
 playback.stop()
 skeleton.reset_bone_poses()
 apply_portrait(75)
 for obj in find_children("*","MeshInstance3D",true,false):
  if not obj.name.begins_with("Portrait"):obj.hide()
 for shape in expressions:
  if shape[2] in ["blink_left","blink_right"]:shape[0].set_blend_shape_value(shape[1],1.)
 blanket=builder.mat
 # The local crown points along the berth. The face turns into the aisle.
 basis=Basis(Vector3(0,-1.,0),Vector3.BACK,Vector3.LEFT).rotated(Vector3.BACK,-.28)
 pillow=point+Vector3(.012,.065,.028)-basis*Vector3(-.028,1.278,.332)
 position=pillow

func _process(dt):
 if not g.running or g.intro or g.car!=15 or g.chapter.mode!="" or g.yard and g.yard.active:return
 clock+=dt
 var breath=.5-.5*cos(clock*1.56+.31*sin(.91*clock))
 position.y=pillow.y+.005*breath
 pose("Head",Vector3(.012*breath,.037*sin(clock*.46),.016*sin(clock*.72)))
 blanket.set_shader_parameter("breathing",.017*breath)
