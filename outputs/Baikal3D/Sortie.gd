extends Control

const DOOR=Vector3(3.55,1.56,-270.)
const BOX=Vector3(3.1,1.42,-295.)
const AMBER=Color("f7c37b")
const RED=Color("ff8368")
const PALE=Color("f8efda")
var w
var g
var yard
var eye
var root=Node3D.new()
var crew=[]
var dead=[]
var repair=preload("res://RelayBox.gd").new()
var music=AudioStreamPlayer.new()
var beacon
var flare
var door_light
var stored
var train_parts={}
var phase=0
var age=0.
var clock=0.
var left=60.
var caption=""
var freeze=false
var next_noise=0.
var lens
var lever
var crowd=[]
var binds=[]
var handlamp
var score_time=0.
var flash_time=0.
var bob=0.
var latch=0.
var line_id=0
var cover_called=false
var hold_called=false
var fade=0.
var climb_from=Vector3.ZERO

func light(p,color,power,r):
 var lamp=OmniLight3D.new()
 root.add_child(lamp)
 lamp.position=p
 lamp.light_color=Color(color)
 lamp.light_energy=power
 lamp.omni_range=r
 return lamp

const CREW_SNOW_Y:=-.08

func begin(owner_watch):
 w=owner_watch
 g=w.game
 yard=g.yard
 eye=yard.view
 size=Vector2(1440,810)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 # Place the chosen coach beside the clearing, keeping the intro set intact.
 for part in yard.get_children():
  if not part.has_meta("wagon"):continue
  train_parts[part]=part.transform
  if part is MultiMeshInstance3D:part.scale.z*=w.RATIO
  part.position.z=part.position.z*w.RATIO+DOOR.z+(g.car+.5)*w.LENGTH-w.EXIT_Z
 yard.show_yard(true)
 g.hud.hide()
 for el in [w.hint,w.status,w.requests.pin,w.viewmodel,w.mood]:el.hide()
 w.alarm.stop()
 w.voices.stop()
 w.mood.bed.stream_paused=true
 yard.add_child(root)
 # The outdoor snow is visual geometry. Give the ragdolls a collision surface.
 g.solid(Vector3(5.,CREW_SNOW_Y-.09,-282.),Vector3(10.,.18,38.),"",root)
 # Bind the outdoor human route to the actual snow level before foot IK.
 # Leave the backdrop, effects, and every encounter/timer on their original root.
 var crew_support:=Node3D.new()
 crew_support.name="CrewSnowSupport"
 root.add_child(crew_support)
 crew_support.position.y=CREW_SNOW_Y
 repair.scene=self
 add_child(repair)
 add_child(music)
 stored=[eye.environment,yard.sun.light_energy,yard.sun.light_color,yard.lamp.spot_angle,yard.lamp.light_energy]
 var env=eye.environment.duplicate()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("03070f")
 env.ambient_light_color=Color("6d86ae")
 env.ambient_light_energy=.085
 env.fog_light_color=Color("182533")
 env.fog_light_energy=.24
 env.fog_density=.071
 eye.environment=env
 eye.fov=71.
 yard.sun.light_energy=.032
 yard.sun.light_color=Color("9fbfff")
 yard.lamp.show()
 yard.lamp.light_energy=3.8
 yard.lamp.spot_angle=23
 for i in 4:
  g.mesh(root,DOOR+Vector3(-.25+i*.23,-.6-i*.26,0),Vector3(.34,.085,1.32),g.paint("4e5551"))
 g.mesh(root,DOOR+Vector3(-.59,.48,0),Vector3(.18,2.13,1.26),yard.glow("eaa558",1.3))
 for s in [-1,1]:
  g.mesh(root,DOOR+Vector3(-.4,.48,s*.68),Vector3(.14,2.27,.1),g.paint("211916"))
  g.mesh(root,BOX+Vector3(0,0,.62*s),Vector3(.26,1.37,.05),g.paint("95743e"))
 g.mesh(root,BOX-Vector3(.16,0,0),Vector3(.39,1.4,1.24),g.paint("273331"))
 for i in 4:
  for j in 3:
   g.mesh(root,BOX+Vector3(.08,j*.26-.27,i*.25-.38),Vector3(.13,.21,.21),g.paint("64513a"),1).rotation.z=PI*.5
 lens=g.mesh(root,BOX+Vector3(.11,.58,0),Vector3(.18,.1,.76),yard.glow("ff431b",3.))
 lever=g.mesh(root,BOX+Vector3(.18,.44,.28),Vector3(.1,.4,.07),g.paint("bea567"))
 door_light=light(DOOR+Vector3(1,.7,0),"ffb555",5.,8.)
 beacon=light(BOX+Vector3(1.,.6,0),"ff3519",3.,7.)
 flare=light(Vector3(7,1.5,-282),"ffcf87",0.,9.)
 handlamp=light(Vector3(5,1.3,-278),"fff0ba",1.,4.)

 for i in 5:
  var actor=w.person(crew_support,31+i,false)
  actor.hide()
  crew.append(actor)
 for i in 9:
  var enemy=w.person(root,100+i,true)
  enemy.move_runner(0.,Vector3(14,0,-290),Vector3.LEFT,eye.position,false)
  enemy.hide()
  for node in enemy.get_children():
   if node is OmniLight3D:node.light_energy=.13
  dead.append(enemy)
 make_crowd()
 music.stream=score()
 music.volume_db=g.vol-8.
 if DisplayServer.get_name()!="headless":music.play()
 w.sound("slam",.65)
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 cinematic(0.)

