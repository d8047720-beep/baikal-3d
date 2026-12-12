extends "res://Sanka.gd"

var arm=Node3D.new()
var glow=OmniLight3D.new()
var pane
var clear
var frozen

func build(builder):
 s=builder
 g=s.game
 name="Burned"
 s.car.add_child(self)
 hide()
 rotation.y=PI/2
 add_child(head)
 add_child(chest)
 add_child(arm)
 var img=Image.load_from_file(ProjectSettings.globalize_path("res://")+"../concepts/06-stages.png")
 img.generate_mipmaps()
 tex=ImageTexture.create_from_image(img)
 sculpt(true)
 head.scale=Vector3.ONE*1.1
 var coatmesh=s.grid(60,40,func(u,v):
  var r=.91+.09*sin(v*PI)+.019*sin(39*v+3*sin(5*u*TAU))
  return Vector3(.244*r*sin(u*TAU),-.76+v*.602,.176*r*cos(u*TAU)-.157))
 surface(chest,coatmesh,func(p):return Vector2(704+p.x*316,245-p.y*354),3.7)
 s.egg(Vector3(0,-.139,-.04),Vector3(.171,.211,.18),"645347",9)
 for k in [-1,1]:
  s.arc([Vector3(k*.126,-.118,-.094),Vector3(k*.112,-.171,.04),Vector3(0,-.25,.071)],.046,"a78444",5)
  for j in 3:
   var a=Vector3(k*.01,-.238,.066)
   s.arc([a,a+Vector3(k*.032,-.114,.01),a+Vector3(.025*k+.01*j,-.193-.021*j,.005)],.022,"997443",5)
  var hip=Vector3(k*.127,-.69,-.149)
  var knee=Vector3(k*.182,-1.128,-.013)
  var ankle=Vector3(k*.21,-1.502,-.17)
  s.coat_segment(hip,knee,.203,"302c2a")
  s.coat_segment(knee,ankle,.167,"242524")
  s.soft(ankle+Z*.048,Vector3(.153,.198,.313),.058,"191918",3)
  for j in 5:s.ring(ankle+Y*(.09+j*.027),.079,.012,"342b21",5)
  var shoulder=Vector3(.21*k,-.236,-.099)
  var elbow=Vector3(.357*k,-.019,-.041)
  s.egg(shoulder,Vector3(.212,.218,.204),"534c3e",5)
  s.coat_segment(shoulder,elbow,.176,"514b43")
  for j in 4:s.egg(elbow-Y*j*.027,Vector3(.151,.073,.158),"473f37",5,X*.25)
  s.bake(chest)
  var palm=Vector3(k*.271,.268 if k<0 else -.061,.223)
  if k>0:elbow=Vector3(.357,-.019,-.041)
  s.line(elbow,palm-Y*.036,.079,"211f1e",3)
  s.egg(palm,Vector3(.092,.127,.046),"292625",3)
  for j in 5:
   var start=palm+Vector3((j-2)*.018*k,.029,.009)
   var bend=start+Vector3((j-2)*.011*k,.055,.008)
   var end=bend+Vector3((j-2)*.009*k,.048-.007*abs(j-2),-.004)
   if j==0:
    bend=start+Vector3(-k*.036,.003,.009)
    end=bend+Vector3(-k*.028,.022,0)
   s.arc([start,bend,end],.016,"242326",3)
   s.egg(end,Vector3(.015,.021,.015),"413831",3)
   if j%2:vein(arm,start+Z*.01,bend+Z*.009)
  s.bake(arm)
  var q=Vector3(k*.068,-.017,.084)
  for j in range(10 if k<0 else 5):
   var next=q+Vector3(k*(.009*sin(j*4.8+k)-.003),-.009,.002*cos(j))
   vein(head,q,next)
   if j%3==0:vein(head,q,q+Vector3(.012*k,-.009,-.007))
   q=next
  var a=palm+Y*.036+Z*.024
  for j in 10:
   var b=a+Vector3(.011*sin(j*3.4),-.009,-.0006)
   vein(arm,a,b)
   a=b
 add_child(glow)
 glow.position=Vector3(-.2,.26,.23)
 glow.light_color=Color("92b7de")
 glow.light_energy=.77
 glow.omni_range=1.12
 pane=s.car.get_node("TeaGlass")
 frozen=pane.material_override
 clear=StandardMaterial3D.new()
 clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 clear.albedo_color=Color("36597538")
 clear.roughness=.55
 s=null

func vein(parent,a,b):
 var v=b-a
 var o=g.mesh(parent,(a+b)*.5,Vector3(.0021,v.length(),.0021),g.paint("c25019"),1)
 o.quaternion=Quaternion(Y,v.normalized())

func animate(dt):
 var t=34.-g.tunnel
 var active=g.tunnel>0. and t>.35 and t<5.4
 if visible!=active:
  visible=active
  pane.material_override=clear if active else frozen
 if not active:return
 var drop=smoothstep(.35,1.66,t)*(1.-smoothstep(4.41,5.4,t))
 position=Vector3(-1.925,2.24-.969*drop+.013*sin(5*t),1.436+.042*sin(t*2.))
 head.rotation=Vector3(.15*cos(t*3.),-.29+.19*sin(t*2.),-.15+.15*sin(t*3.7))
 arm.position.z=.006*sin(12*t)
 chest.rotation.x=.021*sin(t*4.)
 glow.light_energy=.39+.09*sin(t*4.)
 skin.set_shader_parameter("speech",.58+.39*sin(11*t))
