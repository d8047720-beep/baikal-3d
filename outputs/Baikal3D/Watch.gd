extends Node
var station=preload("res://StationRescue.gd").new()
var story=preload("res://TwoSpoons.gd").new()
var wave=preload("res://HordeWave.gd").new()
var console=preload("res://Instruments.gd").new()
var mood=preload("res://Atmosphere.gd").new()
var hurt_lock=0.
var serial=0
var windup=0.
var draw_age=0.
var finishes={}
var zoom=0.
var switch_age=0.
var fps_carried_stow=0.
var requests=preload("res://Requests.gd").new()
var calm=0.
const TASKS=["Привод шлюза","Фильтр вентиляции","Реле освещения","Заряд генератора","Наружный уплотнитель"]
const ARMS=["Бита","Пистолет","Дробовик"]
var chart
var distance_run=0.
const Save=preload("res://Checkpoint.gd")
var mission=0
var elapsed=0.
var autosave=0.
var sortie
var report_time=0.
var alarm=AudioStreamPlayer.new()
var alarm_time=0.
var finished=false
var run_id=""
var game
var car
var active=false
const tail=30
var people={}
var jobs=[]
var threats=[]
var caches={}
var stage=0
var interval=randf_range(60.,85.)
var exposure=0.
var health=100
var weapon=0
var stock=[24,14,4]
var hits=0
var delay=0.
var lost=""
var status
var sheet
var hint
var audio=AudioStreamPlayer.new()
var murmur=4.
var cries=[]
var voices=AudioStreamPlayer.new()
var warning=false
var next_intrusion=randf_range(100.,135.)
var marker
var walkers=[]
var cleared=0
var viewmodel
var note=""
var ttl=0.

func surface(c):
 return game.paint(c)

func _ready():
 add_child(station)
 add_child(story)
 add_child(wave)
 add_child(alarm)
 alarm.stream=siren()
 add_child(console)
 add_child(mood)
 add_child(audio)
 add_child(voices)

func _exit_tree():
 audio.stop()
 voices.stop()
 audio.stream=null
 voices.stream=null

func start(g):
 if active:return
 run_id=Crypto.new().generate_random_bytes(16).hex_encode()
 game=g
 active=true
 for n in range(1,31):
  people[n]=6 if g.TYPES[n]=="Жилой" else 3
  if n%3==0 or n==14:caches[n]=true
 var layer=CanvasLayer.new()
 layer.layer=14
 add_child(layer)
 status=panel(layer,955,65,455,96,16)
 hint=panel(layer,415,540,610,47,18)
 sheet=panel(layer,345,195,750,390,23)
 sheet.hide()
 cries=[lament(132.,false),lament(265.,true)]
 equip()
 mood.reparent(layer)
 mood.setup(self)
 requests.setup(self)
 console.reparent(layer)
 console.setup(self)
 chart=preload("res://RouteChart.gd").new()
 wave.reparent(layer)
 wave.setup(self)
 story.reparent(layer)
 story.setup(self)
 station.reparent(layer)
 station.setup(self)
 layer.add_child(chart)
 chart.watch=self
 for n in g.loaded:populate(n)

func panel(parent,x,y,w,h,fs):
 var label=Label.new()
 parent.add_child(label)
 label.position=Vector2(x,y)
 label.size=Vector2(w,h)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size",fs)
 label.add_theme_color_override("font_color",Color("ead8ac"))
 var bg=StyleBoxFlat.new()
 bg.bg_color=Color("101c20e8")
 bg.border_color=Color("987343")
 bg.border_width_left=3
 bg.content_margin_left=12
 bg.content_margin_right=12
 label.add_theme_stylebox_override("normal",bg)
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return label

func tell(t,d=3.):
 note=t
 ttl=d

# A pair of quiet, breathy voices, synthesized once per watch.
func siren():
 var clip=AudioStreamWAV.new()
 clip.mix_rate=16000
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 var data=PackedByteArray()
 data.resize(64000)
 for i in 32000:
  var t=i/16000.
  var u=fmod(t,.5)
  var phase=TAU*(440. if int(t*2)%2 else 660.)*u
  var env=smoothstep(0.,.04,u)*(1.-smoothstep(.33,.49,u))
  data.encode_s16(i*2,int(14500.*env*(sin(phase)+.22*sin(phase*3.))))
 clip.data=data
 return clip

func lament(hz,sobs):
 var clip=AudioStreamWAV.new()
 clip.mix_rate=11025
 clip.format=AudioStreamWAV.FORMAT_16_BITS
 var data=PackedByteArray()
 data.resize(2*clip.mix_rate*3)
 var phase=0.
 var air=0.
 var rng=RandomNumberGenerator.new()
 rng.seed=int(hz)
 for i in clip.mix_rate*3:
  var t=float(i)/clip.mix_rate
  var u=fmod(t,.75)/.75 if sobs else t/3.
  var amp=sin(PI*u)*sin(PI*t/3.)
  phase+=TAU*hz*(1.12-.24*u+.041*sin(t*34.)+.023*sin(t*17.))/clip.mix_rate
  air=.79*air+.21*rng.randf_range(-1.,1.)
  var voice=sin(phase)+.47*sin(2*phase)+.22*sin(3*phase)+.11*sin(5*phase)
  data.encode_s16(i*2,int(10500*amp*(voice+air*.52)))
 clip.data=data
 return clip

func sound(id,p=1.):
 audio.volume_db=game.vol
 audio.pitch_scale=p
 audio.stream=game.voice.clip(id)
 if DisplayServer.get_name()!="headless":audio.play()

