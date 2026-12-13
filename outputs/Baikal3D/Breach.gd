extends Node3D

var g
var wheel=Node3D.new()
var slats=[]
var roof=AudioStreamPlayer3D.new()
var frost=CPUParticles3D.new()
var deployed=0.
const STEPS=[33.45,32.96,32.44,31.97,31.42,30.95,30.31,29.8,29.2]
var lamp=OmniLight3D.new()
var pending=0.
var turn=0.
var impact=0.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK

func build(s):
 g=s.game
 add_child(wheel)
 wheel.position=Vector3(0,-.303,.14)
 s.pipe(-Z*.031,Vector3(.108,.15,.108),s.K,4,X*PI*.5)
 s.ring(Vector3.ZERO,.191,.031,"bd5431",0,X*PI*.5)
 for j in 6:
  var end=X.rotated(Z,j*PI/3.)*.19
  s.line(Vector3.ZERO,end,.023,s.S)
  s.egg(end,Vector3.ONE*.038,s.B,4)
 s.pipe(Z*.041,Vector3(.068,.023,.068),s.B,4,X*PI*.5)
 s.line(X*.18,Z*.09+X*.18,.032,s.K)
 s.bake(wheel)
 var glass=StandardMaterial3D.new()
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.albedo_color=Color("6798a328")
 glass.roughness=.29
 g.mesh(self,Y*.348,Vector3(.54,.72,.008),glass)
 add_child(lamp)
 lamp.position=Vector3(.08,.98,.46)
 lamp.light_color=Color("ff5524")
 lamp.omni_range=3.9
 lamp.hide()
 # The passage stays empty. The attack travels along the outside roof.
 for k in [-1,1]:
  s.soft(Vector3(.321*k,.35,.095),Vector3(.048,.89,.053),.009,s.S,4)
  for y in [-.05,.74]:
   s.egg(Vector3(.321*k,y,.128),Vector3(.024,.024,.016),s.B,4)
 s.soft(Vector3(0,.819,.098),Vector3(.734,.154,.156),.018,s.O,0)
 for j in range(-4,5):
  s.blk(Vector3(.071*j,.81,.18),Vector3(.035,.105,.006),s.B if j%2==0 else s.K,4,Z*-.45)
 s.bake(self)
 for j in 9:
  var slat=Node3D.new()
  add_child(slat)
  slats.append(slat)
  s.soft(Vector3.ZERO,Vector3(.595,.089,.023),.006,s.O,0)
  s.blk(Vector3(0,-.035,.015),Vector3(.59,.009,.009),s.B if j==8 else s.S,4)
  for k in [-1,1]:s.egg(Vector3(k*.267,0,.014),Vector3(.012,.012,.008),s.S,4)
  s.bake(slat)
 shutter(0.)
 add_child(roof)
 roof.unit_size=4.
 roof.max_distance=24.
 if DisplayServer.get_name()!="headless":
  var wav=AudioStreamWAV.new()
  wav.format=AudioStreamWAV.FORMAT_16_BITS
  wav.mix_rate=22050
  var pcm=PackedByteArray()
  pcm.resize(22050)
  var rng=RandomNumberGenerator.new()
  rng.seed=152
  for i in 11025:
   var t=i/22050.
   var v=.51*sin(TAU*(73.*t+1.6*(1.-exp(-35.*t))))*exp(-12.*t)
   v+=.19*sin(TAU*216.*t)*exp(-9.*t)+.38*rng.randf_range(-1.,1.)*exp(-49.*t)
   pcm.encode_s16(i*2,int(clampf(v,-1.,1.)*30000))
  wav.data=pcm
  roof.stream=wav
 add_child(frost)
 frost.emitting=false
 frost.one_shot=true
 frost.amount=52
 frost.lifetime=.95
 frost.explosiveness=.91
 frost.local_coords=false
 frost.direction=-Y
 frost.spread=75.
 frost.gravity=-Y*3.1
 frost.initial_velocity_min=.2
 frost.initial_velocity_max=1.65
 frost.mesh=BoxMesh.new()
 frost.mesh.size=Vector3(.011,.019,.008)
 frost.material_override=g.paint("74848c")

