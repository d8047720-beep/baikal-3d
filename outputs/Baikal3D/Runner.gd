extends "res://Sanka.gd"
var legs={}
var infected=false
var runner_id=0
var pace=0.
var anchors={}
var fear=0.
var appeal=0.
var pack_lag=0.
var stride_blend=0.
var balance=0.
var pose_wait=0.

# Presentation-only: timers never enter Watch/TwoSpoons saves or route logic.
var npc_idle_time:=0.
var npc_notice_hold:=0.
var npc_notice_blend:=0.
var npc_voice_edge:=0.
var npc_voice_body:=0.
var npc_look_yaw:=0.
var npc_look_pitch:=.21
var npc_drive:=0.
var npc_turn:=0.
var npc_shift_settle:=0.
var npc_gesture_amplitude:=0.


func spawn(stage,i,enemy):
 runner_id=i
 infected=enemy
 setup(stage,"Burned" if enemy else "Driver" if i%3==0 else "Sanka")
 playback.stop()
 skeleton.reset_bone_poses()
 prepare_legs()
 dress(20+i if not enemy else -1)
 if enemy:apply_portrait(500+i)
 if not enemy:
  var dyes=[Vector3(.11,.14,.12),Vector3(.164,.093,.058),Vector3(.062,.098,.14),Vector3(.14,.11,.08),Vector3(.093,.084,.103),Vector3(.066,.075,.069)]
  for o in find_children("*","MeshInstance3D",true,false):
   for j in o.mesh.get_surface_count():
    var m=o.get_surface_override_material(j)
    var src=o.mesh.surface_get_material(j)
    if m is ShaderMaterial and src:
     if src.resource_name=="Depot jacket":m.set_shader_parameter("uniform_color",dyes[i%dyes.size()])
     if src.resource_name in ["Oxide red wool","Tweed","Weathered canvas"]:m.set_shader_parameter("dye",dyes[(i+2)%dyes.size()])
  pack=Node3D.new()
  add_child(pack)
  var bag=stage.surface("392c23" if i%2 else "293833")
  g.mesh(pack,Vector3.ZERO,Vector3(.327,.428,.21),bag,2)
  for s in [-1,1]:
   g.mesh(pack,Vector3(.094*s,0,-.091),Vector3(.029,.36,.027),stage.surface("161915"))
  g.mesh(pack,Vector3(0,-.033,-.093),Vector3(.26,.17,.079),bag,2)
  g.mesh(pack,Vector3(0,.082,-.114),Vector3(.246,.009,.012),stage.surface("b79960"))
  var height=.946+.089*fposmod(i*.618,1.)
  var build_scale=.92+.135*fposmod(i*.349+.32,1.)
  scale=Vector3(height*build_scale,height,height*(.97+.1*fposmod(i*.471,1.)))
 else:
  scale=Vector3.ONE*(.978+.066*fposmod(i*.731,1.))
  var glow=OmniLight3D.new()
  glow.name="InfectedGlow"
  add_child(glow)
  glow.position=Vector3(0,1.05,.26)
  glow.light_color=Color("ff551d")
  glow.light_energy=.78
  glow.omni_range=1.48

var previous=Vector3.ZERO
var previous_speed=0.
var dodge=0.
var pack:Node3D