func finish_material(tint,timber=false):
 if not finishes.has(tint):
  var sh=Shader.new()
  sh.code="""
shader_type spatial;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
uniform bool wood;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec2 uv=UV;
 float streak=texture(pat,uv*vec2(4.,.78)).r;
 float grit=texture(pat,uv*7.).r;
 float grain=texture(pat,vec2(uv.x*11.+streak*.67,uv.y*.73)).r;
 vec3 detail=texture(atlas,vec2(.01,.01)+(wood?vec2(.5,.0):vec2(.0))+.48*uv).rgb;
 float worn=smoothstep(.57,.74,.38*grit+.29*streak+.38*grain);
 vec3 d=abs(.5-abs(local));
 float edge=1.-smoothstep(.0,.053,min(max(d.x,d.y),min(max(d.x,d.z),max(d.y,d.z))));
 if(wood){
  ALBEDO=dye*(.3+grain*.92+detail.g*3.1)+vec3(.081,.037,.011)*worn;
  ROUGHNESS=.52+.3*grit;
 } else {
  vec3 base=dye*(.42+.47*grain+detail.g*4.);
  ALBEDO=mix(base,vec3(.24,.193,.13),.45*worn+.32*edge);
  ROUGHNESS=.32+.4*grit;
  METALLIC=.51;
 }
 NORMAL=normalize(NORMAL+.135*vec3(grit-.5,grain-.5,streak-.5));
}
"""
  var mat=ShaderMaterial.new()
  mat.shader=sh
  mat.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
  mat.set_shader_parameter("atlas",game.metal.get_shader_parameter("atlas"))
  mat.set_shader_parameter("wood",timber)
  mat.set_shader_parameter("dye",Color(tint))
  finishes[tint]=mat
 return finishes[tint]

func equip():
 switch_age=.32
 windup=0.
 if viewmodel:viewmodel.queue_free()
 viewmodel=Node3D.new()
 (station.p.camera if station.p!=null else game.cam).add_child(viewmodel)
 var length=[.59,.23,.55][weapon]
 if weapon==0:
  var wood=CylinderMesh.new()
  wood.top_radius=.042
  wood.bottom_radius=.019
  wood.height=.66
  wood.radial_segments=16
  var bat=MeshInstance3D.new()
  viewmodel.add_child(bat)
  bat.mesh=wood
  bat.material_override=finish_material("794731",true)
  bat.rotation.x=-PI/2
  for i in 3:
   game.mesh(viewmodel,Vector3(0,0,-.26+i*.026),Vector3(.084,.013,.084),game.hands.leather,1).rotation.x=-PI/2
 else:
  game.mesh(viewmodel,Vector3.ZERO,Vector3(.052,.058,length),finish_material("353f40"))
  game.mesh(viewmodel,Vector3(0,-.066,length*.36),Vector3(.046,.13,.07),finish_material("503628",true))
  game.mesh(viewmodel,Vector3(0,.034,-length*.42),Vector3(.008,.015,.013),surface("ba995b"))
  if weapon==2:game.mesh(viewmodel,Vector3(0,-.038,-.055),Vector3(.063,.05,.22),finish_material("785038",true))
  var trim=finish_material("82705a")
  for i in 6:
   game.mesh(viewmodel,Vector3(0,.002,length*.43-.009*i),Vector3(.053,.056,.003),trim)
  game.mesh(viewmodel,Vector3(0,.028,0),Vector3(.042,.012,length*.95),finish_material("222f30"))
  game.mesh(viewmodel,Vector3(0,.031,length*.46),Vector3(.043,.008,.009),surface("78d697"))
 var glove=game.hands.right.duplicate()
 viewmodel.add_child(glove)
 glove.position=Vector3(-.092,-.069,length*.36) if weapon else Vector3(-.092,0,.20)
 glove.rotation.x=.17 if weapon else .8
 glove.scale=Vector3.ONE*.93
 if weapon==2:
  var left=game.hands.left.duplicate()
  viewmodel.add_child(left)
  left.position=Vector3(.046,-.06,-.095)
 pose()

func pose(dt: float=0.):
 var cycle=[.65,.32,1.05][weapon]
 var u=clampf(1.-delay/cycle,0.,1.)
 var kick=sin(PI*sqrt(u))*(1.-u) if weapon else 0.
 var swing=smoothstep(.04,.31,u)*(1.-smoothstep(.42,.95,u)) if not weapon else 0.
 var walk=minf(1.,Vector2(game.player.velocity.x,game.player.velocity.z).length()*.29)
 var breath=.004*sin(draw_age*2.7)+walk*.013*sin(game.bob*1.35)
 var lift=switch_age/.32
 var aim=zoom
 viewmodel.position=Vector3(.235*(1.-aim)-swing*.45+walk*.011*cos(game.bob*.63),-.168+breath+kick*.069-lift*.305-swing*.035,-.46+kick*.14-.08*swing)
 viewmodel.rotation=Vector3(.64-swing*.82 if weapon==0 else .085+kick*(.23 if weapon==1 else .41) ,lerpf(.28,.11,aim)+.57*swing,-.07-.14*lift+swing*1.04+kick*.065)
 # View only: Preserve the authored action pose, dispatch and mechanical timeline.
 var in_cabin: bool=sortie==null and game.cam.current and not outside()
 var can_present: bool=not game.cup and in_cabin and lost=="" and not game.seated and console.mode==""
 var acting:=windup>0. or delay>.035
 var cover: bool=game.hands.fps_touch_active() or game.hands.flashlight.visible
 fps_carried_stow=move_toward(fps_carried_stow,1. if in_cabin and cover and not acting else 0.,dt*10.)
 if in_cabin and can_present:
  var variation: float=(1.-clampf(aim,0.,1.))*(0. if acting else 1.)
  var lean: Vector2=game.hands.fps_turn()
  viewmodel.position+=game.hands.fps_locomotion()*variation*.56+Vector3(0.,-.23,.036)*fps_carried_stow
  viewmodel.rotation+=Vector3(lean.y*.48,-lean.x*.54,lean.x*.36)*variation
 viewmodel.visible=not game.cup and not outside() and lost=="" and not game.seated and console.mode=="" and (not in_cabin or fps_carried_stow<.98)

