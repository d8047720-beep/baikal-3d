extends Control

# Diegetic beds, short transients and directional sounds have separate voices.
var w
var g
var bed
var impact
var pulse
var knock
var flash
var fx=[]
var clock=0.
var next=11.
var flick=0.
var beat=0.
var flare=0.
var wound=0.
var hit=0.
var fatal=false
var danger=0.
var close_sound=0.
var rng=RandomNumberGenerator.new()
var dip_lamps:Dictionary={}
var speech_duck=0.
const EFFECTS=&"DT Effects"

func setup(owner_watch):
 bed=AudioStreamPlayer.new()
 impact=AudioStreamPlayer.new()
 pulse=AudioStreamPlayer.new()
 knock=AudioStreamPlayer3D.new()
 flash=OmniLight3D.new()
 w=owner_watch
 g=w.game
 size=Vector2(1440,810)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for stream in [bed,impact,pulse]:add_child(stream)
 g.add_child(knock)
 if AudioServer.get_bus_index(EFFECTS)>=0:
  for stream in [bed,impact,pulse,knock]:stream.bus=EFFECTS
 knock.max_distance=18
 knock.unit_size=3.
 g.cam.add_child(flash)
 flash.position=Vector3(.1,-.08,-.85)
 flash.light_color=Color("ffb473")
 flash.omni_range=4.4
 flash.light_energy=0.
 rng.seed=7204
 if DisplayServer.get_name()=="headless":return
 for kind in 4:fx.append(synthesize(kind))
 bed.stream=synthesize(4)
 bed.volume_db=-50.
 bed.play()
 pulse.stream=fx[3]

func synthesize(kind):
 var wav=AudioStreamWAV.new()
 var rate=16000
 var span=[.33,.53,.85,.67,8.][kind]
 var samples=int(rate*span)
 var data=PackedByteArray()
 data.resize(samples*2)
 var hiss=0.
 var rumble=0.
 for i in samples:
  var t=float(i)/rate
  var air=rng.randf_range(-1.,1.)
  hiss=lerpf(hiss,air,.31)
  rumble=lerpf(rumble,air,.035)
  var a=0.
  if kind==4:
   # Detuned bowed metal, brake squeal and the subharmonic of the wheels.
   var swell=.5-.5*cos(TAU*t/8.)
   a=.17*sin(TAU*48*t)+.18*sin(TAU*48.25*t)+rumble*.51
   a+=swell*(.125*sin(TAU*96.625*t+sin(TAU*t*.5))+.04*sin(TAU*291.25*t)+.022*sin(TAU*677.*t))
   a*=smoothstep(0.,.04,minf(t,span-t))
  elif kind==3:
   for lag in [0.,.174]:
    var x=t-lag
    if x>=0:a+=sin(x*TAU*(74.-34.*minf(.32,x)))*exp(-x*19.)*(.92 if lag==0 else .63)
  elif kind==0:
   a=sin(PI*t/span)*(.59*rumble+.25*hiss)+.51*exp(-absf(t-.145)*56.)*sin(t*680)
  else:
   var speed=1. if kind==1 else .68
   a=.65*air*exp(-t*47.)+.51*sin(t*TAU*speed*(133.-66.*minf(t,.25)))*exp(-t*16.)
   for echo in [0.,.062,.137,.24]:
    var x=t-echo
    if x>=0:a+=(.83*hiss+.55*rumble+.11*sin(822*t))*exp(-x*speed*18.)*exp(-echo*9.)
  data.encode_s16(i*2,int(clampf(a,-1.,1.)*28000))
 wav.mix_rate=rate
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.data=data
 if kind==4:
  wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
  wav.loop_end=samples
 return wav

func report(kind):
 if kind:flare=.105
 if fx.is_empty():return
 impact.stream=fx[kind]
 impact.volume_db=g.vol+4.
 impact.pitch_scale=randf_range(.94,1.05)
 impact.play()

func response(kill):
 hit=.22
 fatal=kill

