extends Control

const CUTS=[0.,2.5,6.1,9.5,16.,18.7,22.,24.6,27.,30.,33.,36.6,40.,42.7,44.55,46.,49.,52.,58.]
const SHOT=[7,7,12,7,4,16,11,1,14,15,5,8,18,3,9,17,3,13]
const SUB=[
 [2.74,"В Забайкалье при бурении вскрыли полость в вечной мерзлоте."],[6.26,"Ночную смену срочно подняли на поверхность."],
 [9.74,"У всех двенадцати горняков обнаружен неизвестный вирус."],[13.17,"Врачи называют его «Чёрная жила»."],
 [16.24,"Сначала темнеют пальцы. Потом кожа трескается."],[19.25,"На холоде они становятся агрессивнее."],
 [22.24,"Это запись с камеры наблюдения."],[24.1,"Ещё вчера этот человек сам пришёл в больницу."],
 [27.24,"Заражённые захватили мост. Трассы встали."],[29.68,"Эвакуация теперь только по железной дороге."],
 [33.24,"У нас в составе две котельные, лазарет, запас солярки."],[36.67,"Даже если обесточат всю область, мы поедем."],
 [40.24,"За моей спиной горит центр Читы."],[42.15,"Люди бегут к вокзалу."],[43.46,"Подождите, там кто-то на крыше!"],[45.42,""],
 [46.24,"Всем, кто нас слышит."],[47.87,"Последний эвакуационный поезд отправляется с первого пути."],[51.67,""],
 [52.24,"Дим, это я. Я на станции."],[54.42,"Ты только доберись, ладно?"],[56.55,""]]
var host
var reel
var audio=AudioStreamPlayer.new()
var monitor=ShaderMaterial.new()
var part=-1
var t=0.
var font=SystemFont.new()
var bold=SystemFont.new()
var skin=[]
var capture=false

func begin(intro):
 host=intro
 reel=host.menu.reel
 host.layer.add_child(self)
 size=Vector2(1440,810)
 font.font_names=PackedStringArray(["Bahnschrift","Arial"])
 bold.font_names=font.font_names
 bold.font_weight=800
 capture="--record-news" in OS.get_cmdline_user_args()
 var bg=ColorRect.new()
 bg.size=size
 monitor.shader=Shader.new()
 monitor.shader.code=FileAccess.get_file_as_string("res://broadcast.gdshader")
 bg.material=monitor
 bg.show_behind_parent=true
 add_child(bg)
 add_child(audio)
 audio.stream=host.game.voice.clip("bulletin")
 audio.volume_db=0 if host.game.vol>-50 else -80
 for obj in host.compartment.intruder.find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if mat is ShaderMaterial and mat.get_shader_parameter("reaction")!=null and mat.get_shader_parameter("reaction")>0.:skin.append([mat,mat.get_shader_parameter("reaction")])
 if DisplayServer.get_name()!="headless":audio.play()
 advance(0.)

func stop():
 audio.stop()
 for pair in skin:pair[0].set_shader_parameter("reaction",pair[1])
 for a in reel.figures:a.scale=Vector3.ONE
 reel.clear()
 hide()
 queue_free()

func advance(dt):
 t+=dt
 if not capture and audio.playing:t=audio.get_playback_position()+AudioServer.get_time_since_last_mix()
 if t>=58.:
  host.start()
  return
 var i=0
 while i+1<SHOT.size() and t>=CUTS[i+1]:i+=1
 if part!=i:
  for a in reel.figures:a.scale=Vector3.ONE
  part=i
  reel.display(SHOT[i])
  if i==1:reel.figures[0].hide()
  if i in [3,4,5]:host.compartment.noise.stop()
 var local=t-CUTS[i]
 reel.animate(dt,Vector2.ZERO)
 if i in [4,5]:
  for pair in skin:pair[0].set_shader_parameter("reaction",smoothstep(16.6,20.4,t))
 if i in [6,7]:
  var monster=reel.figures[0]
  monster.scale=Vector3.ONE*(.64+.36*smoothstep(22.,25.7,t))
 if i in [12,13,14] and host.game.ride.enabled:
  reel.view.rotation.z+=.017*sin(t*12.)
  reel.view.rotation.x+=.018*sin(t*6.)
 if i==16:reel.tick=local+2.
 if i not in [4,5]:reel.view.fov=reel.SHOTS[SHOT[i]][3]-local*1.14
 var tint=Vector3(.81,1.12,1.4) if i<6 else Vector3(.69,1.36,.98) if i<8 else Vector3(1.43,1.06,.86)
 monitor.set_shader_parameter("tint",tint)
 monitor.set_shader_parameter("glitch",1.-smoothstep(0.,.16,local))
 monitor.set_shader_parameter("elapsed",t)
 monitor.set_shader_parameter("flame",.92 if i==12 else .47 if i in [8,13] else 0.)
 monitor.set_shader_parameter("slide",1. if i==3 else 0.)
 monitor.set_shader_parameter("fade",(.16 if i==0 else .49 if i==17 else 1.)*smoothstep(0.,.4,t)*(1.-smoothstep(55.8,57.65,t)))
 queue_redraw()

