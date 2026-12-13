extends Node3D
# Both close-ups share the actual compartment, lights and materials.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BLACK="171c20"
const PAINT="384c49"
const EDGE="70817b"
const BRASS="baa16b"
const PAPER="e1ce9b"
var game
var car
var camera
var needle
var knob
var lamps=[]
var gauge
var visitor
var louvre=[]
var blue
var material={}
var cylinder

func make(g,n):
 game=g
 car=self
 g.root.add_child(self)
 name="Receiver" if n==14 else "Checkpoint"
 camera=Camera3D.new()
 add_child(camera)
 camera.environment=g.cam.environment
 camera.near=.023
 camera.fov=39.
 if n==14:radio()
 else:checkpoint()

func mat(color):
 if material.has(color):return material[color]
 var m=StandardMaterial3D.new()
 var glow=color.begins_with("+")
 m.albedo_color=Color(color.trim_prefix("+"))
 m.roughness=.69
 if glow:
  m.emission_enabled=true
  m.emission=m.albedo_color
  m.emission_energy_multiplier=1.28
 elif color in [BRASS,BLACK,EDGE]:
  m.metallic=.55
  m.roughness=.42
 material[color]=m
 return m

func piece(p,d,c,k=0,r=Vector3.ZERO,host=null):
 var o=game.mesh(self if host==null else host,p,d,mat(c),k)
 o.rotation=r
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return o

func label(t,p,size,c=PAPER,angle=0.):
 var o=Label3D.new()
 o.text=t
 o.font_size=80
 o.pixel_size=size/80.
 o.modulate=Color(c)
 o.outline_size=0
 o.position=p
 o.rotation.z=angle
 o.visibility_range_end=16.
 add_child(o)
 return o

func disk(p,d,h,c):
 if not cylinder:
  cylinder=game.proto[1].duplicate()
  cylinder.radial_segments=40
 var o=piece(p,Vector3(d,h,d),c,1,X*PI*.5)
 o.mesh=cylinder
 return o

func light(p,c,energy,r):
 var lamp=OmniLight3D.new()
 lamp.position=p
 lamp.light_color=Color(c)
 lamp.light_energy=energy
 lamp.omni_range=r
 add_child(lamp)
 return lamp

func dial(p,d):
 disk(p,d*1.17,.019,BRASS)
 disk(p+Z*.013,d*1.09,.025,EDGE)
 disk(p+Z*.036,d,.054,BLACK)
 disk(p+Z*.067,d*.68,.016,"373634")
 for j in 28:
  var a=TAU*j/28.
  piece(p+Z*.038+Vector3(sin(a),cos(a),0)*d*.492,Vector3(.007,.007,.046),"41433f",0,-Z*a)
 return piece(p+Z*.08,Vector3(.006,d*.84,.006),PAPER)

