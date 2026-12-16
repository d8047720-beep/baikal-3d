extends Control

# Shared controls for the receiver, field panel, infirmary ventilation.
const GOLD=Color("dfaf6c")
const PAPER=Color("f4e3ba")
const BLUE=Color("8fded4")
const INK=Color("0c1517")
const COLOR=[Color("ec865c"),Color("7bc8d0"),Color("e3b447"),Color("afbd8c")]
const MARK=["А","Б","В","Г"]
var w
var g
var mode=""
var job
var target=0.
var value=0.
var progress=0.
var pass_no=0
var count=3
var order=[]
var plugs=[]
var chosen=-1
var pointer=Vector2.ZERO
var click_start=Vector2.ZERO
var time=0.
var error=0.
var font=ThemeDB.fallback_font
var noise
var receiver
var dragging=false
var old_mouse
var original_fov=68.

func setup(watch):
 w=watch
 g=w.game
 size=Vector2(1440,810)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 noise=AudioStreamPlayer.new()
 add_child(noise)
 hide()

var fps_grip=0.
var fps_turn_value=0.
var fps_last_value=0.

func open(kind,task=null):
 if mode!="":return
 if w.threats.size():
  w.tell("Заражённые рядом. Сначала обезопась вагон.")
  return
 mode=kind
 job=task
 progress=0.
 pass_no=0
 chosen=-1
 error=0.
 time=0.
 dragging=false
 original_fov=68. if g.cam.fov==49 else g.cam.fov
 old_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 g.hud.hide()
 w.status.hide()
 w.sheet.hide()
 w.hint.hide()
 w.requests.pin.hide()
 w.viewmodel.hide()
 if mode=="radio":
  receiver=g.loaded[14].get_node("Receiver")
  receiver.camera.make_current()
  noise.bus=g.voice.route_bus("radio_fx")
  g.voice.play_effect("radio_squelch")
  noise.stream=g.voice.clip("hiss")
  noise.volume_db=g.vol-8.
  if DisplayServer.get_name()!="headless":noise.play()
 if mode=="wire":
  count=4 if w.stage>=2 else 3
  if not job.has("order"):
   var new_order=range(count)
   new_order.shuffle()
   if new_order==range(count):new_order.reverse()
   job.order=new_order
   job.plugs=[]
  count=job.order.size()
  order=job.order
  plugs=job.plugs
 value=.14
 fps_grip=0.
 fps_last_value=value
 fps_turn_value=0.
 target=randf_range(.57,.86)
 if mode=="radio":
  pass_no=w.story.data.channels.size()
  target=w.story.CHANNELS[1 if 0 in w.story.data.channels else 0]
 w.sound("relay")
 show()
 queue_redraw()

func close(success=false):
 if mode=="":return
 g.hands.fps_control_hide()
 var kind=mode
 var task=job
 mode=""
 job=null
 noise.stop()
 noise.stream=null
 if kind=="radio":
  if success:g.voice.play_effect("radio_confirm")
  g.cam.make_current()
  receiver=null
 g.cam.fov=original_fov
 Input.mouse_mode=old_mouse
 g.hud.visible=g.ui_on
 hide()
 if not success:return
 w.sound("relay",1.3)
 if task!=null:w.finish_job(task)
 else:w.requests.completed(kind)

func socket(i,right):
 return Vector2(1020 if right else 420,365+(i-(count-1)*.5)*82)

func attach(i):
 if chosen<0 or i<0 or i>=count:return
 if order[i]==chosen:
  plugs.append(chosen)
  w.sound("relay",.85+plugs.size()*.14)
  if plugs.size()==count:progress=.01
 else:
  error=.45
  w.sound("hiss",1.5)
 chosen=-1

