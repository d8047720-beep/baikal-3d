extends "res://Counter.gd"
# Looking back through the last carriage. The train is stationary in local
# coordinates so the inspector, the runners and the closing gate share one view.
const KEYS=[KEY_A,KEY_W,KEY_D]
const ARROWS=[KEY_LEFT,KEY_UP,KEY_RIGHT]
const ZONES=["ЛЕВАЯ","ЦЕНТР","ПРАВАЯ"]
const SPACING=1.09
const CONTACT=3.12
const DEADLINE=6.9
var story
var world=Node3D.new()
var monitor
var painted=Shader.new()
var surface_bank={}
var impact_sound
var panels=[]
var signals=[]
var lights=[]
var doors=[]
var runners=[]
var widgets=[]
var bars=[]
var order=[]
var stage=0
var timer=0.
var paused=false
var failed=false
var held=[false,false,false]
var progress=0.
var shook=0.
var pulling=false
var hit=false
var crash
var wind
var next_gap=0.

func build_backdrop(train):
 game=train
 car=self
 add_child(world)
 weathering()
 fort(true)
 set_doors(1.)

func build(chapter):
 monitor=preload("res://Dispatch.gd").new()
 impact_sound=AudioStreamPlayer.new()
 crash=AudioStreamPlayer.new()
 wind=AudioStreamPlayer.new()
 story=chapter
 game=chapter.g
 car=self
 position=Vector3(0,200.,0)
 add_child(world)
 add_child(crash)
 add_child(wind)
 add_child(impact_sound)
 weathering()
 camera=Camera3D.new()
 add_child(camera)
 camera.position=Vector3(0,2.52,2.08)
 camera.fov=52.
 camera.near=.04
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("182333")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("96afce")
 env.ambient_light_energy=.29
 env.fog_enabled=true
 env.fog_light_color=Color("263344")
 env.fog_light_energy=.65
 env.fog_density=.021
 camera.environment=env
 camera.make_current()
 fort()
 armour()
 for i in 3:
  var runner=preload("res://Runner.gd").new()
  runner.spawn(self,i+8,true)
  for obj in runner.find_children("*","MeshInstance3D",true,false):
   for j in obj.mesh.get_surface_count():
    var m=obj.get_surface_override_material(j)
    var src=obj.mesh.surface_get_material(j)
    if m is ShaderMaterial and src and src.resource_name in ["Hands","Portrait Skin"]:
     m.set_shader_parameter("reaction",.72+.12*i)
    elif m is ShaderMaterial and src and src.resource_name=="Depot jacket":
     m.set_shader_parameter("uniform_color",[Vector3(.048,.12,.13),Vector3(.055,.058,.068),Vector3(.123,.057,.032)][i])
  runner.scale=Vector3.ONE*[1.16,1.12,1.24][i]
  runners.append(runner)
  runner.hide()
 make_hud()
 order=[0,1,2]
 order.shuffle()
 restart()

func weathering():
 painted.code="""
shader_type spatial;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform vec3 paint:source_color;
uniform bool snow;
varying vec3 tex;
varying vec3 loc;
varying mat3 detail_frame;
void vertex(){
 detail_frame=mat3(normalize(MODELVIEW_MATRIX[0].xyz),normalize(MODELVIEW_MATRIX[1].xyz),normalize(MODELVIEW_MATRIX[2].xyz));

 vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 tex=VERTEX*scale;
 loc=VERTEX;
}
void fragment(){
 vec2 uv=vec2(tex.x+tex.z*.78,tex.y+tex.z*.28-tex.x*.08);
 float a=texture(pat,uv*vec2(1.7,.215)).r;
 float b=texture(pat,uv*4.85).r;
 float c=texture(pat,uv*34.).r;
 float d=texture(pat,uv*.42).r;
 float stain=smoothstep(.55,.79,.43*a+.2*b+.37*d);
 vec3 rim=.5-abs(loc);
 float edge=1.-smoothstep(.0,.046,min(max(rim.x,rim.y),min(max(rim.y,rim.z),max(rim.x,rim.z))));
 vec3 m=mix(paint,vec3(.16,.055,.014),stain*.84);
 m=mix(m,vec3(.29,.265,.225),edge*smoothstep(.49,.73,b+.13*c)*.63);
 ALBEDO=m*(.11+.49*b+.37*c+.32*a+.28*d);
 METALLIC=.28;
 if(snow){
  ALBEDO=paint*(.17+.54*c+.38*a+.33*b);
  METALLIC=0.;
 }
 ROUGHNESS=.49+.46*a;
 NORMAL=normalize(NORMAL+detail_frame*(vec3(c-.5,b-.5,0.)*.29));
}
"""

