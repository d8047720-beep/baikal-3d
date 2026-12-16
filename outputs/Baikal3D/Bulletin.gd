extends Control

const END=168.
const CUTS=[0, 2.5, 6.56, 11.7, 16.39, 21.58, 25.3, 30.47, 36.74, 41.5, 45.57, 50.79, 55.28, 60.38, 64.67, 69.88, 74.75, 79.61, 84.01, 89.64, 94.48, 98.83, 104.53, 107.87, 111.49, 116.84, 120.7, 125.85, 130.38, 133.92, 138.09, 142.04, 148.88, 152.06, 155.33, 160.89]
const SHOT=[7, 7, 12, 6, 7, 14, 4, 16, 11, 1, 7, 15, 1, 18, 14, 12, 5, 10, 8, 0, 6, 19, 9, 17, 12, 13, 2, 8, 13, 3, 2, 6, 18, 3, 17, 13]
const TITLES=["", "ГОД НАЗАД", "БУРОВАЯ № 7", "СВИДЕТЕЛЬ", "ЛАБОРАТОРИЯ", "ПЕРВЫЕ СЛУЧАИ", "ПРИЁМНЫЙ ПОКОЙ", "ПРИЁМНЫЙ ПОКОЙ", "КАМЕРА 04", "КАМЕРА 04", "АПРЕЛЬ", "ПЕРВЫЕ МОРОЗЫ", "СЪЁМКА ПУТЕЙЦЕВ", "ЗА ДВОЕ СУТОК ДО ЭВАКУАЦИИ", "МОСТ ПОТЕРЯН", "ЭКСТРЕННЫЙ ВЫПУСК", "ДЕПО ЧИТЫ", "АС-001", "АС-001", "СВЯЗЬ С ЛИНИЕЙ", "СВЯЗЬ С ЛИНИЕЙ", "ПРАВИЛА ПОСАДКИ", "ЗАПИСЬ ИЗ ВАГОНА", "ЗАПИСЬ ИЗ ВАГОНА", "ПРИКАЗ ОБ ЭВАКУАЦИИ", "ДИМА   •   22 ГОДА", "ЛИЧНАЯ ЗАПИСЬ", "ЛИЧНАЯ ЗАПИСЬ", "ЛИЧНАЯ ЗАПИСЬ", "ПЕРВЫЙ РЕЙС", "КАРЫМСКАЯ", "ЛИЧНАЯ ЗАПИСЬ", "ПРЯМОЙ ЭФИР", "ПРЯМОЙ ЭФИР", "ЭВАКУАЦИЯ", "ГОЛОСОВОЕ СООБЩЕНИЕ"]
const SUB=[[2.68, "В Забайкалье при бурении вскрыли полость в вечной мерзлоте."], [6.3999999999999995, ""], [6.74, "Ночную смену подняли на поверхность. Все двенадцать человек в больнице."], [11.54, ""], [11.88, "Он мне куртку протянул."], [13.43, "Говорит, расстегни."], [14.71, "Я пальцев не чувствую."], [16.23, ""], [16.57, "У горняков обнаружили неизвестный вирус."], [19.2, "Врачи называют его «Чёрная жила»."], [21.419999999999998, ""], [21.76, "К этому часу сменщики уже разъехались по трём районам."], [25.14, ""], [25.48, "Сначала просто немеют руки."], [27.53, "Человек говорит с тобой, всё помнит."], [30.31, ""], [30.65, "А потом кисти чернеют."], [32.74, "Видите эти трещины?"], [34.54, "Они светятся изнутри."], [36.580000000000005, ""], [36.92, "Ночью отключили отопление."], [39.07, "И тут они все разом встали."], [41.34, ""], [41.68, "Вот этот..."], [42.67, "Он вчера сам сюда пришёл."], [45.410000000000004, ""], [45.75, "С потеплением нападения почти прекратились."], [48.52, "Людям разрешили вернуться домой."], [50.63, ""], [50.97, "Мы думали, они вымерли."], [52.47, "А они там, в шахтах, всё лето просидели."], [55.120000000000005, ""], [55.46, "Больших мало."], [56.31, "Я одного видел."], [57.29, "Он дверь с петель снял, как картонку!"], [60.220000000000006, ""], [60.56, "За ночь в Чите встали насосы."], [62.36, "Целые кварталы остались без тепла."], [64.51, ""], [64.85, "Заражённые захватили мост."], [66.55, "На трассе машины в три ряда. Развернуться негде."], [69.72, ""], [70.06, "Вертолёты забирают только раненых."], [72.08, "Остальных будут вывозить поездами."], [74.59, ""], [74.93, "Вот он, наш Байкал."], [76.26, "Тридцать вагонов."], [77.45, "Собирали из всего, что было."], [79.45, ""], [79.79, "Ставни сами варили."], [81.06, "А доски вон с первой зимы так и остались."], [83.85000000000001, ""], [84.19, "Две котельные, лазарет, запас солярки."], [86.68, "Свет во всей области вырубят, а мы поедем."], [89.48, ""], [89.82, "Посёлки у станций дают нам воду и топливо."], [92.57, "Мы им лекарства, запчасти."], [94.32000000000001, ""], [94.66, "Бросим их сегодня, завтра нам стрелку перевести будет некому."], [98.67, ""], [99.01, "На посадке просите снять перчатки."], [101.42, "Даже если он клянётся, что просто замёрз."], [104.37, ""], [104.71, "Слышишь?"], [105.17, "По крыше бегут."], [106.02, "На спуске с моста зацепились."], [107.71000000000001, ""], [108.05, "В тоннеле погаснет свет, держись за меня."], [110.38, "Дим, ты слышишь?"], [111.33, ""], [111.67, "Первая остановка, Карымская."], [113.53, "Дальше идём до закрытого депо за Борзёй."], [116.68, ""], [117.02, "Мне двадцать два."], [118.25, "Фамилии своей я так и не узнал."], [120.54, ""], [120.88, "Кристинку я в приюте встретил."], [123.15, "Рыжая такая."], [124.06, "Ей сейчас семнадцать."], [125.69, ""], [126.03, "Нас хотели разлучить."], [127.53, "А она взяла и сказала, что я её брат."], [130.22, ""], [130.56, "Я кивнул."], [131.34, "Так мы и стали семьёй."], [133.76, ""], [134.1, "Она уехала с первой группой."], [136.07, "Я остался грузить раненых."], [137.93, ""], [138.27, "Договорились встретиться в станционной столовой."], [141.22, "У батареи."], [141.88, ""], [142.22, "Если кто от неё придёт, спрошу, сколько сахара."], [145.7, "Две ложки."], [146.44, "Даже если осталась одна."], [148.72, ""], [149.06, "За моей спиной горит центр Читы!"], [150.75, "Люди бегут к вокзалу!"], [151.9, ""], [152.24, "Подождите..."], [153.05, "На крыше!"], [153.66, "Уходите оттуда!"], [155.17000000000002, ""], [155.51, "Всем, кто нас слышит!"], [156.76, "Последний эвакуационный поезд отправляется с первого пути!"], [160.73, ""], [161.07, "Дим?"], [161.42, "Это я. Я на станции."], [163.19, "Ты только доберись, ладно?"], [165.52, ""]]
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
const FILM_PATH:="res://OneFilm/deathtrain.ogv"
const FILM_MANIFEST:="res://OneFilm/activate.json"
const FILM_LEN:=90.0
const FILM_READY:="DEATH_TRAIN_ONEFILM_V1"
var film:VideoStreamPlayer
var film_bg:ColorRect
var film_elapsed:=0.0
var film_progress:=0.0
var film_idle:=0.0
var film_ended:=false
var film_status:="fallback"
var film_match:=false
var film_last_plate:ImageTexture

