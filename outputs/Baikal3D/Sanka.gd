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
 head.scale=Vector3.ONE*1.12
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
 if(is_face){
  float side=1.-smoothstep(.04,.087,p.z);
  c=mix(c,vec3(.052,.026,.017),side);
 }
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

static var anatomy=[]
func anatomical_mesh(part,mirror=false):
 if anatomy.is_empty():
  anatomy=JSON.parse_string(FileAccess.get_file_as_string("res://anatomy.json"))
 var points=PackedVector3Array()
 var idx=PackedInt32Array(anatomy[part][1])
 for v in anatomy[part][0]:
  var pos=Vector3(-v[0] if mirror else v[0],v[1],v[2])
  if part==1:
   pos.x*=1.-.39*smoothstep(.071,.192,pos.z)
   pos.y+=.014*smoothstep(.086,.181,pos.z)
  else:
   pos.x*=1.-.063*smoothstep(.035,.106,-pos.y)
   pos.y*=1.044
  points.append(pos)
 var normals=PackedVector3Array()
 normals.resize(points.size())
 for i in range(0,idx.size(),3):
  if mirror:
   var swap=idx[i]
   idx[i]=idx[i+1]
   idx[i+1]=swap
  var a=idx[i]
  var b=idx[i+1]
  var c=idx[i+2]
  var n=(points[c]-points[a]).cross(points[b]-points[a])
  normals[a]+=n
  normals[b]+=n
  normals[c]+=n
 for i in normals.size():normals[i]=normals[i].normalized()
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=points
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_INDEX]=idx
 var obj=ArrayMesh.new()
 obj.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 return obj

func fingers(parent,k,burn=false):
 var glove=MeshInstance3D.new()
 glove.mesh=anatomical_mesh(1,k>0)
 var m=StandardMaterial3D.new()
 m.albedo_color=Color("2a2523" if burn else "56382e")
 m.roughness=.74
 m.metallic_specular=.23
 glove.material_override=m
 parent.add_child(glove)

func sculpt(infected=false):
 var face=anatomical_mesh(0)
 if infected:
  skin=surface(head,face,func(p):return Vector2(773,261)+Vector2(p.x*336,-p.y*350).rotated(-.09),1.85,true)
 else:
  skin=surface(head,face,func(p):return Vector2(496,341)+Vector2(p.x*954,-p.y*905).rotated(-.34),1.1,true)
 for k in [-1,1]:
  var eye=Vector3(k*.035,-.001,.0925)
  s.egg(eye,Vector3(.027,.024,.026),"594338" if not infected else "706356",9)
  s.egg(eye+Z*.012+X*.001,Vector3(.014,.014,.004),"30251e",5)
  s.egg(eye+Z*.014+X*.001,Vector3(.006,.006,.003),"100f0e",5)
  s.egg(eye+Z*.016+Y*.002-X*.001,Vector3.ONE*.0016,"b9bdbe",9)
 s.egg(Vector3(0,.044,-.041),Vector3(.186,.186,.158),"231c19")
 s.bake(head)
 # Tapered locks follow the crown and curl away from the brow.
 var rng=RandomNumberGenerator.new()
 rng.seed=918 if infected else 413
 var locks=SurfaceTool.new()
 locks.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=0
 for i in 168:
  var angle=rng.randf_range(-PI,PI)
  var fall=.043+.062*(1.-maxf(0,cos(angle)))+rng.randf_range(-.017,.017)
  var sweep=.33*sin(angle*4.)+.18
  var width=rng.randf_range(.005,.014)
  var shade=Color("453125").srgb_to_linear()*rng.randf_range(.42,1.52)
  shade.a=1.
  for j in 17:
   var t=j/16.
   var a=angle+sweep*t+.065*sin(t*8.+angle*4.)
   var h=.14-.07*t-fall*t*t
   var r=sin(minf(1.,t*1.58)*PI*.5)*(.099+.008*sin(angle*16.+t*9)+.005*cos(t*12.))
   var pos=Vector3(sin(a)*r,h,cos(a)*r*1.24-.008)
   for q in 5:
    var n=Vector3(cos(a),0,-sin(a))*cos(q*TAU/5)+Vector3(sin(a),0,cos(a))*sin(q*TAU/5)
    locks.set_color(shade)
    locks.set_normal(n)
    locks.add_vertex(pos+n*width*(1.-pow(t,3.)))
    if j>0:
     var l=count+q
     var r2=count+(q+1)%5
     for id in [l-5,l,r2,r2,r2-5,l-5]:locks.add_index(id)
   count+=5
 var curls=MeshInstance3D.new()
 curls.mesh=locks.commit()
 var hair=StandardMaterial3D.new()
 hair.vertex_color_use_as_albedo=true
 hair.cull_mode=BaseMaterial3D.CULL_DISABLED
 hair.roughness=.83
 hair.metallic_specular=.12
 curls.material_override=hair
 head.add_child(curls)
 if infected:return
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
  var shoulder=Vector3(.185*k,.468,.096)
  var elbow=Vector3(.28*k,.339,.395)
  var wrist=Vector3(.154*k,.304,.733 if k<0 else .573)
  var sleeve=s.grid(48,60,func(u,v):
   var a=TAU*u
   var center=shoulder.lerp(elbow,v*2) if v<.5 else elbow.lerp(wrist,2*v-1)
   var dir=(elbow-shoulder).lerp(wrist-elbow,smoothstep(.29,.72,v)).normalized()
   var right=Y.cross(dir).normalized()
   var r=(.122-.045*v+.005*sin(41*v+sin(3*a)*1.6)+.002*sin(8*a+20*v))*smoothstep(-.15,.105,v)
   return center+(right*cos(a)+dir.cross(right)*sin(a))*r)
  surface(chest,sleeve,func(p):return Vector2(404 if k<0 else 741,402)+Vector2((p.x-.226*k)*396,(p.z-.12)*444),1.72)
  var cuff=s.grid(120,12,func(u,v):
   var a=TAU*u
   var r=.081-.045*v+.002*cos(a*38.)
   return wrist+Vector3(r*cos(a)-.018*k*v,r*sin(a)*.83+.003,-.089+.154*v))
  surface(chest,cuff,func(p):return Vector2(615+(p.x-wrist.x)*260,684+(p.z-wrist.z)*310),1.85)
  s.pipe(wrist+Vector3(-.018*k,.003,.059),Vector3(.079,.012,.079),"2b201a",5,X*PI*.5)
  s.ring(wrist+Vector3(-.018*k,.003,.065),.036,.01,"423531",5,X*PI*.5)
  s.bake(chest)
  var palm=Node3D.new()
  chest.add_child(palm)
  palm.position=wrist+Vector3(-.018*k,.008,.075)
  palm.rotation.y=-.67*k if k<0 else -.84*k
  palm.rotation.x=.021
  if k<0:hand=palm
  fingers(palm,k)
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
 head.rotation.z=lerpf(head.rotation.z,(-.045 if alert else .16)+.024*breath,f)
 chest.rotation.x=lerpf(chest.rotation.x,(-.038 if alert else .012)+.005*breath,f)
 hand.rotation.x=lerpf(hand.rotation.x,-.095 if alert else -.015 if speaking else .036,f)
 skin.set_shader_parameter("speech",abs(sin(elapsed*12.)*cos(elapsed*5.)) if speaking else 0.)
 skin.set_shader_parameter("blink",1.-smoothstep(.015,.104,abs(fmod(elapsed,4.27)-2.82)))
