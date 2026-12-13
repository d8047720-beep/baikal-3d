extends CanvasLayer

const GOLD="f2b865"
const PALE="eee9da"
const MINT="9ed5bc"
const FAINT="acbbbe"
const RED="ff8964"
const INK="0b1318ed"
var chapter
var view
var widgets={}
var marks=[]
var bars=[]
var report
var scan
var tuner

func panel(parent,x,y,w,h,tint):
 var o=ColorRect.new()
 parent.add_child(o)
 o.color=Color(tint)
 o.position=Vector2(x,y)
 o.size=Vector2(w,h)
 o.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return o

func label(parent,id,x,y,w,h,fs,c=PALE,center=false):
 var l=Label.new()
 parent.add_child(l)
 l.position=Vector2(x,y)
 l.size=Vector2(w,h)
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_color_override("font_color",Color(c))
 l.add_theme_font_size_override("font_size",fs)
 l.add_theme_color_override("font_shadow_color",Color("000000cb"))
 l.add_theme_constant_override("shadow_offset_y",2)
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 widgets[id]=l
 return l

func write(id,text,c=""):
 var l=widgets[id]
 if l.text!=text:l.text=text
 if c!="" and l.get_theme_color("font_color")!=Color(c):
  l.add_theme_color_override("font_color",Color(c))

func page():
 var p=Control.new()
 p.mouse_filter=Control.MOUSE_FILTER_IGNORE
 p.size=Vector2(1440,810)
 add_child(p)
 p.hide()
 return p

