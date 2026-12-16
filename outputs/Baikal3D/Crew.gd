extends "res://Sanka.gd"
var role
var game
var car
var speaking=0.
var identity
var heavy
var npc_focus:=0.
var npc_yaw:=0.
var npc_pitch:=.17
var npc_words:=0.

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
 dress({"driver":1,"orlov":2,"kolya":3,"semen":4}[id])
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
 if id=="semen":scale=Vector3.ONE*.98
 if id=="kolya":scale=Vector3.ONE*1.025
 clock={"driver":.2,"orlov":1.7,"kolya":3.1,"semen":.91}[id]
 npc_yaw=-.76 if id=="driver" else 0.
 npc_pitch=.065 if id=="driver" else .19
 g.solid(Vector3(0,1.08,.24),Vector3(.636,.84,.62),id,self)

func _process(dt):
 if not g.running or g.intro or g.chapter.mode!="" or (g.yard and g.yard.active) or not visible or global_position.distance_squared_to(g.player.global_position)>196.:return
 speaking=maxf(0.,speaking-dt)
 var d=to_local(g.cam.global_position)-Vector3(0,1.28,.32)
 var engaged=d.length()<2.65 and (speaking>0 or g.selected==role)
 var speech=g.voice.mouth() if g.voice.cue.begins_with(role) else 0.
 if g.watch.active and g.watch.requests.speaker_time>0. and g.watch.requests.speaker=={"orlov":"Орлов","driver":"Михалыч","kolya":"Коля","semen":"Семён"}.get(role,"-"):
  engaged=true
  speech=g.voice.mouth()
 # Retain exact seat, feet, authored hand targets and original request timings.
 # A focus envelope gives head/shoulders distinct settle and release rather than snaps.
 npc_focus=lerpf(npc_focus,1. if engaged else 0.,1.-exp(-dt*(6.7 if engaged else 2.9)))
 npc_words=lerpf(npc_words,speech,1.-exp(-dt*8.6))
 var accent:=clampf((speech-npc_words)*1.6,0.,.43)
 var c:float=cycle()
 var gesture=smoothstep(.35,1.3,c)*(1.-smoothstep(2.4,3.55,c))*(1.-npc_focus)
 var task:=smoothstep(4.65,5.25,c)*(1.-smoothstep(6.23,7.36,c))*(1.-npc_focus)
 var yaw=.10*sin(clock*.81)
 var nod=.19+.049*sin(clock)
 var shoulder:=Vector3(.012*sin(clock*1.6),.016*sin(clock*.88),.009*sin(clock*.64))
 match role:
  "driver":
   yaw=-.76+.11*sin(clock*.55)+.18*task
   nod=.065+.084*cos(clock*.71)+.079*task
   shoulder+=Vector3(.018*task,-.034*task,0.)
  "orlov":
   yaw+=.10*task
   nod+=gesture*.19+.066*task
   shoulder+=Vector3(.035*gesture+.025*task,-.033*gesture,.008)
  "kolya":
   yaw-=gesture*.48
   shoulder+=Vector3(.03*gesture,-.044*gesture,-.019*task)
  "semen":
   yaw+=gesture*.45
   nod+=.091*task
   shoulder+=Vector3(.019*task,.03*gesture,.019*gesture)
 if npc_focus>.0001:
  yaw=lerpf(yaw,clampf(atan2(d.x,d.z),-1.24,1.24),npc_focus)
  nod=lerpf(nod,clampf(-atan2(d.y,Vector2(d.x,d.z).length()),-.39,.25),npc_focus)
 npc_yaw=lerpf(npc_yaw,yaw,1.-exp(-dt*6.5))
 npc_pitch=lerpf(npc_pitch,nod,1.-exp(-dt*5.4))
 face(dt,Vector3(npc_pitch+speech*.075+.068*accent,npc_yaw,.039*sin(clock*.78)),speech,.18*speech)
 npc_seated_upper("Spine",shoulder+Vector3(.029*accent,.021*npc_focus*sin(clock*.97),0.))
 lift=lerpf(lift,speech,1.-exp(-dt*5.))
 if role=="driver":
  reach_arm(".R",Vector3(-.23-.020*task,1.017+.09*lift+.027*task,.736-.022*task),Vector3(-.43,.963,.36),Quaternion.from_euler(Vector3(-.095,.24,-.1)))
  reach_arm(".L",Vector3(.229,.844,.472),Vector3(.36,.86,.27),Quaternion.from_euler(Vector3(.29,.18,.1)))
 else:
  var reach=gesture if role!="semen" else lift*.79
  var pace:float=.88 if role=="orlov" else .78 if role=="semen" else 1.
  var target=arms[".R"][2]+Vector3(.057*reach,.118*lift+.029*reach+.024*accent,.105*reach)*pace
  if role=="orlov":target+=Vector3(.048,-.015,.035)*task
  reach_arm(".R",target,Vector3(-.354,.864,.24),Quaternion.from_euler(Vector3(.11,.12,-.17*reach)))
 pose("Hand.R",Vector3(.18*lift,0,-.22*lift))
 exhale(dt,not g.power,3.8)

# Apply only to the clip-driven chest after its existing facial/breathing sample.
func npc_seated_upper(bone:String,angle:Vector3):
 var i:int=joints[bone]
 var b:Quaternion=axes[bone]
 var old:=skeleton.get_bone_pose_rotation(i)
 skeleton.set_bone_pose_rotation(i,(old*b.inverse()*Quaternion.from_euler(angle)*b).normalized())

func cycle():
 return fposmod(clock,8.4)