func shutter(value):
 deployed=value
 for i in slats.size():
  var travel=value*9.-(8-i)
  slats[i].visible=travel>0.
  slats[i].position=Vector3(0,.782-.083*maxf(0.,travel),.114)

func strike(z,side,heavy):
 impact=1.
 roof.global_position=Vector3(side,2.86,z)
 roof.volume_db=g.vol+6.
 roof.pitch_scale=.66 if heavy else 1.+side*.23
 if roof.stream:roof.play()
 frost.global_position=Vector3(side,2.44,z+.27)
 frost.restart()
 frost.emitting=true

func targeted():
 return g.aim.is_colliding() and g.aim.get_collider()==get_parent()

func advance(dt):
 if pending>0:
  pending=maxf(0,pending-dt)
  if pending==0 and g.power:g.enter_tunnel()
 roof.volume_db=g.vol+6.
 if g.tunnel<=0:
  if deployed>0.:shutter(move_toward(deployed,0.,dt*.72))
  return
 var prev=g.tunnel
 g.tunnel=maxf(0,prev-dt)
 if prev>32.5 and g.tunnel<=32.5:
  g.power=false
  g.update_all()
  g.effect(.53)
 impact=maxf(0,impact-dt*3.)
 for i in STEPS.size():
  if prev>STEPS[i] and g.tunnel<=STEPS[i]:
   strike(3.2-i*1.48,.29 if i%2 else -.29,false)
 if prev>33.45 and g.tunnel<=33.45:
  g.voice.say("roof")
  g.announce("Санька    /    «Слышишь? По крыше бегут. К хвосту!»",4.)
 if prev>29.2 and g.tunnel<=29.2:
  g.voice.say("shutter")
  g.announce("Санька    /    «Снаружи, на стыке! Дим, опускай бронештору!»",5.)
 if g.tunnel<=32.5:
  lamp.show()
  if g.tunnel<29.2 and int(prev/2.7)!=int(g.tunnel/2.7):
   strike(-8.97,.18,true)
  lamp.light_energy=.58+.27*sin(g.tunnel*5.)+impact
  if targeted() and Input.is_physical_key_pressed(KEY_E):
   var old=turn
   turn=minf(1.,turn+dt/2.4)
   if int(old*6)!=int(turn*6):g.effect(1.48)
 shutter(turn)
 wheel.rotation.z=-turn*TAU
 if turn>=1. or g.tunnel<=0:finish(turn>=1.)

func finish(ok):
 g.tunnel=0.
 g.power=ok
 g.repaired=false
 shutter(1.)
 lamp.hide()
 wheel.rotation.z=0.
 impact=0.
 g.update_all()
 g.effect(.55 if ok else .31)
 g.result="Закрыл бронештору. Заражённые сорвались с крыши." if ok else "Удар снаружи повредил питание стыка. Резервная заслонка выдержала."
 g.chapter.after_breach(ok)
 if ok:g.voice.say("saved")
 g.announce("Санька    /    «С крыши сорвались… Дим, руки-то у тебя трясутся»." if ok else "Резервная заслонка выдержала. Включи фонарь [F] и восстанови питание в №25.",8.)

func prompt():
 if g.tunnel>32.5:
  g.top.text="АС–001    /    ВХОД В ТОННЕЛЬ"
  return
 var distance=ceili(absf(g.player.position.z+9.))
 g.top.text="КРЫША   /   СТЫК 15–16     •     %d м     /     %d с     •     F   фонарь"%[distance,ceili(g.tunnel)]
 if targeted():
  g.tip.text="Удерживай E   ·   Опустить бронештору    %d%%"%int(turn*100)
 elif g.seated:g.tip.text="Пробел   встать и идти к красной лампе"
 else:g.tip.text="К красной лампе у двери №16   •   Удерживай E"