func radio():
 position=Vector3(1.05,1.19,-4.5)
 rotation.y=-PI*.5
 camera.position=Vector3(0,.017,1.54)
 camera.rotation.x=-.028
 game.solid(Vector3(0,-.294,0),Vector3(1.28,1.8,.89),"receiver",self)
 piece(Vector3(0,-.368,0),Vector3(1.33,.102,.94),"6c4633")
 for i in [-1,1]:
  piece(Vector3(.534*i,-.782,0),Vector3(.087,.82,.69),PAINT)
  piece(Vector3(.54*i,0,0),Vector3(.048,.68,.432),"553929")
  for y in [-.29,.29]:
   piece(Vector3(.539*i,y,.22),Vector3(.069,.076,.022),BRASS)
   disk(Vector3(.539*i,y,.234),.021,.009,BLACK)
 piece(Vector3.ZERO,Vector3(1.064,.647,.406),BLACK)
 piece(Z*.205,Vector3(1.028,.617,.032),PAINT)
 for y in [-.28,.28]:
  piece(Vector3(0,y,.226),Vector3(.979,.007,.008),BRASS)
 for x in [-.481,-.127,.473]:
  for y in [-.252,.251]:
   var p=Vector3(x,y,.228)
   disk(p,.018,.009,EDGE)
   piece(p+Z*.005,Vector3(.016,.002,.003),BLACK,0,Z*.6)
 var speaker=Vector3(-.311,.038,.227)
 piece(speaker,Vector3(.299,.382,.018),BLACK)
 for j in 31:
  piece(speaker+Vector3(0,.177-j*.0118,.011),Vector3(.278,.003,.006),"5d5547")
 for j in 10:piece(speaker+Vector3(j*.029-.131,0,.014),Vector3(.009,.354,.009),EDGE)
 label("Б А Й К А Л    /    14",Vector3(-.31,-.207,.229),.032)
 var scale_panel=Vector3(.16,.131,.229)
 piece(scale_panel,Vector3(.569,.18,.024),BRASS)
 piece(scale_panel+Z*.015,Vector3(.553,.165,.016),BLACK)
 piece(scale_panel+Z*.024,Vector3(.527,.129,.004),"+cd964e")
 for i in 51:
  var x=-.089+.01*i
  piece(Vector3(x,.159,.26),Vector3(.002,.021 if i%5 else .049,.005),BLACK)
  if i%5==0:label("%d"%(500+5*i),Vector3(x,.114,.262),.018,"1f2221")
 label("С Р Е Д Н И Е    В О Л Н Ы       /       к Г ц",Vector3(.16,.084,.262),.014,"443325")
 needle=piece(Vector3(0,.131,.265),Vector3(.004,.132,.007),"+ed3b17")
 knob=dial(Vector3(.34,-.126,.236),.174)
 dial(Vector3(-.039,-.14,.236),.102)
 label("НАСТРОЙКА",Vector3(.339,-.244,.231),.018)
 label("ГРОМКОСТЬ",Vector3(-.039,-.225,.231),.017)
 piece(Vector3(.136,-.092,.235),Vector3(.167,.112,.02),BLACK)
 piece(Vector3(.136,-.092,.247),Vector3(.15,.093,.003),"+bd8449")
 for i in 11:
  var a=-.72+i*.144
  piece(Vector3(.136+.088*sin(a),-.146+.088*cos(a),.253),Vector3(.003,.009,.003),BLACK,0,-Z*a)
 gauge=piece(Vector3(.136,-.114,.256),Vector3(.003,.079,.003),BLACK)
 for j in 2:
  var p=Vector3(.091+j*.09,-.192,.234)
  disk(p,.043,.018,BLACK)
  lamps.append(disk(p+Z*.012,.025,.02,"5e321d"))
  label("I" if j==0 else "II",p-Y*.039,.018)
 light(Vector3(.05,.46,.74),"ffca88",.38,1.63)
 light(Vector3(-.33,.03,.38),"ee8732",.047,.58)
 label("РАДИОУЗЕЛ    •    14",Vector3(0,.494,.021),.066)
 radio_pose(507.,0.,0)

func radio_pose(frequency,strength,heard):
 needle.position.x=-.089+.002*(frequency-500.)
 knob.rotation.z=-frequency*.085
 var a=lerpf(-.82,.82,strength)
 gauge.position=Vector3(.136+.04*sin(a),-.147+.04*cos(a),.259)
 gauge.rotation.z=-a
 for i in 2:lamps[i].material_override=mat("+80e5ad" if heard&(1<<i) else "512619")