func outside():
 return active and game.yard and game.yard.active

func person(parent,i,enemy):
 car=parent
 var a=preload("res://Runner.gd").new()
 a.spawn(self,i,enemy)
 return a

func populate(n):
 if not active or not people.has(n):return
 var room=game.loaded[n]
 if room.has_node("Refugees"):return
 var group=Node3D.new()
 group.name="Refugees"
 room.add_child(group)
 for i in wave.slots(n):
  var a=person(group,n*7+i,false)
  var side=1 if i%2 else -1
  var p=wave.passenger(n,i)-Vector3.BACK*center(n)
  a.set_meta("seat",i)
  a.scale.x/=room.scale.x
  a.move_runner(0.,p,Vector3(-side,0,.4),Vector3.ONE*100,false)
 if caches.has(n):
  game.mesh(group,Vector3(1.24,.17,3.),Vector3(.38,.34,.45),surface("65532f"))
  game.mesh(group,Vector3(1.24,.35,3.),Vector3(.09,.025,.44),surface("e3b75b"))
 if n==tail:
  game.mesh(group,Vector3(0,1.25,-8.88),Vector3(2.,2.5,.1),surface("343e3b"))

func refresh(n):
 if not game.loaded.has(n):return
 var group=game.loaded[n].get_node_or_null("Refugees")
 if group:
  game.loaded[n].remove_child(group)
  group.queue_free()
 populate(n)

const RATIO=.8
const LENGTH=18.*RATIO
const EXIT_Z=-4.85
func center(n):
 return (15-n)*LENGTH

func exit_point(n):
 return Vector3(1.36,1.38,center(n)+EXIT_Z)

func exit_car():
 return 0 if game.player.position.z>center(0)*.5+EXIT_Z else 15

func at_exit():
 return game.car in [0,15] and game.cam.global_position.distance_to(exit_point(game.car))<2.1

func breach(n,mass=false,source=null):
 if n>tail:return
 if not mass:story.interrupt()
 serial+=1
 var side=[0.,.78,-.78][(serial-1)%3]
 var row=threats.filter(func(t):return t.n==n).size()
 var z=center(n)-5.+minf(4.,row*.83)
 if absf(z-game.player.position.z)<2.8:z=center(n)+4.
 threats.append({"n":n,"z":z,"x":side,"hp":100,"bite":1.+.27*(serial%3),"spread":27.,"actor":null,"id":serial,"stun":0.,"phase":randf()*3.,"chasing":false})
 if mass:
  var t=threats.back()
  t.x=source.x if source!=null else [-.51,.51,0.][serial%3]
  t.z=source.z if source!=null else center(30)-6.76
  t.speed=randf_range(1.75,2.38)
  t.anim=0.
  t.immune=18. if source!=null else 0.
  t.rise=0. if source!=null else .75
  return
 if threats.size()==1:alarm_time=0.
 tell("ТРЕВОГА   /   Вагон №%02d   •   Устрани заражённых"%n)

func next_stop():
 return "Карымская" if distance_run>=4. else chart.places[int(distance_run)+2]

func checkpoint(manual=false):
 var ok=Save.save(self)
 autosave=0.
 if manual or not ok:tell("Рейс сохранён" if ok else "Не удалось записать рейс",3.)
 return ok

func can_manual_checkpoint()->bool:
 return active and not lost and not finished and mission not in [2,3,5] and not wave.pending() and not wave.busy() and console.mode=="" and not outside() and threats.is_empty() and jobs.is_empty()

func start_sortie():
 mission=2
 if game.seated:game.seat()
 if game.cup:game.put_back()
 game.sitmix=0.
 sortie=preload("res://Sortie.gd").new()
 status.get_parent().add_child(sortie)
 sortie.begin(self)

func debrief():
 mission=3
 report_time=0.
 game.voice.say("report")
 requests.say("Дима   /   Капитан, мы внутри. Вышли шестеро. Пашку утащили. Нас осталось пятеро.")

func journey(dt):
 if station.phase!="" or not requests.on_duty():return
 if mission==5:return
 if mission==0:
  mission=1
  story.interrupt()
  game.voice.say("departureTime")
  requests.say("Михалыч   /   До Карымской двенадцать минут. Дима, держи рацию включённой.")
  checkpoint()
 if mission==3:
  report_time+=dt
  if report_time>=6.:
   game.voice.say("answer")
   requests.say("Орлов   /   Принял. Запишу его имя. Передай Анне, пусть осмотрит остальных. Мы снова на ходу.")
   mission=4
   if requests.helper_state<2:requests.focus=7
   calm=15.
   interval=randf_range(45.,70.)
   next_intrusion=randf_range(24.,38.)
   checkpoint()
  return
 var last=int(distance_run)
 elapsed=minf(720.,elapsed+dt)
 if mission==1 and elapsed>=180.:
  elapsed=180.
  distance_run=1.25
  mission=5
  alarm_time=0.
  story.interrupt()
  game.voice.say("callout")
  requests.say("Михалыч   /   Авария! Бригада, к выходам в локомотиве и пятнадцатом вагоне!")
  checkpoint()
  return
 distance_run=elapsed/144.
 autosave+=dt
 if not wave.busy() and not wave.pending() and not story.data.arrived and autosave>=60. and jobs.is_empty() and threats.is_empty():checkpoint()
 stage=int(distance_run)
 if stage>last and stage<5:tell("Проходим   /   "+chart.places[stage+1],4.)
 if distance_run>=5. and wave.done and jobs.is_empty() and threats.is_empty() and story.data.phase=="station" and not wave.busy() and not outside():
  station.arrive()