func move_runner(dt,point,heading,player,platform=true,crouch_drop=0.):
 var p=point
 if platform and not infected:
  var dodge_target=0.
  var gap=Vector2(p.x-player.x,p.z-player.z).length()
  if gap<1.38 and p.z>-14.:
   dodge_target=(.67 if p.x>=player.x else -.67)*(1.-smoothstep(.42,1.38,gap))
  dodge=move_toward(dodge,dodge_target,dt*2.35) if dt>0. else 0.
  p.x=clampf(p.x+dodge,2.09,8.75)
 if dt<=0.:
  anchors.clear()
  previous=p
  previous_speed=0.
  npc_drive=0.
  npc_turn=0.
  rotation.y=atan2(heading.x,heading.z)
 var delta=p-previous
 previous=p
 var velocity=delta/maxf(.001,dt)
 var speed=minf(5.8,velocity.length())
 var target=velocity if speed>.21 else heading
 var turn=wrapf(atan2(target.x,target.z)-rotation.y,-PI,PI)
 rotation.y+=clampf(turn,-6.7*dt,6.7*dt)
 position=p
 var prior_speed:float=previous_speed
 previous_speed=move_toward(previous_speed,speed,dt*11.)
 if not infected and dt>0.:
  npc_drive=lerpf(npc_drive,clampf((previous_speed-prior_speed)/maxf(dt*6.4,.001),-1.,1.),1.-exp(-dt*5.2))
  npc_turn=lerpf(npc_turn,clampf(turn,-.38,.38),1.-exp(-dt*7.))
 var power=smoothstep(.03,1.17,previous_speed)
 stride_blend=lerpf(stride_blend,smoothstep(1.7,3.55,previous_speed),1.-exp(-dt*7.))
 var stride_length=scale.y*lerpf(1.23,2.22,stride_blend)
 pace=fposmod(pace+speed*dt/stride_length,1.) if dt>0. else fposmod(runner_id*.317,1.)
 var wave=sin(TAU*(pace+.093))
 var bounce=-cos(2.*TAU*(pace-.13))*lerpf(.016,.039,stride_blend)*power
 balance=lerpf(balance,.026*wave*power,1.-exp(-dt*10.))
 var pelvis=.54 if not infected else -.745
 # For an authored crouch, lower the pelvis before solving the same foot
 # targets. A post-IK root translation would carry the feet below the deck.
 var hip=(.916 if not infected else .876)+bounce
 if not infected and crouch_drop>0.:
  # Unfold the deep squat when the character starts moving sideways, so
  # the bent lower leg stays above the deck as the feet change support.
  var safe_depth:=lerpf(.53,.27,smoothstep(.08,.72,speed))
  hip=maxf(.42,hip-minf(crouch_drop,safe_depth)/maxf(scale.y,.001))
 var step=(1.-smoothstep(2.65,3.36,p.x))*(1.-smoothstep(-16.71,-15.53,p.z)) if not infected else 0.
 position.y=scale.y*(hip-pelvis)+(.95+step*.257 if platform else 0.)
 var lean=clampf(turn,-.25,.25)
 var forward=(.26 if infected else -.34)+.045*power+.103*stride_blend+.009*sin(clock*1.61+offset)
 # Existing foot IK owns the path; anticipatory upper-body weight never shifts an ankle target.
 var fresh_freedom:=0. if infected else 1.-smoothstep(.004,.064,float(crouch_drop))
 var recovery:=npc_drive*fresh_freedom
 forward+=.057*recovery
 pose("Spine",Vector3(forward,-.162*wave*power-.113*npc_turn*fresh_freedom,-lean+.044*wave*power))
 var glance=sin(PI*smoothstep(.4,1.8,p.z-3.)) if runner_id in [0,2,6] else 0.
 var jerk=.14*sin(16.*clock)*sin(3.12*clock) if infected else 0.
 face(dt,Vector3(-forward*.7+.029*sin(TAU*pace*2.)+jerk,.124*wave-.68*glance+.34*npc_turn*fresh_freedom,.41*lean+jerk-.024*recovery),.42+.26*wave if infected else .13+.07*wave,.09*power)
 if not infected:
  pack_lag=lerpf(pack_lag,wave*power,1.-exp(-dt*9.))
  pack.position=Vector3(.023*pack_lag,.918+.39*bounce,-.10+forward*.32)
  pack.rotation=Vector3(forward*.87,-.092*pack_lag,-lean+.038*pack_lag)
 for side in [".L",".R"]:
  var sign_x=1 if side==".L" else -1
  var phase=fposmod(pace+(.5 if sign_x<0 else 0.),1.)
  # Contact travels backwards by the runner's exact displacement. The heel
  # lifts first during recovery, then the knee drives the foot forwards.
  var contact=lerpf(.59,.29,stride_blend)
  var reach=stride_length*contact*.5/scale.z
  var u=clampf((phase-contact)/(1.-contact),0.,1.)
  var z=reach-phase*stride_length/scale.z
  if phase>contact:
   z=lerpf(-reach,reach,smoothstep(.21,.91,u))-.133*stride_blend*sin(PI*minf(u/.491,1.))+.062*sin(PI*smoothstep(.62,1.,u))
  var stride_height=power*(lerpf(.082,.27,stride_blend)*sin(PI*pow(u,.76))+.026*sin(TAU*u))
  var ankle=Vector3(-balance,.1+stride_height-hip,z*power)
  plant(side,ankle,stride_height*.76+(.18+.36*stride_blend)*power*sin(PI*minf(u*1.65,1.)),phase<=contact and power>.28,platform)
  var swing=sin((phase-.415)*TAU)*power
  var wrist=Vector3(sign_x*(.244+.039*cos(TAU*phase)),pelvis+.285+.17*swing,.232+.323*swing)
  if not infected:
   var idle=Vector3(sign_x*(.304+.012*sin(clock+offset)),pelvis-.085+.009*sin(clock*1.93+offset),.065+.05*sign_x)
   wrist.y-=.245-.096*stride_blend
   wrist.z=.117+.267*swing+.101*stride_blend
   # Soft opposing arm catch on the first step, followed by a quiet stop.
   var catch_step:=recovery*.039
   wrist=idle.lerp(wrist,power)
   wrist.z+=catch_step*(.65+.35*swing)
  else:wrist.y-=.151*(1.-power)
  if infected:wrist+=Vector3(.047*sign_x,.141+.098*sign_x*sin(clock*7.),.06+.075*sign_x)
  reach_arm(side,wrist,Vector3(.394*sign_x,pelvis+.262,-.41),Quaternion.from_euler(Vector3(-.6 if infected else 1.14-.78*stride_blend-.48*swing,.1*sign_x,0)))

