extends "res://Sanka.gd"
var blanket
var pillow
var npc_rest_blend:=0.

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
 # The cover breathes and the sleeping head settles into its same pillow.
 # This preserves the anchor; no whole-body bob moves it through the berth.
 var slow:float=clock*1.56+.31*sin(.91*clock)
 var breath:=.5-.5*cos(slow)
 var shift:=fposmod(clock+.28,19.7)
 var settling:=smoothstep(5.4,6.3,shift)*(1.-smoothstep(6.92,8.12,shift))
 npc_rest_blend=lerpf(npc_rest_blend,settling,1.-exp(-dt*3.2))
 pose("Neck",Vector3(.004*breath,.012*npc_rest_blend,0.))
 pose("Head",Vector3(.010*breath-.008*npc_rest_blend,.021*sin(clock*.46)+.026*npc_rest_blend,.011*sin(clock*.72)))
 blanket.set_shader_parameter("breathing",.014*breath+.0016*npc_rest_blend)