func dispatch(kind=randi_range(0,2),n=0):
 if n==0:n=clampi(game.car+randi_range(-3,3),1,tail)
 if jobs.size()>=2:return
 if jobs.size():
  if jobs[0].kind>=3 or jobs[0].left<32.:return
  n=clampi(jobs[0].n+1 if jobs[0].n<tail else jobs[0].n-1,1,tail)
  if n==jobs[0].n:return
  kind=randi_range(0,2)
  jobs[0].left+=12.
 jobs.append({"n":n,"kind":kind,"left":maxf(75.,100.-stage*3.)+(20. if requests.repair==2 else 0.)+absf(game.player.position.z-center(n))/3.5})
 story.interrupt()
 sound("relay")
 if jobs.size()==1:
  var id="F%dA"%kind
  game.voice.say(id)
  requests.say(story.bank[id].who+"   /   "+story.bank[id].text)
 if kind>=3:
  exposure=24.
  marker=Node3D.new()
  game.yard.add_child(marker)
  marker.position=Vector3(2.91,1.4,-18*n-9)
  game.mesh(marker,Vector3.ZERO,Vector3(.4,.96,.8),surface("343c38"))
  game.mesh(marker,Vector3(.22,.15,0),Vector3(.05,.12,.58),surface("ffbb65"))
  var lamp=OmniLight3D.new()
  marker.add_child(lamp)
  lamp.position.x=.6
  lamp.light_color=Color("ffa336")
  lamp.omni_range=3.

func stop_sounds():
 if active and wave.busy():wave.stop()
 mood.silence()
 audio.stop()
 voices.stop()
 for actor in walkers:
  if is_instance_valid(actor) and actor.has_method("silence_giant"):actor.silence_giant()

func exit_yard():
 game.yard.show_yard(false)
 for a in walkers:a.queue_free()
 walkers.clear()

func try_exit():
 if outside():
  exit_yard()
  return
 for j in jobs:
  if j.kind>=3:
   if game.seated:
    game.seat()
    game.sitmix=0.
   if game.cup:game.put_back()
   enter_yard()
   return
 if jobs.size():tell("Ремонт внутри №%02d   /   Ищи красную лампу"%jobs[0].n,5.)
 else:tell("Идём без остановок. Наружные двери заперты.")

func enter_yard():
 game.yard.show_yard(true)
 var v=game.yard.view
 v.position=marker.position+Vector3(1.1,.28,10.)
 v.rotation=Vector3(0,.08,0)
 var a=person(game.yard,0,true)
 a.move_runner(0.,marker.position+Vector3(.88,-1.4,-19),Vector3.BACK,v.position,false)
 walkers.append(a)
 for i in 2:
  var giant=preload("res://Giant.gd").new()
  giant.build(game.yard,i)
  giant.position=marker.position+Vector3(3.1+3.45*i,-1.48,-15.-i*4.)
  giant.pursue(0.,Vector3(v.position.x,0.,v.position.z))
  walkers.append(giant)

func fail(reason):
 if wave.busy():wave.defeat()
 if console.mode!="":console.close()
 lost=reason
 sheet.show()
 sheet.text="АС–001     /     СВЯЗЬ ПОТЕРЯНА\n\n"+reason+"\n\nВ живых  %d     •     Ремонтов  %d\n\nF9    загрузить    •    Tab    главное меню"%[population(),cleared]
 sound("growl",.74)
 game.running=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func commit_station_rescue(layout,rescued,left):
 return Save.save_station_result({"schema":1,"type":"station_evacuation","run_id":run_id,"layout":layout,"rescued":rescued,"seconds":int(maxf(0.,left)),"population":population()-station.rescued.size()+rescued.size(),"repairs":cleared,"writer":story.data.writer,"outcome_text":story.OUTCOMES.get(story.data.outcome,"")})

func show_station_result():
 var result=Save.fetch_station_result(run_id)
 if result==null:return false
 finished=true
 station.rescued=result.rescued.duplicate()
 story.data.phase="finished"
 game.running=false
 game.amb.stop()
 game.hud.hide()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var seconds:int=result.seconds
 sheet.text="ПРОДОЛЖЕНИЕ СЛЕДУЕТ\n\nКарымская    →    Кайдалово    →    Урульга\nСпасены   %d / 6     •     Осталось   %02d:%02d     •     В составе   %d\n%s\n%s\n\nM   карта    •    F9   повтор    •    Tab   меню"%[result.rescued.size(),int(seconds/60.0),seconds%60,result.population,result.outcome_text,"Список   /   "+result.writer if result.writer!="" else "Ремонтов   %d"%result.repairs]
 sheet.show()
 return true

func population():
 var count=station.rescued.size()
 for n in people:count+=people[n]
 return count

func remove_enemy(t):
 if is_instance_valid(t.actor):t.actor.queue_free()
 if wave.busy():wave.removed(t)
 threats.erase(t)

func attack():
 if delay>0 or windup>0:return
 if game.cup or game.seated:
  tell("R   поставь кружку" if game.cup else "Пробел   сначала встань")
  return
 if stock[weapon]<=0:
  tell("Бита сломана   /   N   найти мастерскую" if weapon==0 else "Нет патронов   /   N   тайники")
  sound("relay",.7)
  return
 delay=[.65,.32,1.05][weapon]
 stock[weapon]-=1
 mood.report(weapon)
 if weapon==0:
  hits+=1
  if randf()<.07/(1.+.32*hits):stock[0]=0
  windup=.145
 else:resolve_attack()

