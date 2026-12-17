extends RefCounted
# Seconds of unpaused play. Twelve minutes per full day.
const DAY=720.
const HOURS=[7.75,12.25,17.1,23.]
const FRONT=[.045,.43,.98,.59,.14,.8,.25]
var elapsed=0.
var hour=16.1
var light=.5
var amber=0.
var storm=.45
var wind=0.
var drift=0.
var tint=Color.WHITE
var sky_color=Color.WHITE
var snow_time=0.
var scenery_time=0.
var interval=0.
var game
var flakes=[]
var next_time=2
var next_front=-1
var sample=-1.
var inside_energy=.4

func start(train):
 game=train
 for side in [-1,1]:
  var snow=CPUParticles3D.new()
  snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
  snow.emission_box_extents=Vector3(1.1,2.4,11.)
  snow.amount=1050
  snow.lifetime=1.44
  snow.preprocess=1.3
  snow.position=Vector3(4.53*side,2.,0)
  snow.direction=Vector3(0,-.17,1)
  snow.spread=1.5
  snow.gravity=Vector3(0,-.76,0)
  snow.initial_velocity_min=10.
  snow.initial_velocity_max=13.
  snow.mesh=BoxMesh.new()
  snow.mesh.size=Vector3(.013,.016,.034)
  snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  snow.material_override=mat
  game.add_child(snow)
  flakes.append(snow)
 sample_light()

func sample_light():
 hour=fposmod(16.1+elapsed*24./DAY,24.)
 var height=cos((hour-12.5)*TAU/24.)
 light=smoothstep(-.25,.48,height)
 amber=exp(-pow((height-.15)*4.7,2.))
 var t=elapsed/57.+1.
 var index=floori(t)%FRONT.size()
 var forecast=lerpf(FRONT[index],FRONT[(index+1)%FRONT.size()],smoothstep(.15,.96,fposmod(t,1.)))
 storm=sample if sample>=0. else forecast
 wind=(.16+.84*storm)*(.86+.14*sin(elapsed*.87)+.09*sin(elapsed*2.7))
 tint=Color("89a6dc").lerp(Color("d4e5f7"),light).lerp(Color("ffb581"),amber*.72)
 sky_color=Color("172437").lerp(Color("849dbb"),light).lerp(Color("dd8e72"),amber*.63)
 inside_energy=.24+.146*light-.037*storm

func label():
 var minutes=floori(hour*60.)
 var condition="Метель" if storm>.74 else "Снег" if storm>.23 else "Ясно"
 return "%02d:%02d   ·   %s"%[int(minutes/60.0),minutes%60,condition]

func shortcut(e):
 if not e is InputEventKey or not e.pressed or e.echo or not game.running:return false
 if game.chapter.writing or game.intro or game.chapter.mode not in ["","walk"]:return false
 if game.chapter.mode=="walk" and (game.chapter.platform.paused or game.chapter.platform.slip.visible):return false
 match e.physical_keycode:
  KEY_F6:
   next_time=(next_time+1)%4
   elapsed+=fposmod(HOURS[next_time]-hour,24.)*DAY/24.
  KEY_F7:
   next_front=(next_front+1)%4
   sample=[.025,.48,.99,-1.][next_front]
  _:return false
 sample_light()
 interval=0.
 game.announce(label()+("   •   Автопогода" if sample<0 else "")+"      F6   время     F7   погода",3.)
 return true