func prepare_legs():
 for side in [".L",".R"]:
  var a=skeleton.get_bone_global_rest(joints["Thigh"+side]).origin
  var b=skeleton.get_bone_global_rest(joints["Shin"+side]).origin
  var c=skeleton.get_bone_global_rest(joints["Boot"+side]).origin
  legs[side]=[(b-a).normalized(),(c-b).normalized(),a.distance_to(b),b.distance_to(c)]

# Contact points stay in world space while the hip moves or turns above them.
func plant(side,ankle,roll,contact,platform=false):
 var hip=skeleton.get_bone_global_pose(joints["Thigh"+side]).origin
 if contact:
  if not anchors.has(side):
   var at=skeleton.to_global(hip+ankle)
   if platform:
    var lp=get_parent().to_local(at)
    var rise=.257*(1.-smoothstep(2.65,3.36,lp.x))*(1.-smoothstep(-16.71,-15.53,lp.z))
    lp.y=.95+rise+scale.y*.1
    at=get_parent().to_global(lp)
   anchors[side]=at
  var planted=skeleton.to_local(anchors[side])-hip
  if planted.distance_to(ankle)<.22:
   ankle=planted
   roll=0.
  else:anchors.erase(side)
 else:anchors.erase(side)
 # Anatoliy's route reaches the outer end of the actual carriage treads,
 # where the generic root ramp differs from the surface under each boot.
 # Keep the authored root, yaw and the anchor XZ; resolve only sole clearance.
 if platform and runner_id==7 and g.intro==get_parent() and position.x<3.53:
  var lead_in:=1.-smoothstep(3.44,3.53,position.x)
  ankle=ankle.lerp(clear_boarding_tread(side,hip,ankle,roll),lead_in)
 solve_leg(side,ankle,roll)

