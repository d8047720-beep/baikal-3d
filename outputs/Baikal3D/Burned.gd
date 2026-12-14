extends "res://Sanka.gd"
var glow=OmniLight3D.new()
var pane
var clear
var frozen

func build(builder):
 setup(builder,"Burned")
 dress(-1)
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
 if not active:
  breath_time=0.
  return
 var drop=smoothstep(.35,1.66,t)*(1.-smoothstep(4.78,5.19,t))
 position=Vector3(-2.945,2.24-.969*drop+.013*sin(5*t),1.436+.042*sin(t*2.))
 face(dt,Vector3(.15*cos(t*3.),-.43+.41*smoothstep(1.5,2.46,t)-.53*smoothstep(4.14,4.54,t),-.15+.15*sin(t*3.7)),.58+.39*sin(11*t))
 glow.light_energy=.39+.09*sin(t*4.)

 var cling=smoothstep(.63,1.36,t)*(1.-smoothstep(4.6,4.97,t))
 var grip=Vector3(.238,1.184-position.y,.249)
 reach_arm(".L",arms[".L"][2].lerp(grip,cling),Vector3(.405,-.29,.013),Quaternion.from_euler(Vector3(-.18+.26*cling,0.,.06*sin(4*t))))
 var scrape=Vector3(-.212,1.43-position.y+.059*sin(t*8.),.24)
 reach_arm(".R",arms[".R"][2].lerp(scrape,cling),Vector3(-.4,-.23,-.07),Quaternion.from_euler(Vector3(-.31*cling,.13*cos(t*9.),.22*cling)))
 exhale(dt,t>1.25,2.7)