func tick(dt):
 if game.watch.sortie!=null or game.watch.station.p!=null:return
 var story=game.chapter
 var platform=story.platform if story.mode=="walk" else null
 var gate=story.escape_view if story.mode=="gate" else null
 var intro=game.intro
 var outside=game.yard and game.yard.active
 if not game.running or intro and intro.pause or platform and platform.paused or gate and gate.paused:return
 if not intro or intro.mode in ["run","visit"]:elapsed+=dt
 snow_time+=dt
 if not story.stopped:scenery_time+=dt*game.watch.station.speed
 drift+=dt*(.003+.015*wind)
 interval-=dt
 for snow in flakes:
  snow.visible=not outside and not gate and game.tunnel<=0. and game.car!=0
  snow.position.z=game.player.position.z
 if interval>0.:return
 interval=.08
 sample_light()
 if outside:
  var yard=game.yard
  var env=platform.camera.environment if platform else intro.eye.environment if intro else yard.view.environment
  if env.sky:
   var sky=env.sky.sky_material
   sky.set_shader_parameter("daylight",light)
   sky.set_shader_parameter("dusk",amber)
   sky.set_shader_parameter("storm",storm)
   sky.set_shader_parameter("drift",drift)
   sky.set_shader_parameter("orbit",TAU*(hour-6.5)/24.)
  var sun=yard.sun
  var elevation=sin(TAU*(hour-6.5)/24.)
  sun.rotation_degrees=Vector3(-10.-42.*absf(elevation),90.-(hour-6.5)*15.,0)
  sun.light_color=Color("95b9fd").lerp(Color("fff3db"),light).lerp(Color("ffad70"),amber)
  sun.light_energy=(.21+.81*light)*(1.-.73*storm)*(1.-.32*amber)
  if platform:
   platform.spindrift.visible=storm>.49
   platform.spindrift.speed_scale=maxf(.15,wind)
   platform.spindrift.scale_amount_max=1.53*smoothstep(.48,.97,storm)
   platform.spindrift.scale_amount_min=.18*storm
  env.fog_light_color=sky_color.lerp(Color("5f7389"),storm*.5)
  var density=(.006 if not intro else .011)+.022*storm*storm
  if platform:density*=lerpf(.08,1.,smoothstep(-2.,1.,platform.walker.position.z))
  env.fog_density=density
  env.fog_sky_affect=.14+.26*storm
  env.fog_light_energy=.56+.25*light
  if not platform:
   env.ambient_light_color=tint
   env.ambient_light_energy=.34+.43*light
  var field=platform.weather if platform else yard.flakes
  field.scale_amount_min=(.35 if platform else .005)*storm
  field.scale_amount_max=(1.74 if platform else .03)*storm
  field.gravity=Vector3(wind*(2.2 if platform else 2.8),-.73,.08)
  field.direction=Vector3(wind*1.52,-1.,.08)
  field.initial_velocity_max=1.2+wind*2.7
  field.visible=storm>.07
 elif gate:
  gate.camera.environment.fog_light_color=sky_color
  gate.camera.environment.background_color=sky_color
  gate.camera.environment.fog_density=.014+.018*storm
  gate.camera.environment.ambient_light_energy=.24+.34*light
 else:
  var env=game.cam.environment
  var in_tunnel=game.tunnel>0.
  env.background_color=Color("060b10") if in_tunnel or not game.power else sky_color
  var emergency=game.watch.wave.intensity
  env.ambient_light_energy=(inside_energy if game.power else .062)*(1.-.53*emergency)
  env.ambient_light_color=Color("afc3da").lerp(tint,.41)
  for snow in flakes:
   snow.emitting=storm>.07
   snow.material_override.albedo_color=tint*(.42+.58*light)
   snow.scale_amount_max=1.5*storm
   snow.scale_amount_min=.5*storm
   snow.direction=Vector3(0,-1.,.04) if story.stopped else Vector3(0,-.17,1.)
   snow.initial_velocity_min=.85 if story.stopped else 10.
   snow.initial_velocity_max=1.8 if story.stopped else 13.
   snow.gravity=Vector3(0,-.7-wind*1.4,0)
   snow.speed_scale=.4 if story.stopped else .8+wind*.54
  for room in game.loaded.values():
   if room.has_meta("glass"):
    var glass=room.get_meta("glass")
    glass.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b)*(.22+.89*light)*(1.-.66*emergency))
    glass.set_shader_parameter("snowfall",storm)
    glass.set_shader_parameter("travel",scenery_time)
    glass.set_shader_parameter("weather_time",snow_time)
   for lamp in room.get_children():
    if lamp.get_meta("mode","")=="sky":
     lamp.light_color=tint
     lamp.light_energy=lamp.get_meta("watts",.5)*(.24+.95*light)*(1.-.38*storm)*(1.-.72*emergency)