func nearby(id,where,gain,pitch):
 if DisplayServer.get_name()=="headless" or g.vol< -50:return
 knock.global_position=where
 knock.stream=g.voice.clip(id).duplicate()
 knock.stream.loop=false
 knock.volume_db=g.vol+gain
 knock.pitch_scale=pitch
 knock.play()

func release_lamp_dip()->void:
 for light in dip_lamps:
  if is_instance_valid(light) and is_equal_approx(light.light_energy,dip_lamps[light]):
   light.light_energy=light.get_meta("watts",.7)
 dip_lamps.clear()

func tick(dt):
 clock+=dt
 var suspended=not g.running
 var mute=g.vol< -50
 for stream in [bed,impact,pulse,knock]:stream.stream_paused=suspended or mute
 visible=not suspended and w.console.mode==""
 if suspended:
  flash.light_energy=0
  release_lamp_dip()
  return
 var high=w.wave.busy() or not w.threats.is_empty() or w.outside() or w.warning
 var focus=not w.jobs.is_empty() or w.console.mode!=""
 danger=move_toward(danger,1. if high else .59 if focus else .13,dt*.63)
 bed.volume_db=g.vol-12.+danger*9.+2.5*sin(clock*.56)
 var speech:bool=g.voice.speaking()
 speech_duck=move_toward(speech_duck,1. if speech else 0.,dt*(9. if speech else 1.7))
 bed.volume_db-=speech_duck*8.
 if w.wave.busy() or w.wave.recovery>0:bed.volume_db=-80
 bed.pitch_scale=.88+danger*.18
 flare=maxf(0.,flare-dt)
 wound=maxf(0.,wound-dt)
 hit=maxf(0.,hit-dt)
 var steady:bool=w.wave.low_flash
 flash.light_energy=0. if steady else pow(flare/.105,2.)*5.2
 beat-=dt
 if beat<=0 and w.wave.recovery<=0 and (high or focus or w.health<40):
  beat=.43 if w.health<40 else 1.1-.55*danger
  pulse.pitch_scale=.89+danger*.43
  pulse.volume_db=g.vol-10.+danger*9.-speech_duck*7.
  if pulse.stream:pulse.play()
 close_sound-=dt
 next-=dt
 if next<=0 and not w.outside() and not high:
  if speech:
   next=1.75
  else:
   next=randf_range(12.,24.)
   var p=g.player.position+Vector3(randf_range(-2.,2.),1.8,randf_range(-6.,6.))
   nearby(["slam","step","relay","vent","gatewind"].pick_random(),p,-5.,randf_range(.61,.91))
   if not steady and randf()<.58:flick=.74
 if steady:flick=0.
 elif w.warning and flick<=0 and w.next_intrusion<4.2 and w.next_intrusion>4.:flick=.65
 release_lamp_dip()
 if flick>0:
  flick=maxf(0.,flick-dt)
  var room:Node3D=g.loaded.get(g.car)
  if is_instance_valid(room):
   for light in room.get_children():
    if light is OmniLight3D and light.get_meta("mode","")=="grid":
     var lowered:float=light.get_meta("watts",.7)*(.29 if flick>.05 and sin(flick*22.)>.18 else 1.)
     light.light_energy=lowered
     dip_lamps[light]=lowered
 if hit>0 or wound>0 or flare>0 or high or dirty:
  dirty=hit>0 or wound>0 or flare>0 or high
  queue_redraw()

var dirty=false
func _draw():
 if wound>0.:
  for i in 16:
   var f=float(i)/16.
   draw_rect(Rect2(i*7,i*4,1440-14*i,810-8*i),Color(.66,.09,.04,(1.-f)*wound*.48),false,8.)
 if hit>0 and g.ui_on:
  var c=Color("ff945e" if fatal else "fff4c9")
  c.a=minf(1.,hit*9.)
  for x in [-1,1]:
   for y in [-1,1]:
    var v=Vector2(x,y)
    draw_line(Vector2(720,405)+v*7,Vector2(720,405)+v*(15+hit*21),c,3,true)

func _exit_tree():
 silence()

func silence():
 release_lamp_dip()
 for stream in [bed,impact,pulse,knock]:
  if is_instance_valid(stream):
   stream.stop()
   stream.stream=null