func movie_declared() -> bool:
 if capture or "--legacy-bulletin" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return false
 var spec:=FileAccess.open(FILM_MANIFEST,FileAccess.READ)
 if not spec or spec.get_length()>1024:return false
 var settings=JSON.parse_string(spec.get_as_text())
 if not settings is Dictionary:return false
 if settings.get("schema","")!=FILM_READY or settings.get("clip","")!="deathtrain.ogv":return false
 var duration=settings.get("duration",-1.)
 var count=settings.get("bytes",-1.)
 if typeof(duration) not in [TYPE_FLOAT,TYPE_INT] or absf(float(duration)-FILM_LEN)>.045:return false
 if typeof(count) not in [TYPE_FLOAT,TYPE_INT] or float(count)<10000.0 or float(count)>120000000.0:return false
 var local:=FileAccess.open(FILM_PATH,FileAccess.READ)
 if not local or local.get_length()!=int(count):return false
 film_match=settings.get("match_chita",false)==true
 return local.get_buffer(4).get_string_from_ascii()=="OggS"

func begin_film():
 film_bg=ColorRect.new()
 film_bg.color=Color.BLACK
 film_bg.size=size
 film_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(film_bg)
 var theora:=VideoStreamTheora.new()
 theora.file=FILM_PATH
 film=VideoStreamPlayer.new()
 film.stream=theora
 film.expand=true
 film.loop=false
 film.mouse_filter=Control.MOUSE_FILTER_IGNORE
 film.size=size
 film.buffering_msec=250
 add_child(film)
 film.finished.connect(func():film_ended=true)
 film_status="playing"
 set_film_muted(host.game.vol<-50)
 film.play()

