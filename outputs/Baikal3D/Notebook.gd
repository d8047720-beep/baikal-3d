extends Control

var face=SystemFont.new()
var pen=SystemFont.new()
var ink=Color("302c28")
var red=Color("983b28")
var notes=""
var title=""
var weather=""

func _ready():
 size=Vector2(1440,810)
 mouse_filter=MOUSE_FILTER_IGNORE
 face.font_names=PackedStringArray(["Bahnschrift","Arial"])
 pen.font_names=PackedStringArray(["Segoe Print","Georgia"])
 hide()

func display(g,heading,body):
 g.pause_page("")
 g.modal.hide()
 notes=body
 title=heading
 weather="№%02d    %s       /       %s"%[g.car,g.TYPES[g.car],g.weather.label()]
 show()
 queue_redraw()

func _draw():
 draw_rect(Rect2(0,0,1440,810),Color("030507b5"))
 draw_set_transform(Vector2(720,405),-.024)
 for i in 12:
  draw_rect(Rect2(-426-i,-318-i,882+2*i,670+2*i),Color("0000000c"))
 draw_rect(Rect2(-452,-354,904,708),Color("542b1e"))
 draw_rect(Rect2(-443,-343,884,684),Color("9d805a"))
 draw_rect(Rect2(-438,-343,877,676),Color("ddc99f"))
 var rng=RandomNumberGenerator.new()
 rng.seed=15
 for i in 14000:
  var p=Vector2(rng.randf_range(-436,434),rng.randf_range(-342,330))
  draw_line(p,p+Vector2(3,1),Color("6b452513"))
 for i in 16:
  var y=-208+i*33
  draw_line(Vector2(-438,y),Vector2(438,y),Color("3b697746"),1.)
 for i in 21:
  var y=-312+i*31
  draw_circle(Vector2(-410,y),7,ink)
  draw_line(Vector2(-466,y+5),Vector2(-410,y),Color("201d18"),7,true)
  draw_line(Vector2(-465,y+3),Vector2(-410,y-2),Color("b49f78"),2,true)
 draw_line(Vector2(-360,-343),Vector2(-360,332),Color("aa482964"),2.)
 draw_string(face,Vector2(-336,-281),"АС–001      /      "+weather,HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)
 draw_string(pen,Vector2(-339,-222),title,HORIZONTAL_ALIGNMENT_LEFT,-1,30,red)
 draw_multiline_string(pen,Vector2(-336,-177),notes,HORIZONTAL_ALIGNMENT_LEFT,748,21,-1,ink)
 draw_string(face,Vector2(247,311),"J   /   Закрыть",HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)