func resolve_attack():
 var best=null
 var range_left=[2.45,15.,10.][weapon]
 var part=""
 var field=station.p
 var eye=field.camera if field!=null else game.cam
 var origin=eye.global_position
 var aim=-eye.global_basis.z
 var horizontal=Vector3(aim.x,0,aim.z)
 if horizontal.length_squared()<.005:return
 var targets=station.enemies if field!=null else threats
 for t in targets:
  if field==null and (not game.loaded.has(t.n) or t.get("rise",0.)>.22):continue
  var offset=(field.to_global(t.pos) if field!=null else Vector3(t.x,0,t.z))-origin
  var d=offset.dot(horizontal)/horizontal.length_squared()
  if d<0 or d>range_left:continue
  var miss=aim*d-offset
  var lateral=miss.dot(Vector3(-aim.z,0,aim.x).normalized())
  if absf(lateral)>(.59 if weapon==0 else .36 if weapon==1 else .48) or miss.y<.05 or miss.y>2.05:continue
  var line=PhysicsRayQueryParameters3D.create(origin,origin+aim*d,1,[(field.walker if field!=null else game.player).get_rid()])
  if not game.get_world_3d().direct_space_state.intersect_ray(line).is_empty():continue
  best=t
  range_left=d
  part="Head" if miss.y>1.47 and absf(lateral)<.24 else ("UpperArm.L" if lateral>0 else "UpperArm.R") if absf(lateral)>.23 else ""
 if best==null:return
 best.hp-=[35,52,115][weapon]*(2 if part=="Head" else 1)
 best.bite=maxf(.86,best.bite)
 best.stun=.38
 mood.response(best.hp<=0)
 if field!=null:
  station.hit(best,horizontal)
  return
 mood.nearby("growl",Vector3(best.x,1.2,best.z),-4.,1.35)
 if best.hp<=0:
  if is_instance_valid(best.actor):
   var a=best.actor
   best.actor=null
   if weapon==2 and part!="":fragment(a,part)
   var fall=preload("res://Fall.gd").new()
   fall.begin(a,horizontal.normalized()*1.28+Vector3.UP*.13)
   a.create_tween().tween_interval(2.35).finished.connect(a.queue_free)
  tell("Устранён" if wave.busy() else "Сектор чист" if threats.size()==1 else "Осталось заражённых  %d"%(threats.size()-1),1.)
  remove_enemy(best)
 else:tell("Попадание    /    %d"%best.hp,1.)

func fragment(a,part):
 var bone=a.joints.get(part,-1)
 if bone<0:return
 var pos=a.skeleton.global_transform*a.skeleton.get_bone_global_pose(bone).origin
 a.skeleton.set_bone_pose_scale(bone,Vector3.ONE*.001)
 var piece=game.mesh(game,pos,Vector3(.22,.26 if part=="Head" else .45,.22),surface("5b4038"),2)
 var t=piece.create_tween()
 t.tween_property(piece,"position",pos+Vector3(.34,.28,.18),.16)
 t.tween_property(piece,"position",Vector3(.75,.13,pos.z+.5),.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 t.parallel().tween_property(piece,"rotation:z",4.,.38)
 t.tween_interval(1.)
 t.tween_callback(piece.queue_free)

func command(e):
 if not active:return false
 # UI/job phases still own their raw keys. Gameplay routes use only the shared canonical actions.
 var original_minigame:bool=sortie!=null and is_instance_valid(sortie.repair) and sortie.repair.visible
 var key:int=game.input_router.raw_key(e) if chart.visible or console.mode!="" or wave.state==wave.VICTORY or lost or finished or original_minigame else game.input_router.key(e)
 if key==KEY_F9 and Save.fetch_checkpoint()!=null:
  get_tree().set_meta("retry_station_checkpoint",true)
  get_tree().set_meta("load_duty",true)
  game.main_menu()
  return true
 if station.phase!="" and not finished and not lost and not chart.visible:
  # The finale is a confirmation, not the rebindable gameplay seat action.
  var station_key:int=game.input_router.raw_key(e) if station.phase=="epilogue" and e is InputEventKey else key
  if station.command(e,station_key):return true
 if wave.state==wave.VICTORY:
  if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE]:wave.acknowledge()
  return true
 if key==KEY_F8:
  wave.low_flash=not wave.low_flash
  game.save_options()
  tell("Мерцание ослаблено" if wave.low_flash else "Мерцание включено")
  return true
 if not lost and not finished and not chart.visible and console.mode=="" and sortie==null and story.input_key(key):return true
 if sortie!=null and not lost:
  sortie.action(e,key)
  return true
 if key==KEY_F5 and not lost and not finished:
  if mission in [2,3,5] or wave.pending():
   tell("Контрольная точка защищена")
   return true
  if wave.busy() or console.mode!="" or outside() or threats.size() or jobs.size():tell("Сохранение доступно в безопасном вагоне")
  else:checkpoint(true)
  return true
 if chart.visible:
  chart.action(e,key)
  return true
 if finished and key==KEY_M:
  chart.open(5.15)
  return true
 if lost or finished:
  if key==KEY_TAB:game.main_menu()
  return true
 if console.mode!="":
  console.action(e)
  return true
 if not game.running or game.chapter.mode!="":return false
 if (jobs.size() or threats.size() or mission in [3,5]) and key in [KEY_E,KEY_C] and near_job()==null and not (mission==5 and at_exit()) and game.selected not in ["door","panel"]:return true
 if wave.busy() and key in [KEY_E,KEY_SPACE,KEY_B,KEY_F2,KEY_C,KEY_Q,KEY_J,KEY_T,KEY_I]:return true
 if mission==5 and key in [KEY_E,KEY_B,KEY_F2]:
  if at_exit():
   mission=2
   checkpoint()
   start_sortie()
   return true
  if key!=KEY_E:
   tell("Подойди к выходу №00 или №15")
   return true
 if key==KEY_E and near_job()!=null:
  var job=near_job()
  console.open("wire" if job.kind in [0,2] else "dial",job)
  return true
 if key in [KEY_B,KEY_F2]:
  try_exit()
  return true
 if outside():
  return key!=0 and key not in [KEY_ESCAPE,KEY_F]
 if key==KEY_C:
  requests.assist()
  return true
 if key==KEY_Q:
  requests.cycle()
  return true
 if key==KEY_I:
  game.pause_page("ЧИТА II    /    ТАЛОН НА ДВОИХ\n\nАС–001      Дима и Кристина\n\n"+story.OUTCOMES[story.data.outcome]+"\n\nP   голосовое сообщение     •     Esc   закрыть")
  game.phone_note.set_letter(game.modal.text)
  return true
 if key==KEY_J:
  requests.journal()
  return true
 if key==KEY_M:
  wave.pause_fx(true)
  chart.open(distance_run)
  return true
 if key==KEY_N:
  var places=[]
  for i in range(1,tail+1):
   if caches.has(i):places.append("%02d"%i)
  game.pause_page("АС-001     /     ВАГОН №%02d     /     ХВОСТ №%02d\n\nНомера растут к хвосту. Ремонт биты в №%02d.\n\nТайники    %s\n\nEsc    вернуться"%[game.car,tail,mini(5,tail),"   ".join(places)])
  return true
 if key in [KEY_ESCAPE,KEY_F1]:
  game.open_pause_menu()
  return true
 if key in [KEY_1,KEY_2,KEY_3]:
  if windup>0:return true
  weapon=key-KEY_1
  equip()
 elif key==KEY_R:
  if game.cup:return false
  if near_cache():
   var reserve=typeof(caches[game.car])==TYPE_INT
   caches.erase(game.car)
   stock[1]+=wave.BOX[1] if reserve else randi_range(3,6)
   if reserve:stock[2]+=wave.BOX[2]
   elif randf()<.35:stock[2]+=2
   stock[0]=wave.BOX[0] if reserve else 24
   hits=0
   refresh(game.car)
   tell("Новая бита и боезапас")
  elif game.car==mini(5,tail):
   stock[0]=24
   hits=0
   tell("Бита восстановлена")
  else:tell("Ищи ящик с латунной полосой в каждом третьем вагоне")
 elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not game.cup:
  attack()
 elif key==KEY_G:return true
 else:return false
 return true