func set_film_muted(is_muted:bool):
 if film!=null:film.volume_db=-80. if is_muted else 0.

func stop_film():
 if film!=null:
  film.stop()
  film.stream=null
  film.hide()
  film.queue_free()
  film=null
 if film_bg!=null:
  film_bg.hide()
  film_bg.queue_free()
  film_bg=null

func advance_film(dt:float):
 film_elapsed+=dt
 var progress:=film.stream_position
 if progress>film_progress+.001:
  film_progress=progress
  film_idle=0.
 else:
  film_idle+=dt
 # Capture the matching camera during its final hold, before a buffered decoder can jump directly to EOS.
 if film_match and film_last_plate==null and film_progress>=FILM_LEN-1.0 and not film_ended:
  var tex:=film.get_video_texture()
  if tex!=null:
   var plate:=tex.get_image()
   if plate!=null and not plate.is_empty():film_last_plate=ImageTexture.create_from_image(plate)
 if film_ended or (not film.is_playing() and film_elapsed>.4):
  if film_progress>=FILM_LEN-.55:
   film_status="completed"
   host.start(film_last_plate)
  else:
   film_status="fallback-short"
   stop_film()
   begin_legacy()
 elif (film_progress<.01 and film_elapsed>3.) or film_idle>3.0 or film_elapsed>FILM_LEN+7.:
  film_status="fallback-stalled"
  stop_film()
  begin_legacy()

func begin(intro):
 host=intro
 reel=host.menu.reel
 host.layer.add_child(self)
 size=Vector2(1440,810)
 font.font_names=PackedStringArray(["Bahnschrift","Arial"])
 bold.font_names=font.font_names
 bold.font_weight=800
 add_child(audio)
 capture="--record-news" in OS.get_cmdline_user_args()
 if movie_declared():
  begin_film()
  return
 begin_legacy()

func begin_legacy():
 t=0.
 part=-1
 var bg=ColorRect.new()
 bg.size=size
 monitor.shader=Shader.new()
 monitor.shader.code=FileAccess.get_file_as_string("res://broadcast.gdshader")
 bg.material=monitor
 bg.show_behind_parent=true
 add_child(bg)
 audio.stream=host.game.voice.clip("bulletin")
 audio.volume_db=0 if host.game.vol>-50 else -80
 for obj in host.compartment.intruder.find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if mat is ShaderMaterial and mat.get_shader_parameter("reaction")!=null and mat.get_shader_parameter("reaction")>0.:skin.append([mat,mat.get_shader_parameter("reaction")])
 if DisplayServer.get_name()!="headless":audio.play()
 advance(0.)

func stop():
 stop_film()
 audio.stop()
 for pair in skin:pair[0].set_shader_parameter("reaction",pair[1])
 for a in reel.figures:a.scale=Vector3.ONE
 reel.clear()
 hide()
 queue_free()