func make(story):
 chapter=story
 layer=5
 view=page()
 var p=panel(view,37,60,522,95,"0c141bbd")
 panel(p,0,0,3,95,GOLD)
 label(p,"index",20,9,472,24,15,GOLD)
 label(p,"task",20,33,500,31,20)
 label(p,"route",20,65,501,23,16,FAINT)
 label(view,"saved",984,44,414,30,16,MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 tuner=page()
 panel(tuner,0,0,1440,109,INK)
 label(tuner,"air",68,22,650,32,18,GOLD).text="14    /    СТОЛОВАЯ      •      РАДИОУЗЕЛ"
 label(tuner,"freq",66,46,540,53,33)
 label(tuner,"aircount",941,26,432,27,17,PALE).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 for j in 28:
  bars.append(panel(tuner,957+j*15,66,11,11,"313d40"))
 panel(tuner,0,661,1440,149,INK)
 label(tuner,"instruction",48,667,1344,83,22,PALE,true)
 label(tuner,"keys",44,751,1352,40,18,GOLD,true)
 scan=page()
 p=panel(scan,886,61,512,635,INK)
 panel(p,0,0,512,4,GOLD)
 label(p,"no",32,26,452,31,17,GOLD)
 label(p,"person",30,61,454,60,37)
 label(p,"bio",32,125,450,30,19,FAINT)
 panel(p,32,175,449,1,"445154")
 label(p,"asked",32,190,450,28,16,GOLD).text="ОПРОС    /    КОНВЕРТ"
 label(p,"reply",32,226,448,91,20).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label(p,"cold",32,333,450,25,16,GOLD).text="ХОЛОДОВАЯ ПРОБА"
 panel(p,32,376,447,5,"354748")
 scan_meter=panel(p,32,376,0,5,MINT)
 label(p,"test",32,393,450,58,19)
 panel(p,32,463,449,1,"445154")
 label(p,"beds",32,476,452,38,18)
 for j in 3:
  marks.append(panel(p,32+j*151,533,141,52,"253035"))
  label(marks[j],"decision"+str(j),0,0,141,52,16,PALE,true).text=["1   В вагон","2   Изолятор","3   Отказать"][j]
 label(p,"confirm",32,587,455,39,16,GOLD)
 label(scan,"help",52,48,742,38,19,GOLD).text="КАРЫМСКАЯ     /     ПОСТ 30"
 panel(scan,0,719,1440,91,INK)
 label(scan,"action",33,724,1374,76,21,PALE,true)
 report=page()
 panel(report,0,0,1440,810,"060c11ec")
 panel(report,193,99,4,595,GOLD)
 label(report,"report_kicker",236,95,1072,38,19,GOLD).text="АС–001    /    ПЕРЕГОН  01                                      ЧИТА II   —   КАРЫМСКАЯ"
 label(report,"result",232,143,1096,83,51)
 label(report,"summary",236,245,1080,63,22)
 panel(report,236,330,1006,1,"405057")
 for j in 3:
  label(report,"name"+str(j),236,343+47*j,400,40,21)
  label(report,"where"+str(j),675,343+47*j,558,40,20,FAINT)
 panel(report,236,502,1006,1,"405057")
 label(report,"letter",236,529,1080,91,23,PALE)
 label(report,"end",236,644,1080,56,19,GOLD).text="Enter    вернуться в поезд          M    главное меню          J    открыть итог в пути"
 hide()

var scan_meter

func show_mode(mode):
 view.visible=mode==""
 tuner.visible=mode=="radio"
 scan.visible=mode=="post"
 report.visible=mode=="report"

func guide(title,task,route,saved):
 write("index",title)
 write("task",task)
 write("route",route)
 write("saved",saved,RED if chapter.save_error else MINT)

func tune(freq,signal_level,found,msg,locked,playing):
 write("freq","%.1f  кГц"%freq)
 write("aircount","ЗАПИСАНО    %d / 2      •      СИГНАЛ    %d%%"%[found,roundi(signal_level*100)])
 for j in bars.size():
  bars[j].color=Color((MINT if locked else GOLD) if j<roundi(signal_level*bars.size()) else "354047")
 write("instruction",msg)
 write("keys","Идёт передача     •     Esc   отойти" if playing else "A / D   или колесо    частота          E    принять сигнал          Esc    отойти" if found<2 else "Обе записи в блокноте     •     E   вернуться в вагон")

func inspection(id,asked,readout,chosen,notice,speaking):
 var n=chapter.verdicts.size()
 write("no","ДОСМОТР     /     %02d   ИЗ   03        •        № %d"%[n+1,[613,472,385][id]])
 write("person",chapter.NAMES[id])
 write("bio",["Почта закрыта   •   ждёт с ночи","Сын на восточном берегу","Шёл пешком от моста"][id])
 write("reply",chapter.ANSWERS[id] if asked else "E    Спросить, сколько ложек сахара.")
 scan_meter.size.x=447.*readout
 if readout<1.:
  write("test","Удерживай пробел   •   %d%%\nНа холоде у заражённых светятся трещины."%roundi(100*readout),FAINT)
 else:
  var hot=chapter.sick==id
  write("test","Оранжевое свечение под кожей.\nНельзя пускать в общий вагон." if hot else "Свечения нет.\nМожно посадить в общий вагон.",RED if hot else MINT)
 var isolation="занят" if 2 in chapter.verdicts else "готов" if chapter.g.blanket==27 else "нужен плед"
 write("beds","Свободно мест    %d / 2         Изолятор    %s"%[2-chapter.verdicts.count(1),isolation])
 for j in 3:
  marks[j].color=Color("80552d" if chosen==j+1 else "273538")
 write("confirm","Enter    подтвердить     •     Esc    отменить" if chosen else "Выбери действие клавишей 1, 2 или 3")
 write("action",notice if notice else "E   опросить       Пробел   проверить       1 / 2 / 3   решить       Esc   отойти")

func outcome():
 var danger=chapter.infected_inside()
 var saved=3-chapter.verdicts.count(3)
 var kept=chapter.got_mail()
 var perfect=not danger and saved==3
 write("result","В тамбуре заражённый" if danger else "Всех троих взяли" if perfect else "Поезд тронулся")
 var status="Состав продолжает путь на восток."
 if danger:status="Анна закрыла тамбур. Питание восстановлено." if chapter.g.power else "Анна закрыла тамбур. Погас свет. Верни питание у щита в №25."
 write("summary",status+"\n"+("Бронештора выдержала." if chapter.incident==1 else "Сработала резервная заслонка.")+"     На борту новых пассажиров — %d."%saved)
 for j in 3:
  var id=chapter.order[j]
  var hot=chapter.sick==id
  var choice=chapter.verdicts[j]
  write("name"+str(j),chapter.NAMES[id])
  write("where"+str(j),["","В вагоне","В изоляторе","Остался на перроне"][choice]+("   /   заражён" if hot else "   /   здоров"),RED if hot and choice==1 else MINT if choice!=3 else FAINT)
 write("letter","Письмо Кристины   /   «Дим, помнишь наш маяк? Если столовая закроется,\nищи меня в старом доме связи. Твоя Кристина»." if kept else "Конверт остался в Карымской. В кармане только старое письмо.\nКристина ждала в столовой, у батареи.")
 if chapter.letter_car()==29:write("letter","Марк в вагоне №29. Я так и не спросил его про сахар.\nНужно поговорить, пока он не уснул.")
 if chapter.letter_car()==27:write("letter","Анна забрала вещи Марка в лазарет. Среди них был конверт.\nЗайти за ним в вагон №27.")
