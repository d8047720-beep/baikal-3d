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
const ABOUT_PAGE=16
const ROW_H=54.
const WIDE_STEP=230.
var names={14:"Детализация персонажей",13:"Продолжить",0:"Новая игра",6:"Выйти",8:"Настройки",9:"Назад",10:"Звук",11:"Покачивание камеры",15:"Параметры игры",ABOUT_PAGE:"Об игре"}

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
 uniform float static_noise;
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
 if(grade==4.)c=mix(c,vec3(l),.69)*second*(.94+.06*sin(FRAGCOORD.y*2.7+TIME*4.*(1.-static_noise)));
 if(grade==5.)c=mix(tone,second,smoothstep(.0,.48,1.-l));
 c*=gain;
 float rounded=smoothstep(.22,.72,length((vec2(h,uv.y)-vec2(.62,.47))*vec2(.84,1.)));
 float n=fract(sin(dot(mod(FRAGCOORD.xy,400.)+floor(TIME*19.*(1.-static_noise)),vec2(12.73,78.91)))*2412.51);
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
 if page==0:
  host.menu_order=[0,8,ABOUT_PAGE,6] if host.has_method("open_about_page") else [0,8,6]
 elif page==ABOUT_PAGE:
  host.menu_order=[9]
 else:
  host.menu_order=[10,11,14,15,9] if host.game.has_method("open_player_settings") else [10,11,14,9]
 if page==0 and ("--script" not in OS.get_cmdline_args() or host.get_tree().has_meta("load_duty") or host.get_tree().has_meta("load_chita") or "--resume-test" in OS.get_cmdline_user_args()):
  if preload("res://Checkpoint.gd").fetch()!=null or preload("res://ChitaCheckpoint.gd").fetch()!=null:
   host.menu_order.push_front(13)
 arrange(reel.index)
 host.select(selected if selected in host.menu_order else host.menu_order[0])

func back():
 if page:open(0,page)

func row_bounds(row:int)->Rect2:
 var offset=Vector2(WIDE_STEP*row,0) if wide else Vector2(0,ROW_H*row)
 return Rect2(base+offset-Vector2(12.,0.),Vector2(WIDE_STEP-9. if wide else (439. if page else 340.),ROW_H-3.))

func pointer(e):
 cursor=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
 for row in host.menu_order.size():
  if not row_bounds(row).has_point(e.position):continue
  var id=host.menu_order[row]
  if id!=host.choice:host.select(id)
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:host.choose(id)
  return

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
 var quiet:bool=host.game.watch.wave.low_flash
 for pair in [["side",side],["grade",treatment[2]],["gain",treatment[7]],["grain",.009 if quiet else .027 if mark==3 else .017],["static_noise",1. if quiet else 0.],["letterbox",spec[8]],["tone",Vector3(shade.r,shade.g,shade.b)],["second",Vector3(high.r,high.g,high.b)]]:
  vignette.set_shader_parameter(pair[0],pair[1])
 var left=890 if side==1 else 105
 base=Vector2(395,209 if side==2 else 657) if wide else Vector2(left+6,293 if page else 489)
 if page==ABOUT_PAGE:base.y=640.
 for i in 2:
  var label=logos[i]
  var font=[heavy,book,slab,type][mark]
  label.add_theme_font_override("font",font)
  var sz=[174,122,129,150][mark]
  label.add_theme_font_size_override("font_size",sz)
  var width=246 if page else 437 if not wide else 325
  label.reset_size()
  var scale_y=(.61 if wide else 1.)*(1.17 if mark in [1,2] else 1.)
  label.scale=Vector2(width/maxf(1.,label.get_minimum_size().x),scale_y*(.56 if page else 1.))
  var loc=Vector2(left,86+i*(146 if mark==0 else 126))
  if wide:loc=Vector2(380+i*347,76 if side==2 else 533)
  if page:loc=Vector2(106,63+i*75.)
  label.position=loc
  label.modulate=Color(spec[5]) if i==0 or id in [-1,2,4,7,9,13,16,18] else accent
 if page==0 and host.menu_order.size()>=4:
  # More items must not crowd the original title or the frame edge.
  if wide:base.x-=115.*(host.menu_order.size()-3)
  else:base.y-=29. if host.menu_order.size()==5 else 22.
 queue_redraw()