func clear_boarding_tread(side:String,hip:Vector3,ankle:Vector3,roll:float)->Vector3:
 # Rig-space bounds of the approved Sanka outsole, measured from Boot.L/R.
 var sx:float=1. if side==".L" else -1.
 var stage=get_parent()
 var exit:Vector3=stage.EXIT
 var into_station:Transform3D=stage.global_transform.affine_inverse()*skeleton.global_transform
 var pitches:=Quaternion(Vector3.RIGHT,roll)
 var clearance:=0.
 # This boot releases its lower-step plant into the upper riser. Lead that
 # existing transfer before its XZ anchor changes, rather than snapping up.
 var upper_transfer:=1.-smoothstep(exit.x+.255,exit.x+.42,position.x) if side==".R" else 0.
 for x in [-.040,.018,.078]:
  for z in [-.075,.060,.155,.224]:
   var mid:Vector3=into_station*(hip+ankle+pitches*Vector3(x*sx,-.1002,z))
   # These are the rendered lower and upper edges from Chita.station().
   # Raise the shoe at the approach to a riser, not on the switch frame.
   var z_out:=absf(mid.z-exit.z)-.775
   var low_out:=maxf(absf(mid.x-exit.x-.38)-.595,z_out)
   var high_out:=maxf(absf(mid.x-exit.x-.07)-.335,z_out)
   var low:=1.-smoothstep(-.006,.14,low_out)
   var high:=1.-smoothstep(-.006,.14,high_out)
   var surface:=exit.y+maxf(.174*low,.291*high)
   if upper_transfer>0. and low>.5:surface=maxf(surface,exit.y+.174+.117*upper_transfer)
   clearance=maxf(clearance,surface-mid.y)
 return ankle+Vector3.UP*(minf(clearance,.318)/maxf(.01,into_station.basis.y.length()))

func solve_leg(side,ankle,roll):
 var length1=legs[side][2]
 var length2=legs[side][3]
 var dist=clampf(ankle.length(),.08,length1+length2-.002)
 var axis=ankle.normalized()
 var along=(length1*length1+dist*dist-length2*length2)/(2.*dist)
 var knee=axis*along+Vector3.BACK.slide(axis).normalized()*sqrt(maxf(0.,length1*length1-along*along))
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

# Called only by Roster after the same stock conversation gates accept the cue.
func npc_notice(seconds:=1.4):
 npc_notice_hold=maxf(npc_notice_hold,seconds)

# Duty keeps its authored route, own leg IK, door timings and hand targets.
# Its tick writes both bones each frame; these brief overlays do not accumulate.
func npc_after_duty(dt:float,moving:float,waiting:bool):
 if dt<=0. or not visible:return
 var named_bias:=float(runner_id%3)-1.
 npc_shift_settle=lerpf(npc_shift_settle,1. if waiting else 1.-moving,1.-exp(-dt*4.4))
 var breath:=sin(clock*(1.38+.12*float(runner_id)))
 npc_add_angle("Spine",Vector3(.028*breath*npc_shift_settle,.019*named_bias*npc_shift_settle,.028*named_bias*npc_shift_settle))
 npc_add_angle("Head",Vector3(.021*breath*npc_shift_settle,-.037*named_bias*npc_shift_settle,0.))

func npc_add_angle(bone:String,delta:Vector3):
 var i:int=joints[bone]
 var q:Quaternion=axes[bone]
 var before:=skeleton.get_bone_pose_rotation(i)
 skeleton.set_bone_pose_rotation(i,(before*q.inverse()*Quaternion.from_euler(delta)*q).normalized())

