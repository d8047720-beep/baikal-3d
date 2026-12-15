extends Control

var host
var page=0
var reel=preload("res://Reel.gd").new()
var browsing=false
var draft=[]
var message=""
var logos=[]
var base=Vector2(111,489)
var mark=0
var banner=false
var wide=false
var accent=Color.WHITE
var book=SystemFont.new()
var slab=SystemFont.new()
var type=SystemFont.new()
var pick=0
var vignette=ShaderMaterial.new()
var cursor=Vector2.ZERO
var face=SystemFont.new()
var heavy=SystemFont.new()
var chalk=Color("e1e1d6")
var rust=Color("ed3e21")
var names={14:"Персонажи",13:"Продолжить",0:"Играть",6:"Выйти",8:"Настройки",9:"Назад",10:"Звук",11:"Покачивание",12:"Виды меню   F3"}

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
 uniform float side;
 uniform float grade;
 uniform float letterbox;
 uniform float gain=1.;
 uniform float grain;
 uniform vec3 tone;
 uniform vec3 second;
 uniform sampler2D view:hint_screen_texture,filter_linear;
 void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 c=texture(view,uv).rgb;
 float h=side==1.?1.-uv.x:uv.x;
 float l=dot(c,vec3(.2126,.7152,.0722));
 if(grade==1.)c=mix(tone,second,smoothstep(.058,.82,l));
 if(grade==2.)c=mix(c*second,vec3(l)*second,.4)+tone*l*l;
 if(grade==3.)c=mix(tone,second,smoothstep(.21,.56,l))+.118*l;
 if(grade==4.)c=mix(c,vec3(l),.69)*second*(.87+.13*sin(FRAGCOORD.y*2.7+TIME*4.));
 if(grade==5.)c=mix(tone,second,smoothstep(.0,.48,1.-l));
 c*=gain;
 float rounded=smoothstep(.22,.72,length((vec2(h,uv.y)-vec2(.62,.47))*vec2(.84,1.)));
 float n=fract(sin(dot(mod(FRAGCOORD.xy,400.)+floor(TIME*19.),vec2(12.73,78.91)))*2412.51);
 float edge=.97-.86*rounded;
 float overlay=.06+.94*smoothstep(.16,.56,h);
 if(side==2.)overlay=.09+.91*smoothstep(.25,.55,uv.y);
 if(side==3.)overlay=.08+.92*smoothstep(.18,.49,1.-uv.y);
 c*=edge*overlay;
 if(letterbox>0. && abs(uv.y-.5)>.431)c=vec3(0.);
 c=pow(c,vec3(1.09));
 COLOR=vec4(c*(1.-blackout)+vec3(.006,.011,.014)+grain*(n-.38),1.);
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
 book.font_names=PackedStringArray(["Georgia","Times New Roman"])
 book.font_weight=700
 slab.font_names=PackedStringArray(["Arial Black","Arial"])
 slab.font_weight=900
 type.font_names=PackedStringArray(["Consolas","Courier New"])
 type.font_weight=700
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
  logos.append(logo)
 reel.setup(host)
 open(0)

func open(which,selected=-1):
 page=which
 host.menu_order=[0,8,6] if page==0 else [10,11,14,12,9]
 if page==0 and preload("res://Checkpoint.gd").fetch()!=null and ("--script" not in OS.get_cmdline_args() or host.get_tree().has_meta("load_duty") or "--resume-test" in OS.get_cmdline_user_args()):
  host.menu_order.push_front(13)
 arrange(reel.index)
 host.select(host.menu_order[0] if selected<0 else selected)

func back():
 if page:open(0,page)

func pointer(e):
 cursor=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
 var row=floori((e.position.y-base.y)/56.)
 if wide:row=floori((e.position.x-base.x)/230.)
 if e.position.x<base.x-18 or e.position.x>base.x+(230*host.menu_order.size() if wide else 404) or row<0 or row>=host.menu_order.size():return
 if wide and absf(e.position.y-base.y-28)>28:return
 var id=host.menu_order[row]
 if id!=host.choice:host.select(id)
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:host.choose(id)