func mat(color):
 if color.begins_with("+"):return super.mat(color)
 if not surface_bank.has(color):
  var m=ShaderMaterial.new()
  m.shader=painted
  m.set_shader_parameter("paint",Color(color))
  m.set_shader_parameter("snow",color in ["abb6ba","8998a7","bac1c2","9fafbd"])
  m.set_shader_parameter("pat",game.metal.get_shader_parameter("pat"))
  surface_bank[color]=m
 return surface_bank[color]

func block(p,d,color,angle=0.,host=null):
 return piece(p,d,color,0,Z*angle,world if not host else host)

func board(t,p,s,color=PAPER):
 var o=label(t,p,s,color)
 o.visibility_range_end=85.
 o.reparent(world,false)
 return o

func flood(p,color,energy,r):
 var lamp=light(p,color,energy,r)
 lamp.reparent(world,false)
 return lamp

func fort(walkable=false):
 if not walkable:
  # Frosted track, sleepers and two narrow maintenance platforms.
  block(Vector3(0,.64,-21),Vector3(105,.34,84),"8998a7")
  block(Vector3(0,.817,-21),Vector3(3.21,.044,82),"303439")
  for i in 46:
   block(Vector3(0,.865,10.-i*1.14),Vector3(2.62,.083,.237),"54483f")
  for side in [-1,1]:
   block(Vector3(.81*side,.942,-21),Vector3(.095,.12,82),"787674")
   block(Vector3(.81*side,1.012,-21),Vector3(.137,.031,82),"bcbdb6")
   block(Vector3(side*4.48,1.,-5.),Vector3(4.34,.64,26.),"44484a")
   block(Vector3(side*4.48,1.339,-5.),Vector3(4.38,.11,26.),"abb6ba")
   block(Vector3(side*2.52,1.398,-5.),Vector3(.119,.014,26.),"dcb563")
   for k in 6:
    var z=5.-k*4.
    block(Vector3(side*4.13,3.54,z),Vector3(.15,4.52,.146),"303937")
    block(Vector3(side*4.13,5.51,z),Vector3(3.41,.123,.155),EDGE)
    for j in [-1,1]:block(Vector3(side*4.13+.55*j,4.95,z),Vector3(.093,1.52,.095),EDGE,-.779*j)
    block(Vector3(side*3.1,5.27,z),Vector3(.63,.08,.173),"+ffc47c" if k%3 else BLACK)
    if k%3==1:flood(Vector3(side*3.1,4.92,z),"ffba73",2.4,6.6)
   block(Vector3(side*4.31,5.707,-5.),Vector3(3.91,.198,26.),"526060")
   block(Vector3(side*4.31,5.87,-5.),Vector3(3.94,.137,26.),"bac1c2")
   # Abandoned trunks and a luggage trolley next to the evacuation line.
   for j in 6:
    var p=Vector3(side*(2.98+.46*absf(sin(j))),1.639,-5.-j*1.83-side*1.13)
    var baggage=Node3D.new()
    world.add_child(baggage)
    baggage.position=p
    baggage.rotation.y=1.44*sin(j*17.)+.34
    block(Vector3.ZERO,Vector3(.79,.48,.399),"533929" if j%2 else "283b36",0.,baggage)
    for k in [-1,1]:
     block(Vector3(.24*k,0,0),Vector3(.049,.491,.41),"957148",0.,baggage)
     block(Vector3(.09*k,.284,0),Vector3(.027,.074,.022),BLACK,0.,baggage)
    block(Y*.317,Vector3(.21,.024,.038),BLACK,0.,baggage)
   for j in 10:
    var drift=game.mesh(world,Vector3((1.85+.22*sin(j))*side,.79,2.4-2.41*j),Vector3(.77+.24*sin(j),.25+.22*cos(j),2.46),mat("9fafbd"),2)
    drift.rotation.y=.061*side
   for j in 4:
    var line_x=side*(2.44+.07*j)
    block(Vector3(line_x,5.51-j*.11,-6.45),Vector3(.018,.021,19.),BLACK)
 for side in [-1,1]:
  # Armour-plated outer ramparts and cross-braced watch towers.
  block(Vector3(side*22.87,4.87,-18.54),Vector3(39.2,8.48,1.13),"404e55")
  for i in 11:
   var x=side*(3.46+i*2.86)
   block(Vector3(x,4.87,-17.83),Vector3(.26,8.66,.319),"252e31")
   block(Vector3(x,9.33,-18.1),Vector3(1.59,1.12,.89),"5b6666")
   for y in [2.4,6.3]:
    block(Vector3(x+1.35*side,y,-17.843),Vector3(.147,4.2,.119),"303839",side*.648)
  var tower=Vector3(side*5.45,0.,-17.26)
  block(tower+Y*6.11,Vector3(3.45,11.86,2.75),"435058")
  block(tower+Y*11.52,Vector3(4.1,2.5,3.52),"273235")
  for j in 5:
   block(tower+Vector3((j-2)*.706,11.69,1.779),Vector3(.54,.91,.082),"+ffc786" if j!=3 else "252e35")
  for y in [1.71,4.39,7.53,10.46,12.86]:
   block(tower+Y*y,Vector3(4.25,.214,3.58),"98a3a4")
  for j in 7:
   block(tower+Vector3(.0,4.12+j*.316,1.436),Vector3(2.67,.08,.1),"232f30")
  block(tower+Y*14.77,Vector3(.09,3.92,.1),EDGE)
  block(tower+Y*16.72,Vector3(.25,.23,.25),"+ff4028")
  # The two gate leaves slide home behind the train as it departs.
  var door=Node3D.new()
  world.add_child(door)
  doors.append(door)
  block(Vector3.ZERO,Vector3(3.46,6.72,.47),"344846",0.,door)
  for j in 9:
   block(Vector3(0,j*.751-3.,.259),Vector3(3.45,.086,.165),"75817d",0.,door)
  for j in [-1,1]:
   block(Vector3(0,j*1.54,.399),Vector3(.214,4.3,.145),BLACK,.79*side*j,door)
   block(Vector3(1.639*j,0.,.367),Vector3(.136,6.59,.138),"252829",0.,door)
  for j in 9:
   block(Vector3(-1.39+.34*j,-.06,.522),Vector3(.18,.44,.066),"d7a74f" if j%2 else BLACK,-.52,door)
  for j in 4:
   var w=Vector3(side*(4.17+j*1.68),2.71,-25.-2.*j)
   block(w,Vector3(5.,6.5+j,4.9),"42484d")
   for k in 4:block(w+Vector3(k-1.6,1.21,2.49),Vector3(.449,.736,.06),"+e69e60" if k%3 else "252621")
  flood(tower+Vector3(0,4.4,2.17),"ffa867",3.,7.6)
  block(Vector3(side*3.043,4.82,-16.73),Vector3(.218,5.74,.22),"27272a")
  for j in 4:block(Vector3(side*3.03,4.04+j*.876,-16.57),Vector3(.192,.55,.18),"+ff5c32")
 block(Vector3(0,8.53,-17.78),Vector3(8.69,2.5,1.51),"253336")
 for y in [7.6,9.5]:block(Vector3(0,y,-16.96),Vector3(8.28,.071,.18),"a99870")
 board("К А Р Ы М С К А Я",Vector3(0,8.48,-16.927),.843,"ffd694")
 board("ЗАБАЙКАЛЬЕ    /    ВОСТОЧНЫЕ ВОРОТА",Vector3(0,7.86,-16.915),.269,"b9cccd")
 for k in [-1,0,1]:
  block(Vector3(k*2.56,7.21,-16.99),Vector3(.81,.133,.3),"+ffce8f")
 flood(Vector3(0,6.16,-15.71),"ffcd8e",2.51,7.2)
 flood(Vector3(.13,2.95,-7.42),"a6d2fb",2.74,9.)
 if walkable:return
 var dust=CPUParticles3D.new()
 add_child(dust)
 dust.position=Vector3(0.,3.71,-10.)
 dust.amount=720
 dust.lifetime=3.4
 dust.preprocess=3.4
 dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents=Vector3(7.5,4.45,10.)
 dust.gravity=Vector3(-.25,-.98,0.)
 dust.direction=Vector3(-.62,-.52,0.)
 dust.initial_velocity_min=.37
 dust.initial_velocity_max=1.48
 dust.mesh=BoxMesh.new()
 dust.mesh.size=Vector3(.016,.03,.017)
 dust.mesh.material=mat("+adbed0")

