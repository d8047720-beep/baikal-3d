extends Node3D
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var head=Node3D.new()
var chest=Node3D.new()
var hand:Node3D
var skin
var elapsed=0.
var s
var g
var tex

func build(builder):
 s=builder
 g=s.game
 name="Sanka"
 s.car.add_child(self)
 position=Vector3(-.974,0,.62)
 add_child(chest)
 chest.position=Y*.59
 chest.add_child(head)
 head.position=Vector3(-.028,.69,.32)
 head.rotation=Vector3(.1,.24,.25)
 head.scale=Vector3.ONE*1.16
 var img=Image.load_from_file("res://../concepts/17-tea.png".replace("res://",ProjectSettings.globalize_path("res://")))
 img.generate_mipmaps()
 tex=ImageTexture.create_from_image(img)
 sculpt()
 coat()
 s=null

func surface(parent,geo,project,brightness,face=false):
 var a=geo.surface_get_arrays(0)
 var uv=PackedVector2Array()
 var dims=Vector2(tex.get_width(),tex.get_height())
 for v in a[Mesh.ARRAY_VERTEX]:uv.append(project.call(v)/dims)
 a[Mesh.ARRAY_TEX_UV]=uv
 var obj=MeshInstance3D.new()
 parent.add_child(obj)
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var m=ShaderMaterial.new()
 var sh=Shader.new()
 sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic;
