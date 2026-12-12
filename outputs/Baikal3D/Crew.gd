extends "res://Sanka.gd"
var role
var game
var car
var speaking=0.
var identity
var heavy

func sit(train,id,at,heading):
 game=train
 car=train.root
 role=id
 heavy=id in ["driver","orlov"]
 identity="Driver" if heavy else "Sanka"
 setup(self,identity)
 name=id
 position=at
 rotation.y=heading
 var coat={"driver":Vector3(.069,.092,.13),"orlov":Vector3(.063,.078,.082),"kolya":Vector3(.172,.115,.065),"semen":Vector3(.075,.134,.093)}
 for obj in find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if not mat is ShaderMaterial:continue
   var key=obj.mesh.surface_get_material(i).resource_name
   if key=="Depot jacket":mat.set_shader_parameter("uniform_color",coat[id])
   if key=="Portrait Skin" and heavy:mat.set_shader_parameter("age",1. if id=="driver" else .62)
   if key=="Oxide red wool" or key=="Tweed":mat.set_shader_parameter("dye",coat[id]*.82)
   if key.begins_with("Whiskers"):mat.set_shader_parameter("dye",Vector3(.31,.28,.24) if id=="driver" else Vector3(.093,.069,.056))
   if key=="Wool" and id=="semen":mat.set_shader_parameter("dye",Vector3(.23,.115,.04))
   if key=="Weathered canvas":mat.set_shader_parameter("dye",coat[id]*.82)
 if id=="orlov":
  var badge=BoneAttachment3D.new()
  skeleton.add_child(badge)
  badge.bone_idx=joints.Head
  var emblem=g.mesh(badge,Vector3(0,.121,.156),Vector3(.035,.032,.011),g.paint("bf925a"),2)
  emblem.name="Cockade"
 if id=="semen":scale=Vector3(1.09,.953,1.03)
 if id=="kolya":scale=Vector3(.96,1.045,1.)
 clock={"driver":.2,"orlov":1.7,"kolya":3.1,"semen":.91}[id]
 g.solid(Vector3(0,1.08,.24),Vector3(.636,.84,.62),id,self)

func _process(dt):
 if not g.running or not visible or global_position.distance_squared_to(g.player.global_position)>196.:return
 speaking=maxf(0.,speaking-dt)
 var d=to_local(g.cam.global_position)-Vector3(0,1.28,.32)
 var engaged=d.length()<2.65 and (speaking>0 or g.selected==role)
 var speech=absf(sin(clock*12.)*cos(clock*4.)) if speaking>0 and engaged else 0.
 var yaw=.11*sin(clock*.81)
 var nod=.19+.053*sin(clock)
 if role=="driver":
  yaw=-.76+.12*sin(clock*.55)
  nod=.065+.104*cos(clock*.71)
 if engaged:
  yaw=clampf(atan2(d.x,d.z),-1.24,1.24)
  nod=clampf(-atan2(d.y,Vector2(d.x,d.z).length()),-.39,.25)
 face(dt,Vector3(nod+speech*.075,yaw,.048*sin(clock*.78)),speech,.18*speech)
 lift=lerpf(lift,speech,1.-exp(-dt*5.))
 if role=="driver":
  reach_arm(".R",Vector3(-.23,1.017+.09*lift,.736),Vector3(-.43,.963,.36),Quaternion.from_euler(Vector3(-.095,.24,-.1)))
  reach_arm(".L",Vector3(.229,.844,.472),Vector3(.36,.86,.27),Quaternion.from_euler(Vector3(.29,.18,.1)))
 else:
  pose("Forearm.R",Vector3(-.44*lift,.05,0))
 pose("Hand.R",Vector3(.18*lift,0,-.22*lift))
 exhale(dt,not g.power,3.8)