func action(e):
 if e is InputEventKey and e.pressed and not e.echo:
  var k=e.physical_keycode
  if k==KEY_ESCAPE:
   close()
   return
  if mode=="wire":
   if k in [KEY_1,KEY_2,KEY_3,KEY_4]:
    var idx=k-KEY_1
    if chosen>=0:attach(idx)
    elif idx<count and idx not in plugs:chosen=idx
   return
  if k in [KEY_A,KEY_LEFT]:value=maxf(0.,value-.015)
  if k in [KEY_D,KEY_RIGHT]:value=minf(1.,value+.015)
 if e is InputEventMouseMotion or e is InputEventMouseButton:pointer=e.position
 if e is InputEventMouseMotion:
  if dragging and mode!="wire":value=clampf(value+e.relative.x/560.,0.,1.)
  return
 if not e is InputEventMouseButton:return
 if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
  chosen=-1
  return
 if e.button_index!=MOUSE_BUTTON_LEFT:
  if e.pressed and mode!="wire":
   value=clampf(value+(.022 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.022),0.,1.)
  return
 dragging=e.pressed
 if mode=="wire":
  if e.pressed:
   click_start=pointer
   for i in count:
    if pointer.distance_to(socket(i,false))<43 and i not in plugs:chosen=i
    if pointer.distance_to(socket(i,true))<43 and chosen>=0:attach(i)
  elif chosen>=0 and pointer.distance_to(click_start)>24.:
   for i in count:
    if pointer.distance_to(socket(i,true))<43:attach(i)

func tolerance():
 return .038 if mode=="radio" else .09

func tick(dt):
 if mode=="":return
 time+=dt
 error=maxf(0.,error-dt)
 if mode=="wire":
  if plugs.size()==count:
   progress+=dt
   if progress>=.45:close(true)
 else:
  var move=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
  value=clampf(value+move*dt*.36,0.,1.)
  if mode=="radio" and pass_no==0:target=w.story.CHANNELS[int(value>.52)]
  var delta=absf(target-value)
  if mode=="radio":
   var strength=clampf(1.-delta*3.4,0.,1.)
   receiver.radio_pose(500.+250.*value,strength,pass_no)
   # Existing in-world tuning knob. Wires/general dials are CanvasLayer only.
   var step=value-fps_last_value
   fps_grip=move_toward(fps_grip,1. if dragging or absf(step)>.0001 or absf(move)>.01 else 0.,dt*(6. if dragging or absf(step)>.0001 else 2.4))
   fps_turn_value=lerpf(fps_turn_value,clampf(step*9.,-.31,.31),1.-exp(-dt*12.))
   fps_last_value=value
   g.hands.fps_present_control(receiver.camera,receiver.knob.global_position,receiver.global_basis.z,fps_grip,fps_turn_value)
   noise.volume_db=g.vol-4.-strength*15.
  if delta<tolerance():progress+=dt
  else:progress=maxf(0.,progress-2.*dt)
  if progress>=.8:
   if mode=="radio":w.story.frequency(int(target>.52))
   pass_no+=1
   if pass_no>=2 or (job!=null and job.kind>=3):close(true)
   else:
    w.sound("relay")
    target=w.story.CHANNELS[int(target<.52)] if mode=="radio" else randf_range(.16,.36)
    progress=0.
 queue_redraw()

func rect(x,y,b,h,c):
 draw_rect(Rect2(x,y,b,h),c)

func text_line(x,y,s,fs=20,c=PAPER,span=0):
 draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if span else HORIZONTAL_ALIGNMENT_LEFT,span if span else -1,fs,c)

func screw(p):
 draw_circle(p+Vector2(1,3),9,INK)
 draw_circle(p,8,Color("96846b"))
 draw_circle(p,6,Color("5a5348"))
 draw_line(p-Vector2(4,2),p+Vector2(4,2),INK,2,true)

func bezel(y,h):
 rect(241,y+8,966,h,Color("060909b2"))
 rect(235,y,970,h,Color("645a47"))
 rect(237,y+2,966,h-4,Color("343f3b"))
 rect(243,y+8,954,h-16,Color("1a2627"))
 for x in [257,1183]:
  for side in [y+20,y+h-20]:screw(Vector2(x,side))
 for i in 12:
  rect(995+i*12,y+23,6,14,INK)

func cable(a,b,c):
 var curve=Curve2D.new()
 var d=absf(a.x-b.x)*.39
 curve.add_point(a,Vector2.ZERO,Vector2(d,88))
 curve.add_point(b,Vector2(-d,97))
 var points=curve.get_baked_points()
 if points.size()<2:return
 draw_polyline(points,Color("070b0d"),16,true)
 draw_polyline(points,c.darkened(.36),12,true)
 draw_polyline(points,c,7,true)
 draw_polyline(points,c.lightened(.31),1.6,true)