func checkpoint():
 position=Vector3(1.19,0,-4.5)
 rotation.y=-PI*.5
 camera.position=Vector3(.065,1.317,1.563)
 camera.rotation.x=-.039
 game.solid(Vector3(0,1.205,.486),Vector3(3.21,2.4,.22),"intake",self)
 piece(Vector3(0,.428,.32),Vector3(3.1,.85,.58),PAINT)
 piece(Vector3(0,.855,.42),Vector3(3.15,.077,.69),"654431")
 piece(Vector3(0,.905,.69),Vector3(3.14,.042,.083),BRASS)
 piece(Vector3(0,.43,-.48),Vector3(1.35,.17,.48),"55342d")
 piece(Vector3(0,.79,-.749),Vector3(1.35,.68,.112),"563531")
 for side in [-1,1]:
  var x=.91*side-.105
  piece(Vector3(x,1.483,.432),Vector3(.132,1.28,.167),EDGE)
  for y in [1.01,1.34,1.72,1.98]:
   disk(Vector3(x,y,.52),.038,.017,BLACK)
  piece(Vector3(1.319*side,1.566,.373),Vector3(.717,1.627,.219),PAINT)
  for j in 11:piece(Vector3(1.324*side,1.42+j*.046,.501),Vector3(.411,.024,.038),BLACK)
  for z in [-2.167,-1.47,-.97]:
   piece(Vector3(side*1.41,1.24,z),Vector3(.167,2.42,.09),EDGE)
  for y in [.2,.635,2.17]:
   piece(Vector3(0,y,-2.36),Vector3(3.1,.057,.044),EDGE)
 piece(Vector3(0,1.28,-2.458),Vector3(3.15,2.56,.127),"293633")
 for j in 14:
  piece(Vector3(j*.232-1.48,1.26,-2.39),Vector3(.019,2.5,.034),EDGE)
 piece(Vector3(0,2.203,.435),Vector3(3.11,.439,.21),BLACK)
 label("ПРИЁМНЫЙ ПОСТ     /     30",Vector3(0,2.23,.55),.111)
 label("КАРЫМСКАЯ",Vector3(0,1.86,-2.321),.124)
 piece(Vector3(0,1.969,.283),Vector3(1.67,.063,.17),"+ffe0a6")
 for j in 8:
  var x=-.91+j*.213
  piece(Vector3(x,1.927,.496),Vector3(.175,.056,.031),BRASS if j%2 else BLACK)
 piece(Vector3(.369,1.41,.462),Vector3(.091,1.067,.095),PAINT)
 # Motorised slats close between interviews.
 for i in 12:
  var o=piece(Vector3(-.317,1.953,.399),Vector3(1.334,.096,.033),EDGE if i%2 else PAINT)
  o.visible=false
  louvre.append(o)
 piece(Vector3(-.307,.946,.413),Vector3(1.33,.094,.142),PAINT)
 for j in 15:
  piece(Vector3(-.567+.036*j,.954,.479),Vector3(.016,.065,.016),BLACK)
 label("30",Vector3(-.886,1.398,.533),.053)
 var intercom=Vector3(.233,1.08,.57)
 disk(intercom,.17,.062,PAINT)
 disk(intercom+Z*.034,.14,.012,BLACK)
 for j in 9:
  var y=(j-4)*.014
  piece(intercom+Vector3(0,y,.044),Vector3(2.*sqrt(.0045-y*y),.004,.006),EDGE)
 light(Vector3(-.386,1.823,.35),"ffcd9c",.53,1.74)
 light(Vector3(.836,1.55,-.89),"759fc4",.98,2.86)
 light(Vector3(.174,1.95,1.61),"f4d0a6",.38,2.41)
 blue=light(Vector3(-.61,1.43,.123),"88c9ff",0.,1.16)
 shutter(1.)

func shutter(fraction):
 for i in louvre.size():
  var t=clampf(fraction*12.-i,0.,1.)
  louvre[i].visible=t>0.
  louvre[i].position.y=1.979-.0915*(i+t)

func admit(id):
 if is_instance_valid(visitor):
  visitor.hide()
  visitor.queue_free()
 visitor=preload("res://Arrival.gd").new()
 visitor.arrive(self,id)
 shutter(0.)

func cold(dt,t,sick,talking):
 blue.light_energy=t*.72
 visitor.react(dt,t,sick,talking)