func near_cache():
 return caches.has(game.car) and game.player.position.distance_to(Vector3(1.24,0,center(game.car)+3.))<1.45

func near_job():
 for j in jobs:
  if j.kind>=3:
   if outside() and game.yard.view.position.distance_to(marker.position)<2.4:return j
  elif j.n==game.car and not outside() and absf(game.player.position.z-center(j.n))<1.9:return j
 return null

func bite_clear(t)->bool:
 # Check only when damage is due. A door can still be sliding shut during a lunge.
 var ray_origin=Vector3(t.x,1.12,t.z)
 var target=game.player.global_position+Vector3.UP*1.12
 var line=PhysicsRayQueryParameters3D.create(ray_origin,target,1,[game.player.get_rid()])
 return game.get_world_3d().direct_space_state.intersect_ray(line).is_empty()

func advance_enemies(dt):
 hurt_lock=maxf(0.,hurt_lock-dt)
 if wave.busy():
  wave.advance(dt)
  return
 for t in threats.duplicate():
  t.spread-=dt
  if t.spread<=0:
   # Spread from the nearest occupied compartment, including unloaded cars.
   for offset in range(tail):
    var victim=false
    for n in [t.n-offset,t.n+offset]:
     if people.get(n,0)<=0:continue
     story.lost_slot(n,wave.slots(n).back())
     people[n]-=1
     refresh(n)
     breach(n)
     victim=true
     break
    if victim:break
   t.spread=35. if not requests.clinic else 48.
   if population()==0:
    fail("Весь поезд заражён")
    return
  if not game.loaded.has(t.n):
   if is_instance_valid(t.actor):t.actor.queue_free()
   t.actor=null
   continue
  var gap=game.player.position.z-t.z
  var side=game.player.position.x-t.x
  var distance=Vector2(side,gap).length()
  t.stun=maxf(0.,t.stun-dt)
  t.phase+=dt
  if not outside() and (game.car==t.n or absf(gap)<12.):t.chasing=true
  var here=t.chasing and not outside()
  var target=game.player.position if here else Vector3(0,0,center(t.n))
  var heading=Vector3(target.x-t.x,0,target.z-t.z)
  var step=dt*minf(2.62,1.46+stage*.13+.11*(t.id%3))
  var z=t.z
  var x=t.x
  if t.stun>0:
   z-=signf(gap)*dt*.89
  elif here and distance<1.26:
   t.bite-=dt
   if t.bite<=0 and hurt_lock<=0 and bite_clear(t):
    t.bite=1.85
    hurt_lock=.88
    mood.wound=.52
    health-=14
    sound("growl")
    if health<=0:
     fail("Дежурный не вышел на связь")
     return
  else:
   t.bite=maxf(.72,t.bite)
   z=move_toward(z,target.z,step)
   var lane=0.
   if threats.size()>1:
    lane=[0.,.78,-.78][(t.id-1)%3]*smoothstep(.75,2.,absf(heading.z))
   x=move_toward(x,clampf(target.x+lane,-1.27,1.27),step*.84)
  # Local separation keeps individual silhouettes even in the gangway.
  for other in threats:
   if other==t:continue
   var away=Vector2(x-other.x,z-other.z)
   var width=away.length()
   if width>=.87:continue
   var push=(away.normalized() if width>.01 else Vector2(1 if t.id>other.id else -1,0))*minf(.87-width,dt*1.96)
   x+=push.x
   z+=push.y
  var mouth=absf(wrapf(z/RATIO,-9.,9.))
  var limit=lerpf(1.31,.49,smoothstep(7.25,8.48,mouth))
  t.x=clampf(x,-limit,limit)
  t.z=clampf(z,center(tail)-6.58,center(0)+5.68)
  t.n=clampi(roundi(15.-t.z/LENGTH),1,tail)
  if mouth>6.8:game.door_open[floori(15.-t.z/LENGTH)]=.66
  var p=Vector3(t.x,0,t.z)
  var fresh=not is_instance_valid(t.actor)
  if fresh:
   t.actor=person(game,t.id,true)
   t.actor.clock=t.phase
  if here and distance>1.4 and mood.close_sound<=0:
   mood.nearby("step",p+Vector3.UP*.3,1.,.75)
   mood.close_sound=.47
  t.actor.move_runner(0. if fresh else dt,p,heading,target,false)
  var lunge=0.
  if here and distance<1.4:
   lunge=1.-smoothstep(.25,.62,t.bite) if t.bite>.25 else 1.-smoothstep(.0,.25,.25-t.bite)
  t.actor.strike_pose(lunge,t.stun/.38)
  preload("res://CreaturePose.gd").overlay_actor(t.actor,0. if fresh else dt,lunge,t.stun/.38)

