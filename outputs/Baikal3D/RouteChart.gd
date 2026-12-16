extends Control

const PLACES=[
 "Чита|Атамановка|Маккавеево|Дарасун|Кадахта|Карымское|Кайдалово|Урульга|Зубарево|Размахнино|Солнцевая|Казаново|Шилка|Холбон|Апрелково|Бишигино|Приисковый|Бянкино|Куэнга|Укурей|Чернышевск|Алеур|Бушулей|Жирекен|Аксёново-Зиловское|Ульякан|Урюм|Сбега|Ксеньевка|Могоча|Таптугары|Амазар|Жанна",
 "Ерофей Павлович|Сгибеево|Уруша|Мадалан|Тахтамыгда|Сковородино|Большой Невер|Талдан|Гудачи|Гонжа|Магдагачи|Дактуй|Тыгда|Чалганы|Ушумун|Сиваки|Петруши|Шимановск|Селеткан|Ледяная|Бузули|Юхта|Усть-Пёра|Свободный|Арга|Серышево|Украина|Белогорск|Возжаевка|Поздеевка|Екатеринославка|Завитинск|Бурея|Домикан|Архара|Татакан|Урил|Кундур|Ядрин",
 "Облучье|Кимкан|Известковый|Биракан|Тёплое Озеро|Лондоко|Будукан|Бира|Биробиджан|Смидович|Ольгохта|Волочаевка-1|Дежнёвка|Николаевка|Приамурский",
 "Хабаровск|Корфовский|Кругликово|Переяславка|Хор|Дормидонтовка|Вяземский|Аван|Котиково|Розенгартовка|Бойцово|Бикин",
 "Лучегорск|Губерово|Эбергард|Дальнереченск|Лазо|Прохаско|Филаретовка|Лесозаводск|Кабарга|Авдеевка|Сунгач|Свиягино|Спасск-Дальний|Черниговка|Халкидон|Сибирцево|Ипполитовка|Лимичёвка|Уссурийск|Барановский|Раздольное|Кипарисово|Сиреневка|Вольно-Надеждинское|Владивосток"]
const PAPER=Color("f1e4c5")
const GOLD=Color("e9b86c")
const JADE=Color("86dfc2")
const DIM=Color("9fb3ac")
const INK=Color("101c1d")
const VIEW=Vector2(1440,810)
const OVERVIEW=[1,6,30,39,61,81,88,99,124]
const MAJOR=[1,124,6,88,30,61,81,39,99,13,118,21,34,44,51,57,65,68,73,94,100,103,107,112]
var places=[""]
var progress=0.
var previous_mouse
var atlas
var track=PackedVector2Array()
var stations=[]
var rivers=[]
var zoom=1.
var offset=Vector2.ZERO
var dragging=false
var cursor=Vector2(-1,-1)
var occupied=[]
var train
var watch
var font=ThemeDB.fallback_font

func _init():
 hide()
 size=VIEW
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for row in PLACES:places.append_array(row.split("|"))
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://rail.json"))
 for p in data[0]:track.append(Vector2(p[0],p[1]))
 for row in data[2]:
  var river=PackedVector2Array()
  for p in row[1]:river.append(Vector2(p[0],p[1]))
  rivers.append([row[0],river])
 stations=[0]
 for index in data[1]:stations.append(int(index))
 assert(places.size()==125 and stations.size()==places.size())

func open(at):
 if atlas==null:
  var im=Image.new()
  im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://region.png"))
  im.generate_mipmaps()
  atlas=ImageTexture.create_from_image(im)
 previous_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 progress=clampf(at,0.,5.99)
 var n=mini(6,int(progress)+1)
 var section=Curve2D.new()
 for i in range(stations[n],stations[n+1]+1):section.add_point(track[i])
 train=section.sample_baked((progress-n+1)*section.get_baked_length())
 dragging=false
 zoom=1.
 offset=Vector2.ZERO
 cursor=Vector2(-1,-1)
 show()
 queue_redraw()

func bound():
 offset=offset.clamp(VIEW*(1.-zoom),Vector2.ZERO)
 queue_redraw()

func magnify(p,factor):
 var next=clampf(zoom*factor,1.,64.)
 offset=p-(p-offset)*next/zoom
 zoom=next
 bound()

func action(e,key):
 if key in [KEY_ESCAPE,KEY_E,KEY_M]:
  hide()
  Input.mouse_mode=previous_mouse
  return
 if key in [KEY_EQUAL,KEY_KP_ADD]:magnify(VIEW*.5,1.5)
 if key in [KEY_MINUS,KEY_KP_SUBTRACT]:magnify(VIEW*.5,1./1.5)
 if key==KEY_0:magnify(VIEW*.5,.01)
 if key==KEY_SPACE:
  zoom=26.
  offset=VIEW*.5-train*zoom
  bound()
 if e is InputEventMouse:
  cursor=e.position
  queue_redraw()
 if e is InputEventMouseMotion and dragging:
  offset+=e.relative
  bound()
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:dragging=e.pressed
  if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP:magnify(cursor,1.38)
  if e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN:magnify(cursor,1./1.38)

func screen(p):
 return offset+p*zoom