func score():
 var wav=AudioStreamWAV.new()
 wav.mix_rate=16000
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 var data=PackedByteArray()
 var duration=8*wav.mix_rate
 data.resize(duration*2)
 var low=0.
 var rng=RandomNumberGenerator.new()
 rng.seed=491
 for i in duration:
  var t=i/16000.
  var u=fmod(t,.5)
  var note=[73.,73.,77.,73.,73.,73.,69.,65.][int(t)]
  var thump=sin(TAU*(49.*u+1.-exp(-36.*u)))*exp(-11.*u)
  low=lerpf(low,rng.randf_range(-1.,1.),.08)
  var string=sin(TAU*note*t+sin(PI*t)*.7)*sin(PI*fmod(t,1.))
  var pulse=sin(TAU*146.*t)+sin(TAU*147.*t)+sin(TAU*219.*t)
  var sample=thump*.38+string*.23+pulse*(.063+.043*sin(PI*t*.25))+low*.2
  data.encode_s16(i*2,int(28800*sample))
 wav.data=data
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wav.loop_end=duration
 return wav

# The rear ranks share six animated skeleton palettes from the front line.
# Bake the two strongest weights into vertex colors for instanced rendering.
func make_crowd():
 var verts=PackedVector3Array()
 var norms=PackedVector3Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 var actor=dead[0]
 var rig=actor.skeleton
 for obj in actor.find_children("*","MeshInstance3D",true,false):
  if not obj.skin:continue
  for j in obj.mesh.get_surface_count():
   var mat=obj.mesh.surface_get_material(j)
   if not mat or mat.resource_name not in ["Wool","Rail denim","Depot jacket","Portrait Skin","Boot leather","Old scarf","Portrait Hair"]:continue
   var arr=obj.mesh.surface_get_arrays(j)
   var points=arr[Mesh.ARRAY_VERTEX]
   var ids=arr[Mesh.ARRAY_BONES]
   var weights=arr[Mesh.ARRAY_WEIGHTS]
   if ids==null:continue
   var first=verts.size()
   for idx in arr[Mesh.ARRAY_INDEX]:indices.append(idx+first)
   verts.append_array(points)
   norms.append_array(arr[Mesh.ARRAY_NORMAL])
   var tone=1. if mat.resource_name=="Portrait Skin" else .62 if mat.resource_name=="Depot jacket" else .27
   for i in points.size():
    var a=i*4
    var b=a+1
    if weights[b]>weights[a]:
     a+=1
     b-=1
    for k in [i*4+2,i*4+3]:
     if weights[k]>weights[a]:
      b=a
      a=k
     elif weights[k]>weights[b]:b=k
    colors.append(Color(ids[a]/31.,ids[b]/31.,weights[a]/maxf(.001,weights[a]+weights[b]),tone))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=verts
 data[Mesh.ARRAY_NORMAL]=norms
 data[Mesh.ARRAY_INDEX]=indices
 data[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var shader=Shader.new()
 shader.code="""
shader_type spatial;
uniform mat4 palette[21];
varying float tone;
void vertex(){
 mat4 skin=palette[int(COLOR.r*31.+.5)]*COLOR.b+palette[int(COLOR.g*31.+.5)]*(1.-COLOR.b);
 VERTEX=(skin*vec4(VERTEX,1.)).xyz;
 NORMAL=normalize(mat3(skin)*NORMAL);
 tone=COLOR.a;
}
void fragment(){
 vec3 dye=tone>.9?vec3(.20,.124,.09):tone>.45?vec3(.051,.035,.03):vec3(.019,.017,.02);
 ALBEDO=dye;
 ROUGHNESS=.89;
}
"""
 for j in 6:
  var group=MultiMeshInstance3D.new()
  group.multimesh=MultiMesh.new()
  group.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  group.multimesh.mesh=mesh
  group.multimesh.instance_count=8
  group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  group.material_override=ShaderMaterial.new()
  group.material_override.shader=shader
  group.hide()
  root.add_child(group)
  crowd.append(group)
 for i in rig.get_bone_count():binds.append(rig.get_bone_global_rest(i).affine_inverse())

func wave():
 for j in 6:
  var group=crowd[j]
  group.show()
  if phase==0 and j!=0:
   dead[j].move_runner(.04,Vector3(14.-clock*1.7,0,-290.),Vector3.LEFT,eye.position,false)
  var rig=dead[j].skeleton
  var poses:Array[Transform3D]=[]
  for b in binds.size():poses.append(rig.get_bone_global_pose(b)*binds[b])
  group.material_override.set_shader_parameter("palette",poses)
  for k in 8:
   var i=k*6+j
   var z=-299.+fmod(clock*1.52+i*1.731,23.)
   var x=10.+j*1.25+1.3*sin(i*8.6)+((17.-age)*1.6 if phase==0 else 0.)
   var h=.96+.035*(i%6)
   var p=Vector3(x,1.61*h-.15+.036*sin(clock*5+i),z)
   var basis=Basis(Vector3.UP,-1.02+.31*sin(i*11.))*Basis(Vector3.RIGHT,.15+.15*sin(clock*4.+i))
   group.multimesh.set_instance_transform(k,Transform3D(basis.scaled(Vector3.ONE*h),p))

func aim_at(p,to):
 eye.position=p
 eye.look_at(yard.to_global(to),Vector3.UP)

func cinematic(dt):
 if line_id<1:
  line_id=1
  g.voice.say("alarm")
 var t=age
 if t>=12. and line_id<4:
  line_id=4
  g.voice.say("outsideC")
 elif t>=9.5 and line_id<3:
  line_id=3
  g.voice.say("outsideB")
 elif t>=5. and line_id<2:
  line_id=2
  g.voice.say("outsideA")
 caption="Михалыч   /   Встали. Тяга пропала. Шестеро на выход, остальные запирают двери."
 var walk=smoothstep(1.,12.,t)
 var z=-269.+walk*(-10.)
 var snatch=smoothstep(11.9,13.55,t)
 for i in 5:
  var a=crew[i]
  var delay=.55*(4-i)
  if t<delay:continue
  var leave=smoothstep(delay,delay+1.4,t)
  var p=Vector3(4.5+(i%2)*1.33,0,z-2.-i*1.05)
  p=p.lerp(Vector3(6.+(i%2)*1.45,0,-280.-i*1.52),smoothstep(13.,16.,t))
  p=Vector3(3.15,0,-270.).lerp(p,leave)
  if i==4:
   p.x+=1.9*smoothstep(8.,11.,t)+snatch*10.
   p.z+=snatch*2.
  var fresh=not a.visible
  a.visible=t<13.45 or i!=4
  a.move_runner(0. if fresh else dt,p,Vector3.RIGHT if t>11. else Vector3.FORWARD,eye.position,false)
  a.position.y+=.91*(1.-leave)-.005
  if i==4:
   a.rotation.z=-snatch*1.35
   a.position.y+=snatch*.26
   handlamp.position=p+Vector3(.22,1.2-.98*snatch,0)
 if t<2.8:
  aim_at(Vector3(8.7,1.85,-265.2),Vector3(3.9,1.36,-270.7))
 elif t<9.5:
  if t>=5.:caption="Паша   /   Снег по колено… Слышите? Там кто-то идёт рядом."
  var out=smoothstep(2.8,4.7,t)
  aim_at(Vector3(3.11+1.55*out,2.55-.9*out+.044*sin(t*8.),lerpf(-270.,z+1.,out)),Vector3(5.1,1.22,z-6.))
 else:
  caption="Паша   /   Стойте. Там, у деревьев…" if t<12. else "Семён   /   ПАШКА!   Назад! Прикройте техника!"
  var victim=crew[4].position
  var target=Vector3(minf(victim.x,10.)-.2,1.18,victim.z).lerp(Vector3(12.,1.4,-284.),smoothstep(13.,14.,t))
  aim_at(Vector3(5.8,1.55,-282.25),target.lerp(Vector3(4.6,1.3,-289.),smoothstep(14.5,17.,t)))
  var predator=dead[0]
  predator.show()
  predator.move_runner(0. if predator.previous==Vector3.ZERO else dt,Vector3(14.-smoothstep(10.,12.,t)*7.+snatch*10.,0,-285.3+snatch*2.),Vector3.LEFT,eye.position,false)
  predator.position.y-=.08
  predator.strike_pose(smoothstep(11.,12.,t),0.)
  yard.lamp.light_energy=.1 if t>12.32 and t<13.38 else 4.
  if t>=12. and latch==0:
   latch=1
   w.sound("growl",.73)
   w.mood.nearby("slam",yard.to_global(victim),3.,.69)
  if t>13.4:
   handlamp.position=Vector3(8,.22,-284.)
   handlamp.light_energy=.8+.42*sin(clock*14.)
   wave()
 if t>=17.:fight()

func fight():
 g.voice.stop()
 phase=4
 age=0.
 left=60.
 eye.fov=75.
 aim_at(Vector3(4.6,1.65,-280.),Vector3(4.6,1.32,-286.))
 w.weapon=1
 w.stock[1]=maxi(w.stock[1],9)
 w.delay=0.
 w.equip()
 w.viewmodel.reparent(eye,false)
 w.viewmodel.show()
 for i in 3:
  var actor=w.person(root,140+i,true)
  var p=Vector3([4.6,5.9,3.8][i],0,-285.-i*4.)
  actor.move_runner(0.,p,Vector3.BACK,eye.position,false)
  blockers.append({"actor":actor,"p":p,"hp":100,"wait":i*1.35,"fall":false})
 crew[4].hide()
 yard.lamp.light_energy=2.8
 w.alarm.volume_db=g.vol-3.
 if DisplayServer.get_name()!="headless":w.alarm.play()
 music.volume_db=g.vol+1.
 next_noise=1.5
 for i in 4:
  var a=crew[i]
  a.show()
  a.move_runner(0.,Vector3(6.6+i%2,0,-278.-2.4*i),Vector3.RIGHT,eye.position,false)

var blockers=[]
var hurt=0.
var marker_time=0.
var burst=0.
var remaining=3
var cover_time=0.

func approach(dt):
 w.delay=maxf(0.,w.delay-dt)
 w.switch_age=maxf(0.,w.switch_age-dt)
 w.draw_age+=dt
 w.pose()
 w.viewmodel.show()
 hurt=maxf(0.,hurt-dt)
 marker_time=maxf(0.,marker_time-dt)
 burst=maxf(0.,burst-dt)
 var exhausted=w.stock.max()<=0
 if exhausted:cover_time-=dt
 for b in blockers:
  if exhausted and b.hp>0 and cover_time<=0.:
   cover_time=2.4
   w.mood.report(1)
   b.hp=0
   remaining-=1
  if b.hp<=0:
   if not b.fall:
    b.fall=true
    var impulse=b.p-eye.position
    impulse.y=.08
    preload("res://Fall.gd").new().begin(b.actor,impulse.normalized())
   continue
  b.wait-=dt
  var delta=eye.position-b.p
  delta.y=0.
  var d=delta.length()
  if b.wait<=0.:
   if d>1.05:b.p+=delta.normalized()*minf(d-1.,1.43*dt)
   elif hurt<=0.:
    hurt=1.35
    w.health-=12
    w.sound("growl",.88)
    if w.health<=0:
     finish(false)
     return
  b.actor.move_runner(dt,b.p,delta.normalized(),eye.position,false)
  if d<1.6:b.actor.strike_pose(smoothstep(.86,1.35,hurt),0.)
 if remaining==0 and eye.position.distance_to(BOX)<2.4:
  phase=1
  left=60.
  w.viewmodel.hide()
  w.sound("relay")

func strike():
 if w.delay>0.:return
 var k=w.weapon
 if w.stock[k]<=0:
  w.sound("relay")
  return
 w.delay=[.65,.32,1.05][k]
 w.stock[k]-=1
 w.mood.report(k)
 if k:burst=.11
 var ray=-eye.basis.z
 var target=null
 var reach=[2.45,15.,10.][k]
 for b in blockers:
  if b.hp<=0:continue
  var delta=b.p-eye.position
  var d=Vector2(delta.x,delta.z).dot(Vector2(ray.x,ray.z))/maxf(.01,ray.x*ray.x+ray.z*ray.z)
  if d<0 or d>reach:continue
  var miss=ray*d-delta
  if miss.y<.03 or miss.y>2.05 or Vector2(miss.x,miss.z).length()>(.65 if k==0 else .44):continue
  reach=d
  target=b
 if target!=null:
  target.hp-=[35,52,115][k]
  target.wait=.27
  marker_time=.2
  if target.hp<=0:remaining-=1
  w.mood.nearby("growl",yard.to_global(target.p),-4.,1.2)

func defend(dt):
 wave()
 var line_shift=clampf(-eye.position.z-280.,0.,14.)
 var hit=false
 for i in dead.size():
  var a=dead[i]
  var lane=i%4
  var cycle=5.1+.25*(i%3)
  var u=fmod(age+i*1.63,cycle)/cycle
  var recoil=smoothstep(.71,.81,u)
  var origin=Vector3(6.6+lane%2,0,-278.-2.4*lane-line_shift)
  var dest=Vector3(origin.x+1.+(1.-minf(1.,u/.71))*(6.+i%3)+recoil*1.65,0,origin.z+.67*sin(i+u*5.))
  var fresh=not a.visible or u<.05
  a.visible=u<.99
  a.move_runner(0. if fresh else dt,dest,Vector3.LEFT,eye.position,false)
  a.rotation.z=-1.52*recoil
  a.position.y-=recoil*1.43+.08
  if u>.675 and u<.76:
   hit=true
   var ally=crew[lane]
   ally.pose("Spine",Vector3(.32,-.28,.07))
   ally.reach_arm(".L",Vector3(.21,1.,.72),Vector3(.4,.8,.15),Quaternion.IDENTITY)
   ally.reach_arm(".R",Vector3(-.14,.91,.59),Vector3(-.42,.84,.12),Quaternion.IDENTITY)
   if flash_time<=0:
    flash_time=.3
    flare.position=origin+Vector3(.8,1.,.25)
    w.mood.nearby("slam",root.to_global(flare.position),-6.,1.4)
 for i in 4:
  var ally=crew[i]
  var escape=smoothstep(.04+i*.11,.67+i*.11,1.-clampf(eye.position.distance_to(DOOR)/25.,0.,1.)) if phase==2 else 0.
  if escape>0. or not hit or flash_time<.13:
   var dest=Vector3(4.84+.37*i,0,-270.4-i*.64)
   var start=Vector3(6.6+i%2+.32*sin(age*2+i),0,-278.-2.4*i-line_shift)
   ally.move_runner(dt,start.lerp(dest,escape),Vector3.RIGHT if escape<.9 else Vector3.FORWARD,eye.position,false)
 flash_time-=dt
 flare.light_energy=6.*smoothstep(.19,.28,flash_time)
 next_noise-=dt
 if next_noise<=0:
  next_noise=randf_range(1.7,3.8)
  w.sound(["growl","slam","relay"].pick_random(),randf_range(.62,1.08))

func action(e,key):
 if key==KEY_ESCAPE:
  if repair.visible:
   repair.hide()
   repair.dragging=false
   Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  else:
   freeze=not freeze
   g.voice.stream_paused=freeze
   music.stream_paused=freeze
   w.alarm.stream_paused=freeze
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if freeze else Input.MOUSE_MODE_CAPTURED
  queue_redraw()
  return
 if freeze:
  if key==KEY_TAB:g.main_menu()
  return
 if not phase:
  if key==KEY_ENTER:fight()
  return
 if phase==3:return
 if repair.visible:
  repair.action(e,key)
  return
 if e is InputEventMouseMotion:
  var look:Vector2=g.input_router.mouse_look(e)
  eye.rotation.y-=look.x
  eye.rotation.x=clampf(eye.rotation.x-look.y,-1.3,1.3)
 if phase==4:
  if key in [KEY_1,KEY_2,KEY_3]:
   w.weapon=key-KEY_1
   w.equip()
   w.viewmodel.reparent(eye,false)
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:strike()
  return
 if key==KEY_E and eye.position.distance_to(BOX if phase==1 else DOOR)<2.4:
  if phase==1:
   aim_at(BOX+Vector3(1.22,.1,.52),BOX)
   repair.show()
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   w.sound("relay")
  else:
   phase=3
   climb_from=eye.position
   age=0.
   w.sound("slam")

func repaired():
 repair.hide()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 phase=2
 lens.material_override=yard.glow("58ffbc",3.)
 beacon.light_color=Color("69efbf")
 door_light.light_energy=9.
 aim_at(BOX+Vector3(1.2,.2,.4),DOOR)
 w.sound("relay",.7)

func step(dt):
 if freeze:return
 age+=dt
 clock+=dt
 if phase==0:
  cinematic(dt)
  if age>2. and age<11. and clock>score_time:
   score_time=clock+.51
   w.mood.nearby("step",eye.global_position+Vector3(1,-1,-1),-3.,randf_range(.71,.94))
 elif phase==3:
  var u=smoothstep(0.,2.2,age)
  var p=climb_from.lerp(DOOR+Vector3(-.39,.96,0),u)
  p.y+=.045*sin(u*TAU*3.)
  aim_at(p,DOOR+Vector3(-1.,1.,0.))
  fade=smoothstep(.7,2.1,age)
  if age>=2.2:
   finish(true)
   return
 else:
  if phase==4:
   if w.stock.max()<=0 and not cover_called:
    cover_called=true
    g.voice.say("cover")
   approach(dt)
   if w.lost:return
  else:left-=dt
  if repair.visible and not hold_called and left>18.:
   hold_called=true
   g.voice.say("hold")
  if left<15. and line_id!=7:
   line_id=7
   g.voice.say("back")
  if left<=0:
   finish(false)
   return
  defend(dt)
  if burst>0.:
   flare.position=eye.position-eye.basis.z
   flare.light_energy=burst*46.
  music.pitch_scale=1.+.26*(1.-left/60.)
  if repair.visible:
   repair.advance(dt)
  else:
   var look:Vector2=g.input_router.stick_look(dt)
   eye.rotation.y-=look.x
   eye.rotation.x=clampf(eye.rotation.x-look.y,-1.3,1.3)
   var move:Vector3=g.input_router.movement().rotated(Vector3.UP,eye.rotation.y)
   var travel=move*(5.6 if g.input_router.held(&"sprint") else 3.2)*minf(.12,dt)
   bob+=travel.length()*2.5
   eye.position=(eye.position+travel).clamp(Vector3(3.43,1.,-298.),Vector3(6.25,2.,-267.))
   eye.position.y=1.62+(.04*sin(bob) if g.ride.enabled else 0.)
   if travel.length()>0 and clock>score_time:
    score_time=clock+.36
    w.mood.nearby("step",eye.global_position-Vector3.UP,-4.,.93)
 lever.rotation.x=lerpf(lever.rotation.x,-1.5*repair.pull,minf(1.,dt*10.))
 beacon.light_energy=2.+2.*maxf(0.,sin(clock*6.)) if phase!=2 else 1.5
 yard.flakes.position=eye.position+Vector3.UP*3.
 queue_redraw()

func finish(success):
 music.stop()
 g.voice.stop()
 w.alarm.stop()
 w.alarm.stream_paused=false
 yard.lamp.hide()
 eye.environment=stored[0]
 yard.sun.light_energy=stored[1]
 yard.sun.light_color=stored[2]
 yard.lamp.spot_angle=stored[3]
 yard.lamp.light_energy=stored[4]
 w.viewmodel.reparent(g.cam,false)
 w.viewmodel.hide()
 for part in train_parts:part.transform=train_parts[part]
 yard.show_yard(false)
 root.queue_free()
 w.sortie=null
 hide()
 queue_free()
 if not success:
  w.fail("Заражённые прорвались к бригаде." if w.health<=0 else "Бригада не успела вернуться к поезду.")
  return
 w.cleared+=1
 if w.requests.repair==0:w.requests.repair=1
 w.people[15]=maxi(0,w.people[15]-1)
 w.refresh(15)
 w.debrief()
 w.checkpoint()

func label(y,msg,fs=21,c=PALE):
 draw_string_outline(ThemeDB.fallback_font,Vector2(0,y),msg,HORIZONTAL_ALIGNMENT_CENTER,1440,fs,6,Color.BLACK)
 draw_string(ThemeDB.fallback_font,Vector2(0,y),msg,HORIZONTAL_ALIGNMENT_CENTER,1440,fs,c)

func _draw():
 if freeze:
  draw_rect(Rect2(0,0,1440,810),Color("050910cf"))
  label(395,"ВЫЛАЗКА    /    ПАУЗА",30)
  label(455,"Esc   продолжить    •    F9   с начала вылазки    •    Tab   меню")
 elif phase==0:
  draw_rect(Rect2(0,0,1440,79),Color.BLACK)
  draw_rect(Rect2(0,720,1440,90),Color.BLACK)
  label(49,"ПЕРЕГОН   /   03:00     •     БРИГАДА  06        Enter   пропустить",16,AMBER)
  label(770,caption)
 elif phase==3:
  draw_rect(Rect2(0,0,1440,810),Color(0,0,0,fade))
  label(700,"Пятеро внутри. Закрывай!")
 else:
  var p=DOOR if phase==2 else BOX
  var d=eye.position.distance_to(p)
  if phase==4:
   if hurt>1.:draw_rect(Rect2(0,0,1440,810),Color(.55,0,0,(hurt-1.)*.6))
   label(56,"ПРОБЕЙСЯ К ЩИТУ   /   ЗАРАЖЁННЫХ  %d"%remaining if remaining else "ДОБЕРИСЬ ДО ЩИТА   /   У ЩИТА НАЧНЁТСЯ ОТСЧЁТ",23,AMBER)
   label(95,"Семён   /   Прикрою! Двигайся к щиту!" if w.stock.max()<=0 else "♥ %d    /    %s   %d    •    1–3   сменить    •    ЛКМ   атака"%[w.health,w.ARMS[w.weapon],w.stock[w.weapon]],18)
   draw_arc(Vector2(720,405),7,0,TAU,24,RED if marker_time>0 else PALE,2,true)
  else:label(60,"%02d:%02d   /   %s"%[int(ceili(left)/60.0),ceili(left)%60,"ВЕРНИСЬ В ПОЕЗД" if phase==2 else "ВОССТАНОВИ ТЯГУ И ВЕРНИСЬ"],27,RED if left<16 else AMBER)
  if repair.visible:
   label(754,"Семён   /   Мы держим проход!" if left>15 else "Семён   /   Дима, уходим!")
  else:
   var local=eye.to_local(yard.to_global(p))
   var turn="развернись" if local.z>0 else "левее" if local.x< -1.6 else "правее" if local.x>1.6 else "вперёд"
   if phase==4:
    label(755,"Устрани заражённых, чтобы открыть щит" if d<2.4 and remaining else "Красный щит   •   %d м   /   %s   •   Shift   бег"%[ceili(d),turn])
   else:label(755,("E   открыть щит" if phase==1 else "E   подняться в вагон") if d<2.4 else "%s    •    %d м    /    %s    •    Shift   бег"%["Красный щит" if phase==1 else "Освещённая дверь",ceili(d),turn])
   if local.z<0:
    var point=eye.unproject_position(yard.to_global(p+Vector3.UP*.86))
    draw_arc(point,13,0,TAU,32,AMBER,3,true)