func finish_job(j):
 if j not in jobs:return
 if j.kind<3 and game.loaded.has(j.n):
  var lamp=game.loaded[j.n].get_node_or_null("Fault")
  if lamp:lamp.queue_free()
 jobs.erase(j)
 if jobs.is_empty():story.enqueue(["F%dB"%j.kind],-1,3)
 cleared+=1
 if requests.repair==0:requests.repair=1
 if outside():
  exit_yard()
  marker.queue_free()
  stock[1]+=3
  if randf()<.42:stock[2]+=1
 calm=35.
 sound("relay")
 tell("Контур восстановлен   /   №%02d"%j.n)

func tick(dt):
 if not active:return
 if station.phase!="":
  station.tick(dt)
  return
 if sortie!=null:
  if not lost:sortie.step(dt)
  return
 story.tick(dt)
 if wave.state==wave.VICTORY:
  wave.tick(dt)
  return
 wave.pause_fx(chart.visible or not game.running)
 if chart.visible:
  alarm.stream_paused=true
  return
 alarm.stream_paused=not game.running
 if lost or finished:alarm.stop()
 mood.tick(minf(dt,.15))
 if console.mode!="":
  var task=console.job
  if task!=null:
   for j in jobs:
    j.left-=minf(dt,.15)
    if j.left<=0:
     fail("Аварийный контур отказал")
     return
   if outside():
    move_walkers(minf(dt,.15)*.64)
    if lost:return
  console.tick(minf(dt,.15))
  return
 requests.track(dt)
 voices.stream_paused=not game.running
 voices.volume_db=game.vol-12
 status.visible=game.running and game.chapter.mode=="" and game.ui_on
 hint.visible=status.visible
 audio.stream_paused=not game.running and not lost
 audio.volume_db=game.vol
 if not game.running or game.chapter.mode!="" or game.tunnel>0:
  viewmodel.hide()
  return
 var rail_dt=dt
 dt=minf(dt,.15)
 if not wave.busy() and not wave.pending() and story.data.phase=="":requests.passengers(dt)
 requests.quiet=maxf(0.,requests.quiet-dt)
 # Conversations can postpone an alarm, never restart its countdown.
 var free=jobs.is_empty() and threats.is_empty() and not outside()
 journey(rail_dt)
 if finished or sortie!=null or station.phase!="":return
 calm=maxf(0.,calm-dt) if free else 35.
 if mission==4 and not wave.busy() and jobs.is_empty():interval-=dt
 if mission==4 and not wave.busy() and threats.is_empty():next_intrusion-=dt
 wave.prepare()
 var can_trigger=story.data.phase=="" and not story.portable and not wave.busy() and not wave.pending() and mission==4 and distance_run<4.8 and free and calm<=0. and (requests.quiet<=0. or minf(interval,next_intrusion)< -12.)
 ttl-=dt
 delay=maxf(0.,delay-dt)
 draw_age+=dt
 zoom=move_toward(zoom,.76 if game.input_router.scope_active(&"train") and weapon>0 else 0.,dt*5.7)
 switch_age=maxf(0.,switch_age-dt)
 if windup>0.:
  windup=maxf(0.,windup-dt)
  if windup==0.:resolve_attack()
 pose(dt)
 murmur-=dt
 if murmur<=0 and not wave.busy() and wave.recovery<=0:
  murmur=randf_range(8.,18.)
  if threats.size() or outside():sound("growl",.85)
  elif people.get(game.car,0)>0:
   voices.pitch_scale=randf_range(.85,1.08)
   voices.stream=cries.pick_random()
   if DisplayServer.get_name()!="headless":voices.play()
 if game.loaded.has(game.car) and people.has(game.car):
  var group=game.loaded[game.car].get_node_or_null("Refugees")
  if group:
   for actor in group.get_children():
    if actor.has_method("move_runner"):
     var pleading=requests.helper_state in [1,3] and requests.neighbor==game.car and actor.get_meta("seat",-1)==story.data.request_slot
     actor.passenger_pose(dt,game.player.position,pleading,warning or wave.busy() or threats.size()>0)
 if wave.busy():
  status.hide()
  hint.hide()
  wave.tick(rail_dt)
  return
 if wave.recovery>0:wave.tick(rail_dt)
 if can_trigger and next_intrusion<15. and next_intrusion<=interval and not warning:
  warning=true
  next_intrusion=maxf(next_intrusion,6.)
  interval=maxf(interval,next_intrusion+1.)
  sound("slam",.82)
  tell("Над головой скребёт металл. Шаги останавливаются.",5.)
 if can_trigger and next_intrusion<=0 and next_intrusion<=interval:
  warning=false
  breach(clampi(game.car+randi_range(-1,1),1,tail))
  next_intrusion=randf_range(maxf(100.,120.-stage*3.),165.)
 advance_enemies(dt)
 if lost:return
 if mission==5 or not threats.is_empty():
  alarm_time-=dt
  if alarm_time<=0:
   alarm_time=9.
   alarm.volume_db=game.vol-4.
   if DisplayServer.get_name()!="headless":alarm.play()
 elif alarm.playing:alarm.stop()
 if can_trigger and interval<=0 and threats.is_empty():
  if cleared==0:dispatch(2,clampi(game.car+1,1,tail))
  else:dispatch()
  if stage>=3 and randf()<.12:dispatch()
  interval=randf_range(maxf(105.,120.-stage*3.),165.)
 var msg=note if ttl>0 else ""
 if game.seated and not threats.is_empty():msg="Пробел   встань из-за стола!"
 var lines=["♥ %d    /    %s  %d    /    №01–%02d    /    F1"%[health,ARMS[weapon],stock[weapon],tail]]
 if requests.in_reach() and jobs.is_empty() and threats.is_empty():
  msg=["","C   выслушать пассажира","C   забрать сумку","C   передать припасы"][requests.helper_state]
 if outside():
  move_walkers(dt)
  if lost:return
  var eye=game.yard.view.position
  game.tip.text=""
  msg="К щиту   •   %d м     /     B   обратно   %d с"%[ceili(eye.distance_to(marker.position)),ceili(exposure)]
 elif not requests.in_reach() and near_cache() and ttl<=0 and not game.seated and requests.speaker_time<=0 and game.timer<=0 and jobs.is_empty() and threats.is_empty():msg="R    /    Открыть тайник"
 for j in jobs.duplicate():
  j.left-=dt
  if j.left<=0:
   fail("Отказ узла №%02d. Через шлюз прорвались заражённые."%j.n)
   return
  var distance=center(j.n)-game.player.position.z
  var direction="к хвосту" if distance<0 else "к носу"
  if j.kind>=3:direction="B / F2 наружу" if not outside() else "%d с снаружи"%ceili(exposure)
  elif j.n==game.car:direction+=" %d м"%ceili(absf(distance))
  if not outside() and ttl<=0 and near_job()==null:
   msg="Снаружи   •   B или F2   выйти к №%02d"%j.n if j.kind>=3 else "Внутри №%02d   •   Красная лампа в центре   /   E"%j.n
  lines.append("№%02d   %s   %d с   %s"%[j.n,TASKS[j.kind],ceili(j.left),direction])
  if j.kind<3 and game.loaded.has(j.n):
   var room=game.loaded[j.n]
   if not room.has_node("Fault"):
    var fault=Node3D.new()
    fault.name="Fault"
    room.add_child(fault)
    fault.position=Vector3(0,2.18,0)
    game.mesh(fault,Vector3.ZERO,Vector3(.48,.16,.29),surface("333533"))
    for side in [-1,1]:
     game.mesh(fault,Vector3(0,0,.15*side),Vector3(.32,.048,.02),surface("ff572d"))
    var red=OmniLight3D.new()
    fault.add_child(red)
    red.light_color=Color("ff682e")
    red.omni_range=2.2
   room.get_node("Fault").get_child(3).light_energy=1.+.68*sin(j.left*6.)
  if near_job()==j:
   msg="E   открыть щит    /    "+TASKS[j.kind]
 if threats.size():
  var sectors=[]
  for t in threats:
   if not sectors.has(str(t.n)):sectors.append(str(t.n))
  lines.append("ТРЕВОГА   /   Угроз %d   •   Живых %d   •   №%s"%[threats.size(),population(),", ".join(sectors.slice(0,2))])
 elif jobs.is_empty():lines.append("%s   •   Людей  %d   /   J   просьбы   •   Q   цель"%[next_stop(),population()])
 if requests.on_duty() and jobs.is_empty() and threats.is_empty():
  var eta=ceili(720.-elapsed)
  lines[1]="Карымская   %02d:%02d   •   В живых  %d   •   J   журнал"%[int(eta/60.0),eta%60,population()]
 if mission==5:
  lines[1]="АВАРИЯ   /   Выходы №00 и №15"
  if at_exit():msg="E   Выйти с бригадой"
 status.modulate=Color(1.,.58+.18*sin(draw_age*5.),.5) if mission==5 or threats.size() else Color.WHITE
 status.text="\n".join(lines)
 hint.text=msg
 hint.visible=hint.visible and msg!=""

func move_walkers(dt):
 exposure-=dt
 var eye=game.yard.view.position
 var leaders=[]
 for a in walkers:
  var p=a.position
  p.y=0
  var dest=Vector3(eye.x,0,eye.z)
  if a.has_method("pursue"):
   if a.pursue(dt,dest):exposure-=dt*4.
   for leader in leaders:
    var gap=a.position-leader.position
    gap.y=0.
    var radius=2.52 if leader.has_method("pursue") else 1.56
    if gap.length()<radius:
     var normal=gap.normalized() if gap.length()>.001 else Vector3.RIGHT
     a.position+=normal*(radius-gap.length())
     a.position.x=maxf(4.95 if a.variant==0 else 4.26,a.position.x)
   leaders.append(a)
   continue
  leaders.append(a)
  a.move_runner(dt,p.move_toward(dest,dt*1.52),dest-p,eye,false)
  if p.distance_to(dest)<1.1:exposure-=dt*4.
 if exposure<=0:
  fail("Бригада не вернулась с перегона")
  return
