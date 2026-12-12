extends "res://Sanka.gd"
var glow=OmniLight3D.new()
var pane
var clear
var frozen

func build(builder):
 setup(builder,"Burned")
 hide()
 rotation.y=PI/2
 add_child(glow)
 glow.position=Vector3(-.2,.26,.23)
 glow.light_color=Color("92b7de")
 glow.omni_range=1.12
 pane=builder.car.get_node("TeaGlass")
 frozen=pane.material_override
 clear=StandardMaterial3D.new()
 clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 clear.albedo_color=Color("36597538")
 clear.roughness=.55

func animate(dt):
 var t=34.-g.tunnel
 var active=g.tunnel>0. and t>.35 and t<5.4
 if visible!=active:
  visible=active
  pane.material_override=clear if active else frozen
 if not active:return
 var drop=smoothstep(.35,1.66,t)*(1.-smoothstep(4.41,5.4,t))
 position=Vector3(-1.925,2.24-.969*drop+.013*sin(5*t),1.436+.042*sin(t*2.))
 face(dt,Vector3(.15*cos(t*3.),-.29+.19*sin(t*2.),-.15+.15*sin(t*3.7)),.58+.39*sin(11*t))
 glow.light_energy=.39+.09*sin(t*4.)

 var reach=smoothstep(1.05,1.68,t)*(1.-smoothstep(3.84,4.52,t))
 pose("Forearm.L",Vector3(-.13+.15*reach,.12*(1.-reach),0.))
 pose("Hand.L",Vector3(-.21*(1.-reach),0.,.095*sin(4*t)))
