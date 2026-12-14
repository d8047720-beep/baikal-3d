extends Control
# A weathered left-luggage slip, drawn at the same resolution as the HUD.
const INK=Color("423a31")
const RUST=Color("932f20")
const STAMP=Color("324e62ba")
const PAPER=Color("e0c895")
var pen=RandomNumberGenerator.new()

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(1440,810)

func line(x,y,w,h,tint=INK,stroke=1.):
 draw_line(Vector2(x,y),Vector2(x+w,y+h),tint,stroke,true)

func caption(s,x,y,fs,tint=INK):
 draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint)

func sketch(x,y,w,h):
 for j in 3:
  var offset=pen.randf_range(-1.65,1.65)
  line(x+offset,y,w+pen.randf_range(-3.,3.),h+offset,Color("912f21ae"),1.4)

func _draw():
 pen.seed=183
 draw_rect(Rect2(0,0,1440,810),Color("050a0ed8"))
 draw_set_transform(Vector2(289,186),-.027)
 draw_rect(Rect2(13,15,862,415),Color("0000007c"))
 draw_rect(Rect2(0,0,862,415),PAPER)
 for i in 650:
  var x=pen.randf_range(0,861)
  var y=pen.randf_range(0,414)
  line(x,y,minf(862.-x,pen.randf_range(1.,11.)),pen.randf_range(-1.,1.),Color("6b492926"))
 for i in 18:
  for x in [0,862]:draw_circle(Vector2(x,10+i*23),4.6,Color("2f2c22"))
 for i in 20:draw_circle(Vector2(627,13+i*20.55),2.28,Color("7e6648"))
 for y in [24,28,102,325,387]:line(29,y,801,0,INK,1.4)
 for y in [168,229,286]:line(30,y,570,0,Color("705d49"))
 caption("ЗАБАЙКАЛЬСКАЯ  Ж. Д.",39,61,24)
 caption("СТ.  КАРЫМСКАЯ     /     КАССА  2",39,88,16)
 caption("№  009417",419,76,29,RUST)
 caption("КВИТАНЦИЯ НА РУЧНУЮ КЛАДЬ",37,150,29)
 caption("Сдано",39,209,17)
 caption("КОНВЕРТ   •   1 МЕСТО",194,210,23)
 caption("Получатель",39,269,17)
 caption("ДМИТРИЙ     /     АС–001",194,270,23)
 caption("ОСОБАЯ ОТМЕТКА",39,313,14)
 caption("До востребования",203,313,18)
 caption("Форма КР–2      •      Выдать лично",39,366,17)
 caption("КОРЕШОК",666,77,22)
 caption("КАРЫМСКАЯ",675,366,17)
 # A child's lighthouse in red pencil on the counterfoil.
 for s in [-1,1]:
  sketch(738+s*18,192,s*23,101)
  sketch(738+s*28,180,-s*3,-31)
  sketch(738,124,s*35,24)
  sketch(738+s*39,149,s*56,12)
  sketch(738+s*39,147,s*43,-15)
  sketch(738+s*40,291,s*47,8)
 sketch(703,149,71,0)
 sketch(704,182,71,0)
 sketch(702,192,69,0)
 sketch(697,291,81,1)
 for i in 12:sketch(714-i*.45,213+i*2.,48.+i*.62,-15)
 for i in 6:sketch(732+i*2,292,0,-22)
 for i in 4:
  for j in 5:sketch(657+j*32,300.+i*5,29.,pen.randf_range(-3.,3.))
 draw_set_transform(Vector2(497,340),-.236)
 draw_rect(Rect2(-79,-24,172,49),STAMP,false,3.)
 caption("ПРИНЯТО", -62,9,25,STAMP)
 draw_set_transform(Vector2.ZERO)
 caption("Дима     /     «Наш маяк. Кристинка, ты и здесь его нарисовала…»",345,665,22,Color("e3dac7"))
 caption("E    или    Esc      убрать квитанцию",550,731,19,Color("ecb461"))
