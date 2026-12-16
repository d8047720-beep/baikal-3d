extends RefCounted
## Presentation only: fixed carriage signage and tightly bounded locator pools.
## No collision, new story state, timers, loaded media or quest mutations.
var game
var car_objects:Dictionary={}
var brass:StandardMaterial3D
var enamel:StandardMaterial3D

func bind(g)->void:
 game=g
 brass=StandardMaterial3D.new()
 brass.albedo_color=Color("947552")
 brass.roughness=.66
 brass.metallic=.18
 enamel=StandardMaterial3D.new()
 enamel.albedo_color=Color("293836")
 enamel.roughness=.59

func size_box(parent:Node3D,at:Vector3,dims:Vector3,mat:Material)->void:
 var part:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=dims
 part.mesh=shape
 part.material_override=mat
 part.position=at
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)

func plaque(parent:Node3D,at:Vector3,angle:float,width:float,text:String)->void:
 var holder:=Node3D.new()
 holder.name="CarriagePlacard"
 holder.position=at
 holder.rotation.y=angle
 parent.add_child(holder)
 size_box(holder,Vector3.ZERO,Vector3(width,.126,.018),brass)
 size_box(holder,Vector3(0.,0.,.011),Vector3(width-.014,.113,.009),enamel)
 for side in [-1,1]:
  size_box(holder,Vector3(side*width*.365,.214,-.010),Vector3(.024,.332,.027),enamel)
 var inscription:=Label3D.new()
 inscription.text=text
 inscription.font_size=42
 inscription.outline_size=1
 inscription.pixel_size=.00135
 inscription.modulate=Color("e3d3a9")
 inscription.outline_modulate=Color("24302d")
 inscription.position.z=.018
 inscription.shaded=true
 inscription.double_sided=false
 inscription.visibility_range_end=14.
 holder.add_child(inscription)

func pool(parent:Node3D,title:String,at:Vector3,color:String,reach:float)->OmniLight3D:
 var node:=OmniLight3D.new()
 node.name=title
 node.position=at
 node.light_color=Color(color)
 node.light_energy=0.
 node.shadow_enabled=false
 node.omni_range=reach
 node.omni_attenuation=1.5
 node.visible=false
 parent.add_child(node)
 return node

func install(room:Node3D,car:int)->Dictionary:
 var ratio:float=game.watch.RATIO
 var layer:=Node3D.new()
 layer.name="WorldGuide"
 room.add_child(layer)
 if car==15:
  plaque(layer,Vector3(1.02,2.239,8.24*ratio),PI,.91,"СТОЛОВАЯ  /  РАДИО")
  var tea:=pool(layer,"TeaPool",Vector3(-.662,1.44,1.57*ratio),"e8bb87",1.24)
  var route:=pool(layer,"RoutePool",Vector3(.72,2.29,8.06*ratio),"eac895",1.25)
  return {"tea":tea,"radio":route}
 # The factory radio already carries its own sign; do not duplicate it.
 var radio:=pool(layer,"ReceiverPool",Vector3(.58,1.83,-4.60*ratio),"dfc38d",1.55)
 return {"radio":radio}

func settled(room:Node3D,car:int)->Dictionary:
 if not room.has_node("WorldGuide"):
  car_objects[car]=install(room,car)
 return car_objects.get(car,{})

func role()->String:
 if game.intro!=null or not game.power or game.tunnel>0. or (game.yard and game.yard.active):return ""
 if not game.watch.active:
  if not game.chapter.enabled or game.chapter.mode!="":return ""
  return "tea" if not game.chapter.incident else ("radio" if game.chapter.heard!=3 else "")
 var watch=game.watch
 if watch.warning or watch.wave.busy() or not watch.jobs.is_empty() or not watch.threats.is_empty() or watch.console.mode!="" or watch.chart.visible or watch.lost:return ""
 if watch.requests.radio==0:return "tea"
 if watch.requests.radio==1 and not watch.story.occupied():return "radio"
 return ""

func tick(delta:float)->void:
 if not is_instance_valid(game) or game.intro!=null:return
 if not game.running:return
 var role_now:=role()
 for car in [14,15]:
  var car_node:Node3D=game.loaded.get(car)
  if not is_instance_valid(car_node):
   car_objects.erase(car)
   continue
  var lights:=settled(car_node,car)
  for key in lights:
   var light:OmniLight3D=lights[key]
   if not is_instance_valid(light):continue
   var strength:float=0.
   if role_now==key and game.power and absf(game.player.position.z-light.global_position.z)<11.:
    strength=(.27 if key=="tea" else .46 if car==14 else .53)
   if not game.power:
    light.light_energy=0.
   else:
    light.light_energy=lerpf(light.light_energy,strength,1.-exp(-clampf(delta,0.,.12)*5.))
    if light.light_energy<.006:light.light_energy=0.
   light.visible=light.light_energy>0.
