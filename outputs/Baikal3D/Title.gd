extends Control

var host
var page=0
var vignette=ShaderMaterial.new()
var cursor=Vector2.ZERO
var face=SystemFont.new()
var heavy=SystemFont.new()
var chalk=Color("e1e1d6")
var rust=Color("ed3e21")
var names={0:"Играть",6:"Выйти",8:"Настройки",9:"Назад",10:"Звук",11:"Покачивание"}

func setup(h):
 host=h
 face.font_names=PackedStringArray(["Bahnschrift","Arial"])
 face.font_weight=650
 heavy.font_names=PackedStringArray(["Impact","Arial"])
 heavy.font_weight=900
 var shade=ColorRect.new()
 shade.size=size
 shade.mouse_filter=MOUSE_FILTER_IGNORE
 vignette.shader=Shader.new()
 vignette.shader.code="""shader_type canvas_item;
 uniform float blackout;
 uniform sampler2D view:hint_screen_texture,filter_linear;
 void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 c=texture(view,uv).rgb;
 float rounded=smoothstep(.22,.72,length((uv-vec2(.65,.47))*vec2(.84,1.)));
 float n=fract(sin(dot(mod(FRAGCOORD.xy,400.)+floor(TIME*19.),vec2(12.73,78.91)))*2412.51);
 float edge=.97-.86*rounded;
 c*=edge*(.06+.94*smoothstep(.18,.57,uv.x));
 c=pow(c,vec3(1.09));
 COLOR=vec4(c*(1.-blackout)+vec3(.006,.011,.014)+.036*(n-.38),1.);
 }"""
 shade.material=vignette
 host.layer.add_child(shade)
 host.layer.move_child(shade,0)
 visibility_changed.connect(func():shade.visible=visible)
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type canvas_item;
 float noise(vec2 p){return fract(sin(dot(mod(p,300.),vec2(43.1,17.2)))*3123.43);}
 void fragment(){
 vec2 p=floor(FRAGCOORD.xy);
 float q=noise(p)*.49+noise(floor(p*.45))*.27+noise(floor(p*.11))*.24;
 float gouge=noise(vec2(floor(p.x*.8),floor(p.y*.012)));
 float wear=smoothstep(.71,.86,q+.12*step(.91,gouge));
 float scratch=step(.987,noise(vec2(floor(p.x+.12*p.y),floor(p.y*.009))));
 COLOR.a*=(1.-wear)*(1.-scratch*.77);

 COLOR.rgb*=.79+.31*q;
 }"""
 for i in 2:
  var logo=Label.new()
  logo.text=["DEATH","TRAIN"][i]
  logo.add_theme_font_override("font",heavy)
  logo.add_theme_font_size_override("font_size",174)
  logo.modulate=chalk
  logo.position=Vector2(103,69+i*145)
  logo.mouse_filter=MOUSE_FILTER_IGNORE
  logo.material=mat
  add_child(logo)
  logo.scale.x=421./maxf(1.,logo.get_minimum_size().x)
 open(0)

func open(which,selected=-1):
 page=which
 host.menu_order=[0,8,6] if page==0 else [10,11,9]
 host.select(host.menu_order[0] if selected<0 else selected)

func back():
 if page:open(0,page)

func pointer(e):
 cursor=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
 var row=floori((e.position.y-489.)/56.)
 if e.position.x<87 or e.position.x>518 or row<0 or row>=host.menu_order.size():return
 var id=host.menu_order[row]
 if id!=host.choice:host.select(id)
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:host.choose(id)

func line(t,x,y,sz,c):
 draw_string(face,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw():
 if not host:return
 if page:line("НАСТРОЙКИ",110,466,16,Color("beaaa0"))
 var y0=517.+host.menu_order.find(host.choice)*56.
 for i in 12:
  draw_circle(Vector2(111,y0),3+i*1.6,Color(1.,.06,.02,.023))
 draw_circle(Vector2(111,y0),4.3,rust,true,-1.,true)
 for row in host.menu_order.size():
  var id=host.menu_order[row]
  var y=489+row*56
  var active=host.choice==id
  var c=Color("fff6e9") if active else Color("a1a6a6")
  line(names[id].to_upper(),138 if active else 111,y+37,25,c)
  if id in [10,11]:line("Вкл" if (host.game.vol>-50 if id==10 else host.game.ride.enabled) else "Выкл",407,y+36,21,c)
 if page:line("Esc    Назад",111,733,16,Color("8b9495"))
