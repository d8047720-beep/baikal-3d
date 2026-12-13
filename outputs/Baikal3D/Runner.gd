extends "res://Sanka.gd"
var legs={}
var infected=false
var runner_id=0
var pace=0.

func spawn(stage,i,enemy):
 runner_id=i
 infected=enemy
 setup(stage,"Burned" if enemy else "Driver" if i%3==0 else "Sanka")
 playback.stop()
 skeleton.reset_bone_poses()
 for side in [".L",".R"]:
  var a=skeleton.get_bone_global_rest(joints["Thigh"+side]).origin
  var b=skeleton.get_bone_global_rest(joints["Shin"+side]).origin
  var c=skeleton.get_bone_global_rest(joints["Boot"+side]).origin
  legs[side]=[(b-a).normalized(),(c-b).normalized()]
 if not enemy:
  var dyes=[Vector3(.11,.14,.12),Vector3(.25,.095,.044),Vector3(.062,.098,.14),Vector3(.14,.11,.08)]
  for o in find_children("*","MeshInstance3D",true,false):
   for j in o.mesh.get_surface_count():
    var m=o.get_surface_override_material(j)
    var src=o.mesh.surface_get_material(j)
    if m is ShaderMaterial and src:
     if src.resource_name=="Depot jacket":m.set_shader_parameter("uniform_color",dyes[i%4])
     if src.resource_name in ["Oxide red wool","Tweed","Weathered canvas"]:m.set_shader_parameter("dye",dyes[(i+2)%4])
  var bag=stage.surface("392c23" if i%2 else "293833")
  g.mesh(self,Vector3(0,.923,-.163),Vector3(.327,.428,.21),bag,2)
  for s in [-1,1]:
   g.mesh(self,Vector3(.094*s,.928,-.251),Vector3(.029,.36,.027),stage.surface("161915"))
  scale=Vector3.ONE*(.90+.035*(i%5))
 else:
  scale=Vector3.ONE*1.11
  var glow=OmniLight3D.new()
  add_child(glow)
  glow.position=Vector3(0,1.05,.26)
  glow.light_color=Color("ff551d")
  glow.light_energy=.78
  glow.omni_range=1.48

func stride(dt,v):
 pace+=dt*(8.4+v*.93)
 var cycle=pace+runner_id*2.35
 position.y=.95+scale.y*((1.677 if infected else .392)+.047*cos(2.*cycle))
 pose("Spine",Vector3(.31 if infected else .13,0,.048*sin(cycle)))
 pose("Head",Vector3(-.14,.28*sin(.37*cycle),.05))
 for s in [-1,1]:
  var side=".L" if s>0 else ".R"
  var swing=sin(cycle)*s
  var a=.26+.65*swing
  var b=a-.47-.85*maxf(0.,cos(cycle)*s)
  orient("Thigh"+side,Quaternion(legs[side][0],Vector3(0,-cos(a),sin(a))))
  orient("Shin"+side,Quaternion(legs[side][1],Vector3(0,-cos(b),sin(b))))
  orient("Boot"+side,Quaternion(Vector3.RIGHT,-.38*b))
  var wrist=Vector3(s*.23,.815-.105*swing,.233-.298*swing)
  if infected:wrist+=Vector3(.06*s,-1.15,-.045)
  reach_arm(side,wrist,Vector3(.37*s,-.465 if infected else .82,-.26),Quaternion.IDENTITY)
