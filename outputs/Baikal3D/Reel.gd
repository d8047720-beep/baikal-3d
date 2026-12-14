extends RefCounted

# A session survives returning to the title via reload_current_scene.
const DEFAULTS=[0,1,3,7,9]
const PATH="user://title-reel.cfg"
const NAMES=["Последний рейс","Корона","Две ложки","Эвакуация","За стеклом","Бронепоезд","Чужая частота","Тихий лес","Ночная смена","На крыше","Броня","Пепел","Разлом","Остывший чай","На перроне","Стая","Лихорадка","Слепой свет","Город в огне","Хвост состава"]
# Frame of reference, camera, focus, vertical FOV, roll.
const SHOTS=[
 ["yard",Vector3(5.2,1.08,6.1),Vector3(-1.85,2.38,-1.7),48.,-.045],
 ["yard",Vector3(7.5,2.87,-19.),Vector3(5.44,4.27,-22.),32.,.09],
 ["car",Vector3(-1.42,1.23,1.991),Vector3(-2.31,1.205,.744),35.,-.032],
 ["city",Vector3(4.,1.43,19.7),Vector3(3.1,2.53,1.6),59.,.046],
 ["glass",Vector3.ZERO,Vector3.ZERO,36.,0.],
 ["yard",Vector3(-13.,1.,-11.),Vector3(0,2.84,-5.),40.,.0],
 ["car",Vector3(-.22,1.38,13.34),Vector3(1.,1.18,13.15),41.,.102],
 ["yard",Vector3(11.,1.76,-46.),Vector3(16.,2.1,-58.),38.,-.025],
 ["car",Vector3(.0,1.27,6.03),Vector3(.0,1.26,-6.8),68.,0.],
 ["yard",Vector3(5.1,3.39,-7.),Vector3(-2.42,6.98,-15.49),50.,.08],
 ["yard",Vector3(5.2,1.18,1.71),Vector3(2.6,2.67,-1.98),49.,-.14],
 ["yard",Vector3(7.2,1.,-26.),Vector3(6.26,2.09,-30.),51.,-.04],
 ["yard",Vector3(7.,21.,9.),Vector3(-1.,0.,-17.),53.,.31],
 ["car",Vector3(-1.331,1.18,1.75),Vector3(-2.029,.926,1.526),41.,-.062],
 ["city",Vector3(3.36,1.64,-6.3),Vector3(6.43,1.89,-18.),58.,.034],
 ["yard",Vector3(6.69,1.44,-24.),Vector3(4.08,2.37,-33.),43.,0.],
 ["glass",Vector3.ZERO,Vector3.ZERO,19.,0.],
 ["yard",Vector3(0.,2.24,5.75),Vector3(0.,2.93,0.),55.,0.],
 ["city",Vector3(5.,12.45,25.9),Vector3(12.3,4.4,-5.7),45.,-.052],
 ["city",Vector3(3.1,1.65,6.86),Vector3(-.67,2.2,-1.),51.,.08]]
var host
var index=-1
var chosen=[]
var current=-1
var view=Camera3D.new()
var light=OmniLight3D.new()
var figures=[]
var pool=[]
var tick=0.
var frame
var g

func setup(intro):
 host=intro
 g=host.game
 host.add_child(view)
 view.near=.023
 view.far=270.
 view.add_child(light)
 light.position=Vector3(.3,.4,-.54)
 var config=ConfigFile.new()
 if config.load(PATH)==OK and config.get_value("reel","version",0)==2:
  for id in config.get_value("reel","ids",[]):
   if id is int and id>=0 and id<20 and id not in chosen:chosen.append(id)
 if chosen.size()!=5:
  chosen=DEFAULTS.duplicate()
  config.clear()
 var previous=config.get_value("reel","last",-1)
 if Engine.has_meta("death_train_theme") and Engine.get_meta("death_train_theme") in chosen:
  current=Engine.get_meta("death_train_theme")
 else:
  current=chosen[(chosen.find(previous)+1)%5]
  save(chosen,current)

func save(ids,active):
 if ids.size()!=5 or active not in ids:return false
 var config=ConfigFile.new()
 config.set_value("reel","version",2)
 config.set_value("reel","ids",ids)
 config.set_value("reel","last",active)
 if config.save(PATH)!=OK:return false
 current=active
 chosen=ids.duplicate()
 Engine.set_meta("death_train_theme",current)
 return true

