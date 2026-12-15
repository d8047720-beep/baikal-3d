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
 prepare_legs()
 dress(20+i if not enemy else -1)
 if not enemy:
  var dyes=[Vector3(.11,.14,.12),Vector3(.25,.095,.044),Vector3(.062,.098,.14),Vector3(.14,.11,.08)]
  for o in find_children("*","MeshInstance3D",true,false):
   for j in o.mesh.get_surface_count():
    var m=o.get_surface_override_material(j)
    var src=o.mesh.surface_get_material(j)
    if m is ShaderMaterial and src:
     if src.resource_name=="Depot jacket":m.set_shader_parameter("uniform_color",dyes[i%4])
     if src.resource_name in ["Oxide red wool","Tweed","Weathered canvas"]:m.set_shader_parameter("dye",dyes[(i+2)%4])
  pack=Node3D.new()
  add_child(pack)
  var bag=stage.surface("392c23" if i%2 else "293833")
  g.mesh(pack,Vector3.ZERO,Vector3(.327,.428,.21),bag,2)
  for s in [-1,1]:
   g.mesh(pack,Vector3(.094*s,0,-.091),Vector3(.029,.36,.027),stage.surface("161915"))
  g.mesh(pack,Vector3(0,-.033,-.093),Vector3(.26,.17,.079),bag,2)
  g.mesh(pack,Vector3(0,.082,-.114),Vector3(.246,.009,.012),stage.surface("b79960"))
  scale=Vector3.ONE*(.95+.021*(i%5))
 else:
  scale=Vector3.ONE*1.11
  var glow=OmniLight3D.new()
  add_child(glow)
  glow.position=Vector3(0,1.05,.26)
  glow.light_color=Color("ff551d")
  glow.light_energy=.78
  glow.omni_range=1.48

var previous=Vector3.ZERO
var previous_speed=0.
var dodge=0.
var pack:Node3D

func move_runner(dt,point,heading,player,platform=true):
 var p=point
 if platform and not infected:
  var offset=0.
  var gap=Vector2(p.x-player.x,p.z-player.z).length()
  if gap<1.38 and p.z>-14.:
   offset=(.67 if p.x>=player.x else -.67)*(1.-smoothstep(.42,1.38,gap))
  dodge=move_toward(dodge,offset,dt*2.35) if dt>0. else 0.
  p.x=clampf(p.x+dodge,2.09,8.75)
 if dt<=0.:
  previous=p
  previous_speed=0.
  rotation.y=atan2(heading.x,heading.z)
 var delta=p-previous
 previous=p
 var velocity=delta/maxf(.001,dt)
 var speed=minf(5.8,velocity.length())
 var target=velocity if speed>.21 else heading
 var turn=wrapf(atan2(target.x,target.z)-rotation.y,-PI,PI)
 rotation.y+=clampf(turn,-6.7*dt,6.7*dt)
 position=p
 previous_speed=move_toward(previous_speed,speed,dt*11.)
 var power=smoothstep(.04,2.38,previous_speed)
 var stride_length=scale.y*lerpf(1.38,2.46,clampf(speed/4.5,0.,1.))
 pace=fposmod(pace+speed*dt/stride_length,1.) if dt>0. else fposmod(runner_id*.317,1.)
 var wave=sin(TAU*(pace+.093))
 var bounce=-cos(2.*TAU*(pace-.14))*.042*power
 var pelvis=.54 if not infected else -.745
 var hip=(.916 if not infected else .876)+bounce
 var step=(1.-smoothstep(2.65,3.36,p.x))*(1.-smoothstep(-16.71,-15.53,p.z)) if not infected else 0.
 position.y=scale.y*(hip-pelvis)+(.95+step*.257 if platform else 0.)
 var lean=clampf(turn,-.25,.25)
 var forward=(.26 if infected else -.34)+.125*power
 pose("Spine",Vector3(forward,-.162*wave*power,-lean+.044*wave*power))
 var glance=sin(PI*smoothstep(.4,1.8,p.z-3.)) if runner_id in [0,2,6] else 0.
 var jerk=.14*sin(16.*clock)*sin(3.12*clock) if infected else 0.
 face(dt,Vector3(-forward*.7+.029*sin(TAU*pace*2.)+jerk,.124*wave-.68*glance,.41*lean+jerk),.42+.26*wave if infected else .13+.07*wave,.09*power)
 if not infected:
  pack.position=Vector3(.025*wave,.918+.39*bounce,-.10+forward*.32)
  pack.rotation=Vector3(forward*.87,-.136*wave,-lean+.038*wave)
 for side in [".L",".R"]:
  var sign_x=1 if side==".L" else -1
  var phase=fposmod(pace+(.5 if sign_x<0 else 0.),1.)
  # Contact travels backwards by the runner's exact displacement. The heel
  # lifts first during recovery, then the knee drives the foot forwards.
  var reach=stride_length*.14/scale.y
  var u=clampf((phase-.28)/.72,0.,1.)
  var z=reach-phase*stride_length/scale.y
  if phase>.28:
   z=lerpf(-reach,reach,smoothstep(.21,.91,u))-.153*sin(PI*minf(u/.491,1.))+.062*sin(PI*smoothstep(.62,1.,u))
  var lift=power*(lerpf(.13,.31,smoothstep(2.,5.,speed))*sin(PI*pow(u,.76))+.026*sin(TAU*u))
  var ankle=Vector3(0,.1+lift-hip,z*power)
  solve_leg(side,ankle,1.01*lift+.5*power*sin(PI*minf(u*1.65,1.)))
  var swing=sin((phase-.415)*TAU)*power
  var wrist=Vector3(sign_x*(.244+.039*cos(TAU*phase)),pelvis+.285+.17*swing,.232+.323*swing)
  if not infected:wrist.y-=.195-.076*power
  else:wrist.y-=.151*(1.-power)
  if infected:wrist+=Vector3(.047*sign_x,.141+.098*sign_x*sin(clock*7.),.06+.075*sign_x)
  reach_arm(side,wrist,Vector3(.394*sign_x,pelvis+.262,-.41),Quaternion.from_euler(Vector3(-.6,.1*sign_x,0)))