func strip(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),Color(c))

func text(s,x,y,sz,c="ffffff",strong=false,center=false):
 var f=bold if strong else font
 var p=Vector2(x,y)
 if center:p.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
 draw_string(f,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("000000ab"))
 draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(c))

func _draw():
 if part<0:return
 if part==0:
  text("З А Б А Й К А Л Ь Е",720,391,31,"f6f1e7",true,true)
  text("Год назад",720,438,24,"c7cace",false,true)
 elif part<6:
  strip(58,54,102,49,"124d9b")
  text("24",109,92,42,"ffffff",true,true)
  text("ВОСТОК",177,90,29,"ffffff",true)
  strip(60,540,218,40,"b62024")
  text(["","ЗАБАЙКАЛЬЕ","ЗАБАЙКАЛЬЕ","ЛАБОРАТОРИЯ","ПЕРВЫЕ СЛУЧАИ","ПЕРВЫЕ СЛУЧАИ"][part],76,568,21,"ffffff",true)
  strip(60,580,1050,76,"092442ed")
  text("ЧП НА БУРОВОЙ № 7" if part<=2 else "ВИРУС «ЧЁРНАЯ ЖИЛА»" if part==3 else "ВРАЧИ НАЗВАЛИ СИМПТОМЫ",86,633,39,"ffffff",true)
 elif part<=7:
  text("КОРПУС 3     /     КАМЕРА 04",60,86,24)
  text("03:17:%02d"%int(t),1210,86,25)
  draw_circle(Vector2(1181,78),8,Color("fa2a17"))
  text("ЗАПИСЬ ИЗ АРХИВА БОЛЬНИЦЫ",62,641,22)
 elif part<=11:
  strip(54,58,192,43,"e2a72c")
  text("ЭФИР   8",73,90,29,"101419",true)
  strip(54,554,9,97,"e2a72c")
  strip(63,554,1036,97,"0b0e10e9")
  text("ДВА МЕСЯЦА НАЗАД" if part<=9 else "ЖЕЛЕЗНОДОРОЖНОЕ ДЕПО",84,586,19,"ffca5b",true)
  text("Выезд из города перекрыт" if part<=9 else "Автономные составы готовы к эвакуации",84,632,34,"ffffff",true)
 elif part<=16:
  strip(58,57,125,51,"aa1714")
  text("ЧИТА",74,94,34,"ffffff",true)
  strip(183,57,197,51,"181717dc")
  text("ПРЯМОЙ ЭФИР",203,91,21,"ffffff",true)
  strip(0,596,1440,68,"991611ee")
  text("СРОЧНО     /     ПРОРЫВ ПЕРИМЕТРА" if part<15 else "ЭВАКУАЦИЯ     /     ВОКЗАЛ ЧИТА II      •      ПУТЬ 1",60,642,32,"ffffff",true)
 elif t<56.6:
  text("КРИСТИНА     /     ГОЛОСОВОЕ СООБЩЕНИЕ",720,381,21,"f1e2c7",true,true)
  for j in 71:
   var a=3.+absf(sin(j*15.3+t*4.)*sin(j*3.1+t))*24.
   strip(440+j*8,437-a,3,a*2,"dbbd8c" if j<(t-52.)*16 else "81786b")
 var sub=""
 for entry in SUB:
  if t>=entry[0]:sub=entry[1]
 if sub!="":
  strip(0,697,1440,63,"020407bc")
  text(sub,720,739,27,"ffffff",false,true)
 if not capture and t<56.:text("Пробел   Пропустить",1198,792,18,"dededa")