func wires():
 rect(307,213,826,338,Color("11191a"))
 for i in 22:rect(510+19*i,230,3,300,Color("1a2222"))
 for i in count:
  var a=socket(i,false)
  var b=socket(i,true)
  if i in plugs:cable(a,socket(order.find(i),true),COLOR[i])
  for j in 2:
   var p=a if j==0 else b
   var id=i if j==0 else order[i]
   var c=COLOR[id]
   var hover=p.distance_to(pointer)<39.
   draw_circle(p,29 if hover else 26,PAPER if hover else Color("736651"))
   draw_circle(p,23,INK)
   draw_arc(p,18,0,TAU,32,c,5,true)
   draw_circle(p,10,c if id in plugs or (not j and chosen==id) else INK)
   text_line(p.x+(-73 if j==0 else 41),p.y+8,MARK[id],23,c)
   text_line(p.x+(-105 if j==0 else 79),p.y+6,str(i+1),17,Color("c0b49a"))
 if chosen>=0:cable(socket(chosen,false),pointer,COLOR[chosen])
 text_line(240,595,"Цепь замкнута" if plugs.size()==count else "Контакты не совпадают" if error>0 else "Перетащи провода к гнёздам с такой же буквой",22,BLUE if error<=0 else COLOR[0],960)
 text_line(240,633,"ЛКМ   тянуть     /     1–%d   слева, затем справа     /     Esc   отойти"%count,17,PAPER,960)

func meter(y):
 var radio=mode=="radio"
 var tol=tolerance()
 var ok=absf(target-value)<tol
 rect(314,y,812,99,INK)
 var x=340+760*value
 rect(340+(target-tol)*760,y+8,tol*1520,81,Color("356c5a"))
 if radio and pass_no==0:rect(340+(w.story.CHANNELS[int(target<.52)]-tol)*760,y+8,tol*1520,81,Color("356c5a"))
 for j in 51:
  var at=340+760*j/50.
  rect(at,y+11,1,18 if j%5==0 else 8,GOLD)
  if j%10==0:text_line(at-15,y+80,str(500+5*j if radio else j*2),14,PAPER)
 for i in 190:
  var t=i*.04
  var amp=6.
  rect(340+i*4,y+43+amp*sin(i*.36-time*8.),4,2,BLUE)
 rect(x-2,y+4,4,91,PAPER if ok else COLOR[0])
 rect(314,y+97,812*progress/.8,4,BLUE)
 var msg="Вращай ручку, удержи стрелку в зелёной зоне"
 if error>0:msg="Сигнал сорвался. Попробуй на обратном ходе."
 if ok:msg="Сигнал устойчив   ·   удерживай" if radio else "Стабилизация…"
 text_line(240,y+134,msg,21,BLUE if error<=0 else COLOR[0],960)
 text_line(240,y+168,"A / D   или   тяни мышью влево и вправо     ·     Esc   назад",17,PAPER,960)

func _draw():
 if mode=="":return
 var wire=mode=="wire"
 var radio=mode=="radio"
 var top=98 if wire else 510 if radio else 260
 if not radio:rect(0,0,1440,810,Color("04090baa"))
 bezel(top,582 if wire else 272)
 var label="%d / %d"%[plugs.size(),count] if wire else "ШКАЛА  %d / %d"%[pass_no+1,1 if job!=null and job.kind>=3 else 2]
 var title="ЛАЗАРЕТ    /    ДАВЛЕНИЕ"
 if radio:title="СТОЛОВАЯ   /   %d кГц"%roundi(500+value*250)
 if job!=null:title="%02d    /    "%job.n+w.TASKS[job.kind].to_upper()
 text_line(303,top+43,title,22,GOLD)
 if job!=null:label+="     %d с"%ceili(minf(job.left,w.exposure) if w.outside() else job.left)
 text_line(766,top+43,label,17,PAPER)
 if wire:
  text_line(310,top+87,"КОЛОДКА   •   ВХОД",18,PAPER)
  text_line(936,top+87,"РЕЛЕ   •   ВЫХОД",18,PAPER)
  wires()
 else:meter(top+61)