func prepare_legs():
 for side in [".L",".R"]:
  var a=skeleton.get_bone_global_rest(joints["Thigh"+side]).origin
  var b=skeleton.get_bone_global_rest(joints["Shin"+side]).origin
  var c=skeleton.get_bone_global_rest(joints["Boot"+side]).origin
  legs[side]=[(b-a).normalized(),(c-b).normalized(),a.distance_to(b),b.distance_to(c)]

func solve_leg(side,ankle,roll):
 var length1=legs[side][2]
 var length2=legs[side][3]
 var dist=clampf(ankle.length(),.08,length1+length2-.002)
 var axis=ankle.normalized()
 var along=(length1*length1+dist*dist-length2*length2)/(2.*dist)
 var knee=axis*along+Vector3(0,axis.z,-axis.y)*sqrt(maxf(0.,length1*length1-along*along))
 orient("Thigh"+side,Quaternion(legs[side][0],knee.normalized()))
 orient("Shin"+side,Quaternion(legs[side][1],(axis*dist-knee).normalized()))
 orient("Boot"+side,Quaternion(Vector3.RIGHT,roll))

func strike_pose(lunge,recoil):
 if lunge<=0 and recoil<=0:return
 pose("Spine",Vector3(.26+lunge*.39-recoil*.54,-.22*lunge,.16*recoil))
 for side in [".L",".R"]:
  var sign_x=1 if side==".L" else -1
  var arm=lunge if (runner_id%2==0)==(sign_x==1) else .58*lunge
  var wrist=Vector3(sign_x*(.27-.13*arm),-.49+.28*arm-.19*recoil,.32+.44*arm-.13*recoil)
  reach_arm(side,wrist,Vector3(.43*sign_x,-.49,-.19),Quaternion.from_euler(Vector3(-.6,.1*sign_x,0)))

func passenger_pose(dt,player_pos,pleading,panic):
 var t=clock+runner_id*1.72
 var gap=to_local(player_pos)
 var near=1.-smoothstep(1.,4.,gap.length())
 var shake=sin(12.*t)*(.039 if panic else .007)
 var shiver=.5+.5*cos(t*1.27)
 var raise_hand=.7+.28*sin(5.*t) if pleading else .5*shiver if panic else 0.
 var lean=-.31+.048*sin(2.*t)+.15*float(panic)
 pack.position=Vector3(.012*sin(t),.918,-.10+lean*.32)
 pack.rotation=Vector3(lean,0,.025*sin(t))
 pose("Spine",Vector3(lean,0,.055*sin(t)+shake))
 var look=clampf(atan2(gap.x,gap.z),-.94,.94)*near
 face(dt,Vector3(.39-.125*near+.071*sin(2.5*t)+shake,look+.14*cos(t),.063),.38 if panic else .18*shiver,.19*shiver)
 reach_arm(".R",Vector3(-.246+.10*shiver,.55+.54*raise_hand,.157+.14*raise_hand),Vector3(-.37,.64,-.22),Quaternion.from_euler(Vector3(-.25,0,-.2)))
 reach_arm(".L",Vector3(.19-.12*shiver,.70+.09*shiver,.23),Vector3(.39,.66,-.16),Quaternion.from_euler(Vector3(.1,-.4,0)))