func draw_about():
 var x=base.x+5.
 var bounds=Rect2(base.x-23.,249.,574.,456.)
 draw_rect(bounds,Color("071015ea"))
 draw_rect(bounds,Color("7e8d8a80"),false,1.)
 line("ОБ ИГРЕ",x,289.,22,Color("f2dfb6"))
 line("DEATH TRAIN / Байкал",x,341.,35,Color("fff5df"))
 line("Выживание в поезде. События вымышлены.",x,373.,20,Color("d8d6c6"))
 draw_line(Vector2(x,391.),Vector2(bounds.end.x-21.,391.),Color("83948e77"),1.)
 line("МУЗЫКА МЕНЮ",x,420.,15,Color("dfbd8d"))
 line("«Иней на рельсах», оригинальная тема проекта",x,443.,21,Color("eadbc4"))
 line("Вступление «Линия. Чита»   •   Godot Engine 4.5.1",x,478.,20,Color("d4d7cc"))
 line("Движения заражённых: Quaternius / KinemIQ, CC0",x,507.,19,Color("d4d7cc"))
 line("Кредиты анимации и музыки меню — в файлах игры.",x,534.,18,Color("adbab4"))
 draw_line(Vector2(x,554.),Vector2(bounds.end.x-21.,554.),Color("83948e77"),1.)
 line("«Продолжить» — последняя контрольная точка.",x,582.,19,Color("f0e2c9"))
 line("В игре один слот сохранения.",x,609.,19,Color("d4d7cc"))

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

 if page==ABOUT_PAGE:
  draw_about()
 elif page:
  var bounds=Rect2(pos-Vector2(23.,48.),Vector2(461.,ROW_H*host.menu_order.size()+58.))
  draw_rect(bounds,Color("071015e8"))
  draw_rect(bounds,Color("7e8d8a74"),false,1.)
  line("НАСТРОЙКИ",pos.x+5,pos.y-18,22,Color("f2dfb6"))
 var active=host.menu_order.find(host.choice)
 if browsing:active=0
 for row in host.menu_order.size():
  var id=host.menu_order[row]
  var rect=row_bounds(row)
  var x=rect.position.x+29.
  var y=rect.position.y+35.
  var c=Color("fff5df") if active==row else Color("d0cebf")
  var keyline=accent.lerp(Color("f3d9a8"),.46)
  if active==row:
   draw_rect(rect,Color("1a262be8"))
   draw_rect(rect,Color("e1d7bc81"),false,1.)
   draw_rect(Rect2(rect.position+Vector2(2.,6.),Vector2(3.,rect.size.y-12.)),keyline)
   draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-16),Vector2(x-8,y-10),Vector2(x-15,y-4)]),keyline)
  var value=""
  if id==14:value=["Эко","Средне","Высоко"][host.game.character_quality]
  if id in [10,11]:value="Вкл" if (host.game.vol>-50 if id==10 else host.game.ride.enabled) else "Выкл"
  var title=names[id]
  var font=face
  var px=25 if page or wide else 28
  draw_string(font,Vector2(x+1,y+2),title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("000000df"))
  draw_string(font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
  if not value.is_empty():
   var len_px=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
   line(value,rect.end.x-17.-len_px,y,21,Color("f4d5a2"))
 if page==ABOUT_PAGE:line("Esc   назад",pos.x+1,742.,18,Color("c4c6bf"))
 elif page:line("↑ ↓   выбор     Enter   открыть     Esc   назад",pos.x+1,pos.y+ROW_H*host.menu_order.size()+42.,18,Color("c4c6bf"))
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