func text_at(p,t,fs,c):
 draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,5,INK)
 draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func mark(p,t,fs,c,forced=false):
 var sz=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
 for shift in [Vector2(11,-sz.y-4),Vector2(-sz.x-11,-sz.y-4),Vector2(11,5),Vector2(-sz.x-11,5),Vector2(-sz.x*.5,-sz.y-15),Vector2(-sz.x*.5,15)]:
  var box=Rect2(p+shift,sz)
  if not Rect2(10,74,1420,678).encloses(box):continue
  if not forced and occupied.any(func(r):return r.intersects(box.grow(4))):continue
  occupied.append(box)
  text_at(box.position+Vector2(0,font.get_ascent(fs)),t,fs,c)
  return

func _draw():
 if not atlas:return
 draw_texture_rect(atlas,Rect2(offset,VIEW*zoom),false)
 var step=90.*zoom
 while step>150.:step*=.5
 for i in 18:
  var x=fposmod(offset.x,step)+step*i
  var y=fposmod(offset.y,step)+step*i
  draw_line(Vector2(x,0),Vector2(x,810),Color("b8d2ba16"))
  draw_line(Vector2(0,y),Vector2(1440,y),Color("b8d2ba16"))
 for row in rivers:
  if row[0]>7 and zoom<2.:continue
  var water=PackedVector2Array()
  for p in row[1]:water.append(screen(p))
  draw_polyline(water,Color("69a0b685"),clampf(1.7-row[0]*.15+zoom*.08,.7,4.),true)
 if zoom<1.6:
  for row in [[346,491,"ЗАБАЙКАЛЬСКИЙ КРАЙ"],[600,300,"АМУРСКАЯ ОБЛАСТЬ"],[827,546,"ЕАО"],[822,307,"ХАБАРОВСКИЙ КРАЙ"],[889,640,"ПРИМОРЬЕ"],[542,609,"К  И  Т  А  Й"],[1067,615,"Японское море"]]:
   text_at(screen(Vector2(row[0],row[1])),row[2],15,DIM)
 var path=PackedVector2Array()
 for p in track:path.append(screen(p))
 draw_polyline(path,INK,7.,true)
 draw_polyline(path,GOLD,3.5,true)
 var current=screen(train)
 var hover=0
 var nearest=13.
 occupied.clear()
 for id in range(1,125):
  var p=path[stations[id]]
  if not Rect2(Vector2.ZERO,VIEW).has_point(p):continue
  if zoom<1.6 and id not in OVERVIEW:continue
  if zoom<2.2 and id not in MAJOR:continue
  var d=cursor.distance_to(p)
  if d<nearest:
   nearest=d
   hover=id
  var major=id in MAJOR
  var radius=5 if major else 3
  draw_circle(p,radius+2,INK)
  draw_circle(p,radius,JADE if id<=progress+1 else GOLD)
  occupied.append(Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.))
 if zoom>2.5:
  mark(path[stations[87]].lerp(path[stations[88]],.5),"Амур • Хабаровский мост",16,JADE)
 if hover:
  var p=path[stations[hover]]
  draw_circle(p,7,PAPER)
  mark(p,places[hover],21,JADE,true)
 var ids=OVERVIEW if zoom<1.6 else MAJOR.duplicate()
 if zoom>=2.2:
  for i in range(1,125):
   if i not in MAJOR:ids.append(i)
 for id in ids:
  var p=path[stations[id]]
  if id==hover or not Rect2(Vector2.ZERO,VIEW).has_point(p):continue
  var big=id in [1,6,88,124]
  mark(p,places[id],21 if big else 17 if id in MAJOR else 15,PAPER if not big else GOLD)
 draw_circle(current,15,Color("79ffca55"))
 draw_circle(current,10,INK)
 draw_circle(current,7,JADE)
 draw_circle(current,3,INK)
 draw_rect(Rect2(0,0,1440,67),Color("0c191af5"))
 draw_rect(Rect2(0,760,1440,50),Color("0c191af5"))
 text_at(Vector2(31,44),"Чита   —   Владивосток",27,PAPER)
 var n=1+int(progress)
 text_at(Vector2(886,42),"●   "+places[n]+"   →   "+places[n+1],20,JADE)
 text_at(Vector2(32,792),"Колесо   масштаб     •     ЛКМ   перемещение     •     Пробел   к поезду     •     0   весь путь     •     Esc   закрыть",17,DIM)
 text_at(Vector2(1202,792),"Natural Earth / GeoNames",14,DIM)

 if watch and watch.wave.busy():
  draw_rect(Rect2(119,684,1202,64),INK)
  for i in 31:
   var p=Vector2(133+38*i,695)
   draw_rect(Rect2(p,Vector2(35,40)),Color("b03425") if watch.wave.sectors.has(i) else Color("273839"))
   text_at(p+Vector2(6,26),"%02d"%i,16,PAPER)
   if i==watch.game.car:draw_rect(Rect2(p,Vector2(35,40)),JADE,false,2)
 if watch and watch.story.data.outcome in ["letter","manifest"]:
  text_at(Vector2(50,101),watch.story.OUTCOMES[watch.story.data.outcome],18,GOLD)
