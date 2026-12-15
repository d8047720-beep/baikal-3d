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
 g.sleeper.make_mug(self)
 add_child(right)
 add_child(left)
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
 hide()

func take():
 returning=false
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

func sip():
 if pending or returning or lift<1. or sipping>0.:return false
 sipping=1.48
 return true

func advance(dt,walking):
 if not visible:return
 clock+=dt
 if pending and sipping<=0.:returning=true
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
 var weight=smoothstep(.18,1.,lift)
 var table=g.loaded[15].get_node("Mug")
 var start=g.cam.to_local(table.global_position)
 if start.z>-.12 or start.length()>1.48:
  start=Vector3(.1,-.53,-.42)
 var idle=Vector3(.065,-.123,-.445)+Vector3(.004*sin(clock*1.6),.004*cos(clock*2.)+.009*walking*sin(g.bob),0)
 idle.y-=.036*(1.-g.sitmix)
 var dest=idle.lerp(Vector3(.008,-.107,-.154),drink)
 position=start.lerp(dest,weight)+Vector3(0,.044,0)*sin(PI*weight)
 quaternion=g.cam.global_basis.get_rotation_quaternion().inverse().slerp(Quaternion.from_euler(Vector3(clampf(-g.pitch,-.32,.32)*.62+.59*tilt,-.08,.022*sin(clock*1.7))),weight)
 right.position=Vector3(.15,-.17,.23)*(1.-smoothstep(0.,.21,lift))
 left.position=Vector3(-.21,-.32,.25)*(1.-smoothstep(.17,.72,lift))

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

func hold_light(dt,walking):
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
 var drift=Vector3(.004*g.ride.sway+.004*walking*cos(g.bob*.5),.005*g.ride.shock+.008*walking*sin(g.bob)+.0027*sin(g.watch.draw_age*1.76),0)
 flashlight.position=Vector3(.183,-.128,-.308)+drift+Vector3(.06,-.29,.1)*(1.-t)+Vector3(-.065,-.19,.25)*(1.-clearance)
 flashlight.rotation=Vector3(.107-.58*(1.-t),.145,.09+.025*g.ride.sway)
 g.torch.position=Vector3(0,0,-.045).lerp(flashlight.transform*Vector3(0,0,-.15),clearance*t)
 var distance=2.8
 if g.aim.is_colliding():distance=clampf(origin.distance_to(g.aim.get_collision_point()),.58,2.8)
 g.torch.look_at(g.cam.to_global(Vector3(0,0,-distance)),g.cam.global_basis.y)