func line(t,x,y,sz,c):
 draw_string(face,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

# Placement, typography, colour treatment, highlights, shadows, paper, accent, exposure, bars.
const LOOKS=[
 [0,0,2,"9dc0d7","18374a","e2e8de","f24a26",1.3,1],
 [0,1,1,"f55031","0e0203","efe2c8","ed452a",1.56,0],
 [0,1,2,"f4c38f","352617","f8ecd5","d99047",1.18,0],
 [3,0,3,"ed5329","170e0a","f6dec1","ff6433",1.3,0],
 [0,3,4,"9bc4bd","000000","c7ddca","ce5731",1.54,0],
 [2,2,1,"ddd4b5","090e12","fb6739","f2dcc2",1.55,0],
 [0,3,2,"e4a95c","50391c","f0c183","f7daaa",1.5,1],
 [1,1,1,"9fc9d0","051119","d5e1df","d95233",1.29,0],
 [2,0,2,"ff7960","420e08","e1d3bb","fc3922",1.45,0],
 [0,0,1,"bcdef7","030510","e3e7e3","cb3823",1.66,1],
 [1,2,2,"e47145","402415","edce9a","ee4d21",1.5,0],
 [1,1,2,"96acc4","1a3033","f8f6df","e95233",1.38,1],
 [3,3,4,"98ccad","132720","bbdfb3","e2cb79",1.5,0],
 [1,1,0,"f4c9a5","432916","fff0ce","d89962",1.16,0],
 [1,0,2,"de9b83","4a221c","f21e17","f4e3cd",1.48,1],
 [0,2,2,"cedaea","063059","ece4d6","eb441f",1.47,0],
 [0,0,3,"e22e1a","100101","fa3f20","f3ede6",1.42,0],
 [3,2,1,"f2bd79","0c0c10","f5e1c0","f03b19",1.57,1],
 [2,1,2,"deb097","44180a","f2e7d0","ffa14f",1.42,1],
 [1,3,1,"bdd0df","000b10","e2eceb","e24d26",1.5,0]]
const OLD=[0,0,0,"eeeeee","000000","e1e1d6","ed3e21",1.,0]

func arrange(id):
 if logos.is_empty():return
 var treatment=LOOKS[id] if id>=0 else OLD
 if id in reel.DEFAULTS:id=0
 var spec=LOOKS[id] if id>=0 else OLD
 var side=spec[0] if not page else 0
 wide=side>=2
 mark=spec[1]
 accent=Color(spec[6])
 var shade=Color(treatment[4])
 var high=Color(treatment[3])
 for pair in [["side",side],["grade",treatment[2]],["gain",treatment[7]],["grain",.066 if mark==3 else .039],["letterbox",spec[8]],["tone",Vector3(shade.r,shade.g,shade.b)],["second",Vector3(high.r,high.g,high.b)]]:
  vignette.set_shader_parameter(pair[0],pair[1])
 var left=890 if side==1 else 105
 base=Vector2(395,209 if side==2 else 657) if wide else Vector2(left+6,389 if page else 489)
 for i in 2:
  var label=logos[i]
  var font=[heavy,book,slab,type][mark]
  label.add_theme_font_override("font",font)
  var sz=[174,122,129,150][mark]
  label.add_theme_font_size_override("font_size",sz)
  var width=437 if not wide else 325
  label.reset_size()
  var scale_y=(.61 if wide else 1.)*(1.17 if mark in [1,2] else 1.)
  label.scale=Vector2(width/maxf(1.,label.get_minimum_size().x),scale_y)
  var loc=Vector2(left,86+i*(146 if mark==0 else 126))
  if wide:loc=Vector2(380+i*347,76 if side==2 else 533)
  label.position=loc
  label.modulate=Color(spec[5]) if i==0 or id in [-1,2,4,7,9,13,16,18] else accent
 if not page and host.menu_order.size()==4:base-=Vector2(115,0) if wide else Vector2(0,46)
 queue_redraw()

func _draw():
 if not host:return
 var pos=base
 if not page:
  var id0=0 if reel.index in reel.DEFAULTS else reel.index
  var x0=pos.x
  if id0 in [0,10,15]:
   var start=Vector2(x0,432)
   for i in 12:
    var a=start+Vector2(12*i,0)
    draw_line(a,a+Vector2(6,-11),accent,5.,true)
  if id0==5:
   for direction in [-1,1]:
    var a=Vector2(720+direction*370,140)
    for j in 3:
     var b=a+Vector2(0,8*j)
     draw_line(b,b+Vector2(direction*(82-19*j),0),accent,4)
  if id0 in [4,6,19]:
   for i in 57:
    var a=Vector2(x0+i*7,403)
    draw_line(a,a-Vector2(0,20 if i%7==0 else 8),Color("aaada78c"),1.5)
   draw_line(Vector2(x0+184,379),Vector2(x0+184,411),Color("e94020"),3)
  if id0 in [2,7,11,13]:
   var center=Vector2(x0+206,393)
   for dir in [-1,1]:
    draw_line(center+Vector2(19*dir,0),center+Vector2(209*dir,0),Color("c5b9a69a"),1.)
    draw_line(center+Vector2(0,6),center+Vector2(10*dir,0),accent,1.5,true)
    draw_line(center-Vector2(0,6),center+Vector2(10*dir,0),accent,1.5,true)
  if id0==12:
   for x in [57,1383]:
    for y in [55,689]:
     var a=Vector2(x,y)
     draw_line(a,a+Vector2(33*sign(720-x),0),chalk,2)
     draw_line(a,a+Vector2(0,33*sign(405-y)),chalk,2)
   draw_circle(Vector2(90,90),6,Color("d6422d"))
   line("REC    01",110,97,18,chalk)
   for k in [0,1]:
    var d=Vector2(1-k,k)
    draw_line(Vector2(720,405)-d*17,Vector2(720,405)+d*17,chalk,1)
  if id0==9:
   for i in 3:
    var a=Vector2(118,428+i*6)
    draw_line(a,a+Vector2(408-i*60,0),Color("c1cfd9ab"),2)

 if page:line("НАСТРОЙКИ",pos.x,pos.y-18,15,accent)
 var active=host.menu_order.find(host.choice)
 if browsing:active=0
 for row in host.menu_order.size():
  var id=host.menu_order[row]
  var start=pos+Vector2(230*row if wide else 0,0 if wide else 56*row)
  var x=start.x
  var y=start.y+37
  var c=Color("fff6e9") if active==row else Color("b5b8b7")
  if active==row:
   if mark==0:
    for j in 12:draw_circle(Vector2(x,y-9),3+j*1.6,Color(1.,.06,.02,.023))
    draw_circle(Vector2(x,y-9),4.3,accent,true,-1.,true)
   elif mark==1:
    draw_colored_polygon(PackedVector2Array([Vector2(x-8,y-9),Vector2(x,y-14),Vector2(x+8,y-9),Vector2(x,y-4)]),accent)
    draw_line(Vector2(x-33,y-9),Vector2(x,y-9),accent,1.)
   elif mark==2:
    draw_rect(Rect2(x-6,y-23,5,26),accent)
    draw_rect(Rect2(x+2,y-23,2,26),accent)
   else:line(">",x-3,y,25,accent)
  var label=names[id].to_upper() if mark!=1 else names[id]
  var shift=24 if active==row or wide else 0
  draw_string([face,book,face,type][mark],Vector2(x+shift+1,y+2),label,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("000000af"))
  draw_string([face,book,face,type][mark],Vector2(x+shift,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,24,c)
  if id==14:line(["Эко","Средне","Высоко"][host.game.character_quality],x+282,y,19,c)
  if id in [10,11]:line("Вкл" if (host.game.vol>-50 if id==10 else host.game.ride.enabled) else "Выкл",x+310,y,20,c)
 if page:line("Esc    Назад",pos.x,717,16,Color("abb3b4"))
 if browsing:
  draw_rect(Rect2(0,735,1440,75),Color("080b0ef9"))
  line("%02d   /   20     %s"%[pick+1,reel.NAMES[pick]],38,780,23,chalk)
  line("←",431,781,25,chalk)
  line("→",509,781,25,chalk)
  line(("Убрать" if pick in draft else "Выбрать")+"   %d/5"%draft.size(),620,780,21,Color("ffc091"))
  line("Сохранить",936,780,21,chalk if draft.size()==5 else Color("747879"))
  line("Esc   Отмена",1221,780,20,chalk)
  if message!="":line(message,612,729,18,chalk)

func preview():
 draft=reel.chosen.duplicate()
 browsing=true
 open(0)
 show_pick(maxi(0,reel.current))

func show_pick(n):
 message=""
 pick=wrapi(n,0,20)
 reel.display(pick)

func browse_input(e):
 var k=0
 if e is InputEventKey and e.pressed and not e.echo:k=e.physical_keycode
 if e is InputEventMouseMotion:cursor=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:k=KEY_LEFT
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:k=KEY_RIGHT
  if e.button_index==MOUSE_BUTTON_LEFT and e.position.y>=735:
   var x=e.position.x
   if x>=400 and x<480:k=KEY_LEFT
   elif x>=480 and x<570:k=KEY_RIGHT
   elif x>=590 and x<851:k=KEY_SPACE
   elif x>=887 and x<1135:k=KEY_ENTER
   elif x>=1180:k=KEY_ESCAPE
 if k in [KEY_LEFT,KEY_A]:show_pick(pick-1)
 if k in [KEY_RIGHT,KEY_D]:show_pick(pick+1)
 if k==KEY_SPACE:
  message=""
  if pick in draft:draft.erase(pick)
  elif draft.size()<5:draft.append(pick)
  else:message="Сначала уберите один из пяти видов"
  queue_redraw()
 if k in [KEY_ENTER,KEY_KP_ENTER]:
  if draft.size()!=5:
   message="Выберите пять видов"
   queue_redraw()
   return
  if not reel.save(draft,draft[0]):
   message="Не удалось записать настройки"
   queue_redraw()
   return
  k=KEY_ESCAPE
 if k==KEY_ESCAPE:
  browsing=false
  open(0)
  reel.display(reel.current)