func release_cast():
 for actor in pool:
  for mesh in actor.find_children("*","MeshInstance3D",true,false):
   mesh.mesh=null
  actor.queue_free()
 pool.clear()
 figures.clear()

func clear():
 for actor in figures:actor.hide()
 figures.clear()
 for actor in host.crowd:actor.hide()
 for prop in host.background_trees:prop.hide()
 light.hide()
 host.compartment.noise.stop()
 host.compartment.hide()
 host.menu.vignette.set_shader_parameter("blackout",0.)

func giant(kind,p,heading,anim):
 var a=null
 for item in pool:
  if item.variant==kind and not item.visible:
   a=item
   break
 if not a:
  a=preload("res://Giant.gd").new()
  a.build(host.yard,kind)
  pool.append(a)

 a.show()
 a.global_position=host.yard.to_global(p)
 a.rotation.y=heading
 a.player.play(anim)
 a.player.advance(.4)
 figures.append(a)

func display(id):
 clear()
 index=id
 tick=0.
 var shot=SHOTS[id] if id>=0 else SHOTS[4]
 var loc=shot[0]
 host.menu.arrange(id)
 host.yard.sun.hide()
 if loc=="glass":
  host.compartment.show()
  host.compartment.camera.fov=shot[3]
  host.compartment.camera.make_current()
  return
 frame=g if loc=="car" else host if loc=="city" else host.yard
 if loc=="yard":
  for p in host.background_trees:p.show()
 view.environment=(g.cam.environment if loc=="car" else host.yard.view.environment).duplicate()
 var env=view.environment
 if loc!="car":
  env.ambient_light_energy=.39 if id!=7 else .55
  env.fog_density=.024 if id not in [7,12,18] else .011
  if id==12:env.fog_density=.004
  env.fog_light_color=Color("4e6378")
  env.fog_sky_affect=.76
 view.fov=shot[3]
 light.show()
 light.omni_range=3. if loc=="car" else 12.
 light.light_color=Color("ff341e" if id in [1,8,10,14,19] else "ffb570" if id in [2,6,13] else "88c6f6")
 if id==1:giant(0,Vector3(6.05,-.08,-22.),.28,"Breathe")
 if id==7:giant(1,Vector3(20.,-.08,-58.),-.42,"Breathe")
 if id==9:giant(0,Vector3(.19,4.43,-15.48),.39,"Breathe")
 if id==11:giant(1,Vector3(5.26,-.08,-30.),.49,"Breathe")
 if id==15:
  giant(0,Vector3(6.32,-.08,-33.),.14,"Breathe")
  giant(1,Vector3(9.25,-.08,-35.),-.14,"Breathe")
  giant(1,Vector3(4.12,-.08,-37.),.37,"Breathe")
 view.make_current()
 animate(0.,Vector2.ZERO)

func animate(dt,cursor):
 tick+=dt
 if index in [-1,4,16]:
  host.compartment.animate(tick,dt,cursor)
  if index==16:host.compartment.camera.rotation.y-=.119
  return
 var shot=SHOTS[index]
 var amount=1. if g.ride.enabled else 0.
 var sway=Vector3(.043*sin(tick*.53)+.044*cursor.x,.017*cos(tick*1.1)-cursor.y*.021,.047*sin(tick*.37))*amount
 view.global_position=frame.to_global(shot[1]+sway)
 view.look_at(frame.to_global(shot[2]),Vector3.UP)
 view.rotation.z+=shot[4]
 light.light_energy=(.18 if frame==g else 1.28)*(.93+.08*sin(tick*3.1)+.09*sin(tick*7.7))
 if index in [8,10,14,19]:light.light_energy*=1.-.91*smoothstep(.72,.86,sin(tick*2.7))
 for a in figures:a.player.advance(dt)
 if index==14:
  var runner=host.crowd[8]
  runner.show()
  runner.move_runner(dt,Vector3(4.64,0.,-11.65+.24*cos(tick)),Vector3.BACK,shot[1])
 if index==3:
  var age=host.age
  host.age=fposmod(tick,9.)
  host.walkers(dt)
  host.age=age
  host.menu.vignette.set_shader_parameter("blackout",smoothstep(4.,4.5,absf(fposmod(tick,9.)-4.5)))