func passenger_pose(dt,player_pos,pleading,panic):
 pose_wait+=dt
 var d=global_position.distance_squared_to(g.cam.global_position)
 var is_speaking:bool=g.watch.story.speaker_slot==get_meta("seat",-2) and g.voice.speaking() and g.watch.requests.speaker!="Дима"
 if d>16. and pose_wait<[.12,.07,.033][g.character_quality] and not pleading and not is_speaking and npc_notice_hold<=0.:return
 dt=pose_wait
 pose_wait=0.
 if dt<=0.:return
 npc_idle_time+=dt
 npc_notice_hold=maxf(0.,npc_notice_hold-dt)
 var temperament:=posmod(runner_id,4)
 var bias:float=(float(posmod(runner_id*73,19))/19.-.5)*2.
 var t:float=npc_idle_time+.382*runner_id
 var cycle:=fposmod(t,9.1+.63*float(temperament))
 var beat:=smoothstep(.62,1.20,cycle)*(1.-smoothstep(2.07,2.77,cycle))
 var look_away:=smoothstep(4.10,4.78,cycle)*(1.-smoothstep(5.71,6.51,cycle))
 var gap=to_local(g.cam.global_position)-Vector3(0,1.2,.03)
 var near=1.-smoothstep(1.,4.,global_position.distance_to(player_pos))
 fear=lerpf(fear,float(panic),1.-exp(-dt*4.8))
 appeal=lerpf(appeal,float(pleading),1.-exp(-dt*5.2))
 var notice:bool=npc_notice_hold>0. or is_speaking or pleading
 npc_notice_blend=lerpf(npc_notice_blend,1. if notice else .33*near,1.-exp(-dt*(6.4 if notice else 2.7)))
 var speech:=clampf(g.voice.mouth(),0.,1.) if is_speaking else 0.
 npc_voice_edge=lerpf(npc_voice_edge,speech,1.-exp(-dt*11.))
 npc_voice_body=lerpf(npc_voice_body,npc_voice_edge,1.-exp(-dt*3.8))
 var impulse:=clampf((npc_voice_edge-npc_voice_body)*2.1,0.,.49)
 var cold:=.5+.5*cos(t*1.17+.54*sin(t*.71))
 var stir:float=sin(10.*t)*(.004+.024*fear)
 var idle_hold:float=beat*(1.-maxf(npc_notice_blend,fear))
 var tendency:float=[.080,-.20,.13,-.084][temperament]
 var shoulders:float=(-.020+float(temperament)*.013)*idle_hold+(.018+.021*fear)*sin(t*1.09)
 var lean=-.31+.019*sin(1.48*t)+.134*fear+.040*npc_voice_body
 if temperament==1:lean+=.036*idle_hold
 if temperament==2:lean-=.033*idle_hold
 var settling:=.031*sin(t*.91+bias)+.030*bias*idle_hold
 pack.position=Vector3(.010*sin(t)+settling*.27,.918+.004*cold,-.10+lean*.32)
 pack.rotation=Vector3(lean,shoulders*.8,settling)
 pose("Spine",Vector3(lean,shoulders+.036*bias*npc_voice_body,settling+stir))
 var look:float=clampf(atan2(gap.x,gap.z),-.94,.94)
 var toward:float=lerpf(tendency+(.28 if bias>0. else -.28)*look_away,look,npc_notice_blend)
 var target_pitch:=lerpf(.29+.085*look_away,clampf(-atan2(gap.y,maxf(.16,Vector2(gap.x,gap.z).length())), -.32,.35),npc_notice_blend)
 npc_look_yaw=lerpf(npc_look_yaw,toward,1.-exp(-dt*4.8))
 npc_look_pitch=lerpf(npc_look_pitch,target_pitch,1.-exp(-dt*5.1))
 face(dt,Vector3(npc_look_pitch+.041*sin(2.13*t)+.11*impulse+stir,npc_look_yaw,.037*bias+.026*sin(t*.79)),npc_voice_edge,.09*cold+.22*fear)
 var authored_appeal:float=appeal*(.66+.16*sin(4.8*t))+.37*cold*fear
 var gesture:float=clampf(authored_appeal+.38*npc_voice_body+.29*impulse,0.,1.)
 var amplitude:float=.105*idle_hold+.12*npc_voice_body+.34*authored_appeal
 npc_gesture_amplitude=amplitude
 var rest_r:=Vector3(-.275+.031*cold,.57+.041*cold,.163)
 var rest_l:=Vector3(.260-.043*cold,.61+.012*cold,.196)
 # Different waiting habits: listen with shoulders, rub cuff, hold strap, check aisle.
 match temperament:
  0:rest_r+=Vector3(.023,.042,.019)*idle_hold
  1:rest_l+=Vector3(-.071,.102,.056)*idle_hold
  2:rest_r+=Vector3(.076,.124,-.031)*idle_hold
  3:rest_l+=Vector3(-.075,.062,.105)*idle_hold
 var lead_right:=temperament!=1
 var rg:=gesture if lead_right else maxf(authored_appeal*.7,gesture*.17)
 var lg:=gesture if not lead_right else gesture*.19
 var right=rest_r+Vector3(.045,.439,.158)*rg
 var left=rest_l+Vector3(-.041,.300,.124)*lg
 reach_arm(".R",right,Vector3(-.37,.64,-.22),Quaternion.from_euler(Vector3(-.20-.16*rg,.057*bias,-.19-.24*rg)))
 reach_arm(".L",left,Vector3(.39,.66,-.16),Quaternion.from_euler(Vector3(.10-.10*lg,-.30,.09*lg)))