func armour():
 for side in [-1,1]:
  piece(Vector3(0,2.52+1.09*side,0),Vector3(5.2,.66,.19),BLACK)
  piece(Vector3(0,2.52+.796*side,.1),Vector3(4.,.089,.165),PAINT)
  piece(Vector3(0,2.52+.763*side,.19),Vector3(3.28,.017,.024),BRASS)
  piece(Vector3(side*2.1,2.52,.045),Vector3(1.,2.,.18),PAINT)
  for j in 4:
   piece(Vector3(side*1.671,2.+j*.294,.171),Vector3(.111,.11,.08),BLACK)
   disk(Vector3(side*1.672,2.+j*.294,.223),.066,.042,EDGE)
  piece(Vector3(side*1.782,2.51,.188),Vector3(.057,1.52,.052),BRASS)
  for j in 5:
   piece(Vector3(side*1.624,1.95+j*.274,.171),Vector3(.106,.092,.032),"955323",0,Z*side*.44)
 for x in [-1.635,-.545,.545,1.635]:
  piece(Vector3(x,2.52,.031),Vector3(.081,1.61,.109),EDGE)
  for j in 6:disk(Vector3(x,1.876+.263*j,.1),.033,.056,BLACK)
 for n in 3:
  var x=(n-1)*SPACING
  var shutter_panel=Node3D.new()
  add_child(shutter_panel)
  shutter_panel.position=Vector3(x,3.289,-.041)
  panels.append(shutter_panel)
  for j in 12:
   piece(Vector3(0,-.064-.127*j,0),Vector3(1.065,.128,.088),"42504e" if j%3 else "526160",0,Vector3.ZERO,shutter_panel)
   piece(Vector3(0,-.118-.127*j,.057),Vector3(1.046,.012,.024),BLACK,0,Vector3.ZERO,shutter_panel)
  piece(Vector3(0,-1.47,.07),Vector3(1.05,.094,.084),"b77b35",0,Vector3.ZERO,shutter_panel)
  signals.append(piece(Vector3(x,3.257,.097),Vector3(.32,.048,.059),EDGE))
  lights.append(light(Vector3(x,3.136,.123),"ff5c35",0.,1.66))
 light(Vector3(0,3.46,1.47),"ffd09c",.86,4.1)
 light(Vector3(0,3.08,-.128),"b0d7ff",1.24,4.4)
 light(Vector3(0,2.21,-2.16),"ff8941",1.11,3.87)