uniform float gain;
uniform float speech=0.;
uniform float blink=0.;
uniform bool is_face=false;
varying vec3 p;
void vertex(){
 p=VERTEX;
 if(is_face && p.z>0.065){
  VERTEX.y-=speech*.006*smoothstep(.074,.10,-p.y);
 }
}
void fragment(){
 vec3 c=texture(fabric,UV).rgb;
 if(is_face && p.z>.055){
  float lid=length(vec2((abs(p.x)-.038)/.023,p.y/.009));
  c=mix(c,vec3(.042,.019,.013),blink*(1.-smoothstep(.65,1.,lid)));
 }
 ALBEDO=min(c*gain,vec3(.83));
 ROUGHNESS=.97;
 SPECULAR=.06;
 EMISSION=c*.34;
}
"""
 m.shader=sh
 m.set_shader_parameter("is_face",face)
 m.set_shader_parameter("fabric",tex)
 m.set_shader_parameter("gain",brightness)
 obj.material_override=m
 return m

func sculpt(infected=false):
 # Profiles in portrait coordinates, from chin to crown.
 var rows=[[-106,13,38,51],[-97,31,59,31],[-76,49,80,15],[-53,61,92,5],[-30,71,99,1],[-13,76,101,0],[4,78,97,0],[21,79,103,0],[48,84,104,0],[85,81,91,-6],[115,53,64,-9],[134,2,3,-12]]
 var mesh=s.grid(120,96,func(u,v):
  var i=mini(10,int(v*11))
  var a=rows[i]
  var b=rows[i+1]
  var t=v*11-i
  var y=lerpf(a[0],b[0],t)
  var x=sin(u*TAU)*lerpf(a[1],b[1],t)
  var z=cos(u*TAU)*lerpf(a[2],b[2],t)+lerpf(a[3],b[3],t)
  if z>35:
   z+=23*exp(-pow(x/10.,2)-pow((y+32)/14.,2))+14*exp(-pow(x/8.,2)-pow((y+12)/27.,2))
   z+=6*exp(-pow((abs(x)-12)/6.,2)-pow((y+39)/5.,2))
   z-=8*exp(-pow((abs(x)-33)/18.,2)-pow(y/9.,2))
   z+=7*exp(-pow((abs(x)-35)/24.,2)-pow((y-15)/7.,2))
   z+=5*exp(-pow((abs(x)-41)/17.,2)-pow((y+20)/12.,2))
   z+=5*exp(-pow(x/25.,2)-pow((y+63)/11.,2))
   z-=4*exp(-pow(x/21.,2)-pow((y+65)/2.,2))
  return Vector3(x,y,z)*.00114)
 if infected:
  skin=surface(head,mesh,func(p):return Vector2(769,261)+Vector2(p.x*327,-p.y*361).rotated(-.14),1.32,true)
 else:skin=surface(head,mesh,func(p):return Vector2(496,341)+Vector2(p.x,-p.y).rotated(-.34)/.00114,1.04,true)
 for k in [-1,1]:
  s.egg(Vector3(.089*k,-.015,.009),Vector3(.029,.069,.041),"915c44",9)
  s.egg(Vector3(.097*k,-.014,.018),Vector3(.015,.045,.02),"6b4032",9)
 s.egg(Vector3(0,.044,-.061),Vector3(.202,.224,.165),"231c19")
 var rng=RandomNumberGenerator.new()
 rng.seed=413
 for i in 86:
  var a=rng.randf_range(-1.72,1.72)
  var p=Vector3(.098*sin(a),.085,.121*cos(a))
  var pts=[]
  var len_h=rng.randf_range(.024,.057)+.032*abs(sin(a))
  for j in 7:
   var t=j/6.
   pts.append(p+Vector3(.011*sin(5*t+i*.2),-len_h*t,.009*sin(t*PI)-.016*t))
  s.arc(pts,rng.randf_range(.0015,.004),"33231b" if i%4 else "493126",5)
 s.bake(head)
 if infected:
  s.egg(Vector3(0,.085,-.009),Vector3(.208,.148,.247),"261f1b",5)
  for i in 145:
   var a=rng.randf_range(-PI,PI)
   var start=Vector3(.062*sin(a),.146,.053*cos(a))
   var b=Vector3(.091*sin(a),rng.randf_range(.099,.136),.112*cos(a))
   var end=Vector3(.099*sin(a),rng.randf_range(.008,.066)-.04*abs(sin(a)),.12*cos(a))
   s.arc([start,b,end.lerp(b,.41)+X*.012,end],rng.randf_range(.003,.008),"27201e" if i%3 else "403432",5)
  s.bake(head)
  return
 var hat=s.grid(144,44,func(u,v):
  var a=u*TAU
  var r=(1.03 if v<.36 else .99)*sqrt(1.-pow(maxf(0,(v-.33)/.67),2))*(1.+.017*cos(a*48))
  return Vector3(.112*r*sin(a)-.023*v,.062+.145*v+.008*cos(a),.132*r*cos(a)-.047*v))
 surface(head,hat,func(p):return Vector2(482,282)+Vector2(p.x*740,-(p.y-.06)*777).rotated(-.21),1.15)
 for i in 62:
  var a=i*TAU/62.
  var p=Vector3(.114*sin(a),.063+.008*cos(a),.135*cos(a))
  s.arc([p+Y*.006,p,p-Z*.008+Y*.023-X*.004,p-Z*.014+Y*.048-X*.008],.004,"733621",5)
 s.bake(head)

func coat():
 var body=s.grid(84,56,func(u,v):
  var a=TAU*u
  var r=.94+.09*sin(v*PI)-.43*pow(v,10.)+.014*sin(39*v+3*sin(a*4))
  return Vector3(.251*r*sin(a),v*.598-.078,.184*r*cos(a)+.11*v))
 surface(chest,body,func(p):return Vector2(562+p.x*524,672-p.y*411),2.25)
 for j in 68:
  var a=j*TAU/68.
  s.arc([Vector3(.147*cos(a),.49,.212+.132*sin(a)),Vector3(.144*cos(a),.54,.214+.137*sin(a)),Vector3(.127*cos(a),.61,.211+.113*sin(a))],.012,"463a31" if j%3 else "352d27",5)
 s.egg(Vector3(-.021,.584,.261),Vector3(.164,.236,.163),"714733",9)
 for j in 5:
  s.egg(Vector3(-.016,.47+.03*j,.212),Vector3(.286-.011*j,.081,.271-.012*j),"41372f" if j%2 else "332c27",5,X*.21)
 for k in [-1,1]:
  var shoulder=Vector3(.195*k,.462,.134)
  var elbow=Vector3(.28*k,.339,.395)
  var wrist=Vector3(.154*k,.304,.733 if k<0 else .573)
  var sleeve=s.grid(48,60,func(u,v):
   var a=TAU*u
   var center=shoulder.lerp(elbow,v*2) if v<.5 else elbow.lerp(wrist,2*v-1)
   var dir=(elbow-shoulder).lerp(wrist-elbow,smoothstep(.29,.72,v)).normalized()
   var right=Y.cross(dir).normalized()
   var r=(.118-.031*v+.006*sin(51*v+sin(3*a)*1.6)+.005*sin(11*a+24*v))*smoothstep(-.02,.16,v)
   return center+(right*cos(a)+dir.cross(right)*sin(a))*r)
  surface(chest,sleeve,func(p):return Vector2(404 if k<0 else 741,402)+Vector2((p.x-.226*k)*396,(p.z-.12)*444),1.72)
  s.egg(shoulder,Vector3(.197,.205,.212),"282b29",5)
  s.egg(wrist-Z*.012,Vector3(.154,.153,.202),"382f29",5,Y*(-k*.32))
  for j in 38:
   var ang=j*TAU/38.
   var v=Vector3(.076*cos(ang),.075*sin(ang),0)
   s.arc([wrist+v-Z*.041,wrist+v,wrist+v*.78+Z*.046-X*.011*k],.009,"4e4033" if j%2 else "41342e",5)
  for j in 6:s.ring(wrist-Z*.009*j,.078,.014,"433a33",5,Vector3(PI/2,-k*.39,0))
  s.bake(chest)
  var palm=Node3D.new()
  chest.add_child(palm)
  palm.position=wrist+Vector3(-.044*k,-.012,.067)
  palm.rotation.y=-.57*k
  if k<0:hand=palm
  s.egg(Vector3.ZERO,Vector3(.112,.079,.161),"a8785c",9,Y*(-k*.64))
  for j in 4:
   var base=Vector3(-.034+j*.022,.006,.034)
   var tip=base+Vector3(-k*.016,-.044,.074-.011*abs(j-1))
   var joint=base+Vector3(-k*.009,.003,.038)
   s.arc([base,joint,tip.lerp(joint,.37)+Y*.008,tip],.022,"ac785a",9)
   s.egg(joint,Vector3(.022,.021,.029),"a16d52",9)
   s.egg(tip+Y*.005+Z*.007,Vector3(.013,.009,.014),"bf9278",9)
  s.egg(Vector3(-k*.043,.013,.008),Vector3(.034,.036,.087),"ab7558",9,Y*(-k*.91))
  s.bake(palm)
  var seam=Vector3(.176*k,.507,.255)
  s.arc([seam,Vector3(.121*k,.396,.251),Vector3(.006,.273,.24)],.012,"554838",5)
  for j in 18:
   s.egg(seam.lerp(Vector3(.015*k,.28,.249),j/18.),Vector3(.004,.006,.003),"887257",5)
  s.bake(chest)
  var hip=Vector3(.13*k,.56,0)
  var knee=Vector3(.16*k,.538,.48)
  s.coat_segment(hip,knee,.205,"343533")
  s.coat_segment(knee,Vector3(.17*k,.112,.38),.167,"343533")
  s.soft(Vector3(.17*k,.111,.41),Vector3(.17,.21,.33),.061,"392e26",8)
  s.bake(self)

func animate(dt):
 elapsed+=dt
 var alert=g.tunnel>0.
 var speaking=g.info.text.begins_with("Санька") and g.timer>1.3
 var breath=sin(elapsed*1.82)
 var f=1.-exp(-dt*5.)
 var look=-.86 if alert and g.tunnel>29 else .92 if alert else .21 if g.seated else .53
 var nod=-.32 if alert else .04 if g.tea else .21
 head.rotation.y=lerpf(head.rotation.y,look+.032*sin(elapsed*.9),f)
 head.rotation.x=lerpf(head.rotation.x,nod+.018*breath+(.033*sin(elapsed*7.) if speaking else 0.),f)
 head.rotation.z=lerpf(head.rotation.z,(-.045 if alert else .22)+.024*breath,f)
 chest.rotation.x=lerpf(chest.rotation.x,(-.079 if alert else .012)+.005*breath,f)
 hand.rotation.x=lerpf(hand.rotation.x,-.44 if alert else -.14 if speaking else .02,f)
 skin.set_shader_parameter("speech",abs(sin(elapsed*12.)*cos(elapsed*5.)) if speaking else 0.)
 skin.set_shader_parameter("blink",1.-smoothstep(.015,.104,abs(fmod(elapsed,4.27)-2.82)))