func advance(dt):
 if film!=null:
  advance_film(dt)
  return
 t+=dt
 if not capture and audio.playing:t=audio.get_playback_position()+AudioServer.get_time_since_last_mix()
 if t>=END:
  host.start()
  return
 var i=0
 while i+1<SHOT.size() and t>=CUTS[i+1]:i+=1
 if part!=i:
  for a in reel.figures:a.scale=Vector3.ONE
  part=i
  reel.display(SHOT[i])
  if i in [1,10]:reel.figures[0].hide()
  if i in [4,6,7]:host.compartment.noise.stop()
 var local=t-CUTS[i]
 reel.animate(dt,Vector2.ZERO)
 if i in [6,7]:
  for pair in skin:pair[0].set_shader_parameter("reaction",smoothstep(CUTS[6],CUTS[7]+1.,t))
 if i in [8,9]:
  var monster=reel.figures[0]
  monster.scale=Vector3.ONE*(.64+.36*smoothstep(CUTS[8],CUTS[9]+1.,t))
 if i in [32,33] and host.game.ride.enabled:
  reel.view.rotation.z+=.017*sin(t*12.)
  reel.view.rotation.x+=.018*sin(t*6.)
 if i==33:reel.tick=local+2.
 if i not in [6,7]:reel.view.fov=reel.SHOTS[SHOT[i]][3]-local*1.14
 var tint=Vector3(.81,1.12,1.4) if i<8 else Vector3(.69,1.36,.98) if i<10 else Vector3(1.43,1.06,.86)
 monitor.set_shader_parameter("tint",tint)
 monitor.set_shader_parameter("glitch",1.-smoothstep(0.,.16,local))
 monitor.set_shader_parameter("elapsed",t)
 monitor.set_shader_parameter("flame",.92 if i==32 else .47 if i in [13,33] else 0.)
 monitor.set_shader_parameter("slide",1. if i==4 else 0.)
 monitor.set_shader_parameter("fade",(.16 if i==0 else .49 if i==35 else 1.)*smoothstep(0.,.4,t)*(1.-smoothstep(END-2.,END-.35,t)))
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
 elif part<8:
  strip(58,54,102,49,"124d9b")
  text("24",109,92,42,"ffffff",true,true)
  text("ВОСТОК",177,90,29,"ffffff",true)
  strip(60,540,218,40,"b62024")
  text("ЗАБАЙКАЛЬЕ",76,568,21,"ffffff",true)
  strip(60,580,1050,76,"092442ed")
  text("ВИРУС «ЧЁРНАЯ ЖИЛА»" if part==4 else TITLES[part],86,633,39,"ffffff",true)
 elif part<=9:
  text("КОРПУС 3     /     КАМЕРА 04",60,86,24)
  text("03:17:%02d"%int(t-CUTS[8]),1210,86,25)
  draw_circle(Vector2(1181,78),8,Color("fa2a17"))
  text("ЗАПИСЬ ИЗ АРХИВА БОЛЬНИЦЫ",62,641,22)
 elif part<25:
  strip(54,58,192,43,"e2a72c")
  text("ЭФИР   8",73,90,29,"101419",true)
  strip(54,568,9,83,"e2a72c")
  strip(63,568,930,83,"0b0e10e9")
  text(TITLES[part],84,621,32,"ffffff",true)
 elif part<32:
  text(TITLES[part],65,86,24,"eed7ae",true)
 elif part<=34:
  strip(58,57,125,51,"aa1714")
  text("ЧИТА",74,94,34,"ffffff",true)
  strip(183,57,197,51,"181717dc")
  text("ПРЯМОЙ ЭФИР",203,91,21,"ffffff",true)
  strip(0,596,1440,68,"991611ee")
  text("СРОЧНО     /     ПРОРЫВ ПЕРИМЕТРА" if part<34 else "ЭВАКУАЦИЯ     /     ВОКЗАЛ ЧИТА II      •      ПУТЬ 1",60,642,32,"ffffff",true)
 elif t<END-1.6:
  text("КРИСТИНА     /     ГОЛОСОВОЕ СООБЩЕНИЕ",720,381,21,"f1e2c7",true,true)
  for j in 71:
   var a=3.+absf(sin(j*15.3+t*4.)*sin(j*3.1+t))*24.
   strip(440+j*8,437-a,3,a*2,"dbbd8c" if j<(t-CUTS[35])*71./(END-CUTS[35]-1.6) else "81786b")
 var sub=""
 for entry in SUB:
  if t>=entry[0]:sub=entry[1]
 if sub!="":
  strip(0,697,1440,63,"020407bc")
  text(sub,720,739,27,"ffffff",false,true)
 if not capture and t<END-2.:text("Пробел   Пропустить",1198,792,18,"dededa")
