extends RefCounted

# The same wheel pairs drive the audio loop and the suspension response.
const BEATS=[0.,.154,.401,.53]
const PERIOD=.8
var enabled=true
var time=0.
var sway=0.
var shock=0.
var rattle=0.
var tilt=0.
var speed=0.

func step(g,dt):
 time+=dt*g.amb.pitch_scale
 var phase=fposmod(time,PERIOD)
 if g.amb.playing:
  phase=fposmod(g.amb.get_playback_position()+AudioServer.get_time_since_last_mix()*g.amb.pitch_scale,PERIOD)
 shock=0.
 rattle=0.
 for beat in BEATS:
  var age=fposmod(phase-beat,PERIOD)
  var strength=.48 if beat>.3 else 1.
  shock+=strength*sin(age*45.)*exp(-age*17.)
  rattle+=strength*sin(age*95.)*exp(-age*23.)
 sway=sin(time*1.98)+.39*sin(time*3.59+.8)
 # Damped pendulum for the pendant light. Keep it independent of camera settings.
 speed+=dt*(1.9*sway+3.1*shock-20.*tilt-2.6*speed)
 tilt+=dt*speed
 if enabled:
  g.cam.position+=g.player.basis.inverse()*Vector3(.008*sway,.003*shock,0.)
  g.cam.rotation.z=.004*sway
 else:g.cam.rotation.z=0.
 if g.car!=15:return
 var room=g.loaded[15]
 var pivot=room.get_node("Pendant")
 pivot.rotation.z=tilt
 room.get_node("TeaLight").position=pivot.position+pivot.basis*Vector3(0,-.582,0)
 var mug=g.hands.fps_mug if g.cup and not g.hands.fps_mug_on_table() else room.get_node("Mug")
 mug.get_node("Spoon").rotation.z=.055*rattle+.021*sway
 var surface=mug.get_node("Tea")
 var up=mug.global_basis.inverse()*Vector3.UP
 surface.rotation.z=clampf(-up.x+.04*sway+.059*shock,-.146,.146)
 surface.rotation.x=clampf(up.z+.035*rattle,-.146,.146)