func make_hud():
 add_child(monitor)
 monitor.layer=6
 var p=monitor.page()
 p.show()
 monitor.panel(p,0,0,1440,87,"08141aef")
 monitor.label(p,"name",43,9,865,32,17,monitor.GOLD).text="КАРЫМСКАЯ     /     ВОСТОЧНЫЕ ВОРОТА       •       ХВОСТ  30"
 monitor.label(p,"task",42,39,1065,38,23)
 monitor.label(p,"status",973,18,418,47,19,monitor.MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 monitor.panel(p,0,704,1440,106,"08141af2")
 for i in 3:
  var tab=monitor.panel(p,129+395*i,708,393,47,"243237")
  widgets.append(tab)
  monitor.label(tab,str(i),0,1,393,44,21,monitor.PALE,true)
  bars.append(monitor.panel(tab,0,43,0,4,monitor.GOLD))
 monitor.label(p,"help",0,755,1440,52,19,monitor.PALE,true)
 monitor.label(p,"notice",70,592,1300,81,23,monitor.PALE,true).add_theme_constant_override("outline_size",7)

func set_doors(opening):
 world.position.z=0.
 for i in 2:doors[i].position=Vector3((2*i-1)*(1.73+3.46*opening),4.09,-18.)

func restart():
 stage=0
 timer=0.
 failed=false
 paused=false
 shook=0.
 next_gap=0.
 pulling=false
 hit=false
 progress=0.
 held.fill(false)
 for i in 3:
  runners[i].hide()
  panels[i].scale.y=.001
  runners[i].rotation=Vector3.ZERO
  signals[i].material_override=mat(EDGE)
  lights[i].light_energy=0.
  bars[i].size.x=0.
  widgets[i].color=Color("22343a")
  monitor.write(str(i),["A","W","D"][i]+"     "+ZONES[i])
 set_doors(1.)
 story.start_sound(wind,"gatewind")
 game.voice.say("gate")
 monitor.write("notice","Орлов    /    С эстакады лезут на крышу! Дим, прикрой хвост!")
 advance(0.)

func input_key(k,down):
 for j in 3:
  if k in [KEYS[j],ARROWS[j]]:held[j]=down and not (paused or failed)
 if not down:return
 if k==KEY_V:
  game.switch_audio()
  for a in [wind,crash,impact_sound]:a.volume_db=game.vol+3.
 if k==KEY_TAB:
  game.voice.stream_paused=false
  game.main_menu()
  return
 if failed:
  if k in [KEY_R,KEY_ENTER]:restart()
  return
 if k==KEY_ESCAPE:
  paused=not paused
  for s in [wind,crash,impact_sound,game.voice,story.ambience]:s.stream_paused=paused
  held.fill(false)
  if not paused:monitor.write("notice","")

func advance(dt):
 if paused or failed:
  monitor.write("task","Заслонка сорвалась. Состав остался у ворот." if failed else "Пауза")
  monitor.write("notice","R    повторить оборону     •     Tab    меню" if failed else "Esc    продолжить     •     Tab    меню",monitor.RED if failed else monitor.PALE)
  monitor.write("help","Решения о пассажирах сохранены.")
  return
 var prev=timer
 timer+=dt
 shook=maxf(0.,shook-dt*3.)
 camera.position.y=2.52+.023*shook*sin(timer*73.)+.0032*sin(timer*4.8)
 camera.rotation.z=.012*shook*sin(timer*47.)
 if pulling:
  var departure_progress=minf(timer/4.2,1.)
  set_doors(1.-smoothstep(.15,.83,departure_progress))
  world.position.z=-29.*departure_progress*departure_progress
  for i in 3:
   var opened=smoothstep(.18,.62,departure_progress)
   panels[i].scale.y=maxf(.001,1.-opened)
   lights[i].light_energy=0.
   runners[i].hide()
  monitor.write("task","Ворота закрываются за составом.")
  monitor.write("status","ХВОСТ В БЕЗОПАСНОСТИ",monitor.MINT)
  monitor.write("notice","")
  monitor.write("help","Карымская остаётся позади.")
  if departure_progress>=1.:story.depart()
  return
 var lane=order[stage]
 var runner=runners[lane]
 var t=timer
 var elapsed=clampf(t/CONTACT,0.,1.)
 var dx=(lane-1)*SPACING
 var point=Vector3(dx*(1.+.84*(1.-elapsed))+.15*sin(t*4.3)*(1.-elapsed),0,lerpf(-17.7,-.584,elapsed))
 if next_gap>0.:
  next_gap-=dt
  runner.position.y-=dt*5. if lane!=1 else -dt*5.
  if next_gap<=0.:
   runner.hide()
   stage+=1
   timer=0.
   hit=false
   progress=0.
   held.fill(false)
   if stage==3:
    pulling=true
    story.start_sound(story.ambience,"depart")
  return
 if lane==1:
  point=Vector3(0,0,-.565)
  for stamp in [.4,1.07,1.68,2.23]:
   if prev<stamp and timer>=stamp:
    story.start_sound(impact_sound,"step")
    impact_sound.pitch_scale=.64
    shook=.33
 if not runner.visible:runner.move_runner(0.,point,Z,Vector3.ZERO)
 runner.show()
 runner.move_runner(dt,point,Z,Vector3.ZERO)
 if lane==1:
  # He hooks his legs on the roof lip and swings down outside the central pane.
  runner.rotation=Vector3(.04*sin(t*4.),0.,PI+.16*cos(t*4.7))
  runner.position.y=4.34-1.82*smoothstep(1.73,3.,t)
 var reaching=smoothstep(CONTACT-.43,CONTACT+.12,t)
 if reaching>0.:
  runner.position.y-=reaching*(.025+.055*sin(t*5.))
  runner.pose("Head",Vector3(.21*sin(t*5.),.21*cos(4.*t),.257*sin(t*2.)))
  runner.pose("Jaw",Vector3(.26+.16*sin(t*8.),0,0))
  for side in [1,-1]:
   var grip=Vector3(.247*side,-.26+.101*sin(t*5.+side),.411)
   runner.reach_arm(".L" if side==1 else ".R",grip,Vector3(.49*side,-.39,.14),Quaternion.from_euler(Vector3(-.91,.21*side,.16*side)))
 if t>=CONTACT and not hit:
  hit=true
  shook=1.
  story.start_sound(crash,"growl")
  crash.pitch_scale=[.89,1.19,.76][lane]
 var in_range=t>CONTACT-.48
 if stage>0 or t>3.74:monitor.write("notice","",monitor.PALE)
 if in_range and held[lane]:progress=minf(1.,progress+dt*.978)
 elif not held[lane]:progress=maxf(0.,progress-dt*.72)
 panels[lane].scale.y=maxf(.001,progress)
 bars[lane].size.x=393.*progress
 signals[lane].material_override=mat("+ff4a24" if in_range else "+ffd06a")
 lights[lane].light_energy=(.67+.29*sin(t*8.)) if in_range else .11
 widgets[lane].color=Color("863821" if in_range else "76512c")
 monitor.write("task","Удерживай "+["A","W","D"][lane]+"    •    Опусти штору" if in_range else "Шаги на крыше! Следи за центральным окном." if lane==1 else "Следи за окном. Жди красного сигнала.")
 monitor.write("status","СЕКЦИИ    %d / 3       •       %.1f с"%[stage,maxf(0.,DEADLINE-t)],monitor.RED if t>DEADLINE-2. else monitor.GOLD)
 monitor.write("help","Удерживай клавишу под заражённым     •     Можно использовать стрелки     •     Esc   пауза")
 if progress>=1.:
  next_gap=.46
  signals[lane].material_override=mat("+70dda5")
  lights[lane].light_energy=0.
  widgets[lane].color=Color("245844")
  monitor.write(str(lane),"ЗАКРЫТО")
  crash.pitch_scale=1.
  story.start_sound(crash,"slam")
  shook=1.
 elif t>=DEADLINE:
  failed=true
  wind.stop()
  game.voice.stop()
  crash.pitch_scale=1.
  story.start_sound(crash,"slam")
