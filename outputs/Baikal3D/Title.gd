extends Control

var host
var page=0
var cursor=Vector2.ZERO
var face=SystemFont.new()
var heavy=SystemFont.new()
var chalk=Color("f6ead4")
var rust=Color("dc4b23")
var rng=RandomNumberGenerator.new()
var names=["Начать рейс","Вагон №15","Осмотреть поезд","Вокзал Читы","Карымская","Продолжить","Выйти","Прогулка","Настройки","Назад","Звук","Покачивание","Дежурство"]
var logo=Label.new()

func setup(h):
 host=h
 face.font_names=PackedStringArray(["Bahnschrift","Arial"])
 face.font_weight=650
 heavy.font_names=PackedStringArray(["Impact","Arial"])
 heavy.font_weight=900
 var shade=TextureRect.new()
 shade.size=size
 shade.mouse_filter=MOUSE_FILTER_IGNORE
 var grad=GradientTexture2D.new()
 grad.gradient=Gradient.new()
 grad.gradient.colors=PackedColorArray([Color("050a0efa"),Color("050a0ed7"),Color("050a0e00")])
 grad.gradient.offsets=PackedFloat32Array([0.,.26,.66])
 grad.fill_to=Vector2(1,0)
 shade.texture=grad
 host.layer.add_child(shade)
 host.layer.move_child(shade,0)
 visibility_changed.connect(func():shade.visible=visible)
 logo.text="БАЙКАЛ"
 logo.add_theme_font_override("font",heavy)
 logo.add_theme_font_size_override("font_size",144)
 logo.modulate=chalk
 logo.position=Vector2(92,148)
 logo.mouse_filter=MOUSE_FILTER_IGNORE
 add_child(logo)
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type canvas_item;
 float noise(vec2 p){return fract(sin(dot(mod(p,300.),vec2(43.1,17.2)))*3123.43);}
 void fragment(){
 vec2 p=floor(FRAGCOORD.xy);
 float q=noise(p)*.49+noise(floor(p*.45))*.27+noise(floor(p*.11))*.24;
 COLOR.a*=1.-smoothstep(.77,.90,q);
 COLOR.rgb*=.79+.31*q;
 }"""
 logo.material=mat
 open(0)

func open(which,selected=-1):
 page=which
 host.menu_order=([0,12,7,8,6] if host.checkpoint.is_empty() else [5,0,12,7,8,6]) if page==0 else [1,2,3,4,9] if page==7 else [10,11,9]
 host.select(host.menu_order[0] if selected<0 else selected)

func back():
 if host.confirm_new:
  host.confirm_new=false
  queue_redraw()
 elif page:open(0,page)

func pointer(e):
 cursor=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
 var row=floori((e.position.y-365.)/55.)
 if e.position.x<87 or e.position.x>518 or row<0 or row>=host.menu_order.size():return
 var id=host.menu_order[row]
 if id!=host.choice:host.select(id)
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:host.choose(id)

func stroke(x,y,w,h,c):
 var points=PackedVector2Array()
 for i in 2:
  for j in 71:
   var u=float(j if i==0 else 70-j)/70.
   points.append(Vector2(x+u*w,y+h*i-u*3.+rng.randf_range(-1.,1.)*(1.+5.*u*u*u)))
 draw_colored_polygon(points,c)
 for j in 96:
  var u=rng.randf()
  var a=Vector2(x+w-30.+rng.randf_range(-10,32),y+h*u-3.)
  draw_line(a,a+Vector2(rng.randf_range(3.,41.),-1),c,.86)

func line(t,x,y,sz,c):
 draw_string(face,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw():
 if not host:return
 rng.seed=177
 var center=Vector2(153,110)
 for side in [-1,1]:
  for j in 3:
   draw_line(center+Vector2(side*21,-9+j*8),center+Vector2(side*(55-j*10),-9+j*8),rust,5)
 draw_arc(center,16.,0.,TAU,40,rust,4.,true)
 for i in 8:draw_line(center,center+Vector2(14,0).rotated(i*PI/4.),rust,2,true)
 draw_circle(center,6,rust)
 line("А С – 0 0 1",230,119,24,chalk)
 if page:line(names[page].to_upper(),100,343,17,Color("d79d71"))
 for row in host.menu_order.size():
  var id=host.menu_order[row]
  var y=365+row*55
  var active=host.choice==id
  if active:stroke(91,y+6,339,46,Color("ba381c"))
  var t=names[id]
  if id==0 and host.confirm_new:t="Начать заново?"
  var c=Color.WHITE if active else Color("cdcac1")
  line(t,109,y+38,27,c)
  if id in [10,11]:line("Вкл" if (host.game.vol>-50 if id==10 else host.game.ride.enabled) else "Выкл",351,y+36,21,c)
 if host.confirm_new:line("После посадки старое сохранение будет заменено.",100,712,18,chalk)
 line("Esc    Назад" if page or host.confirm_new else "ЧИТА     —     КАРЫМСКАЯ",100,749,16,Color("b1aca1"))
