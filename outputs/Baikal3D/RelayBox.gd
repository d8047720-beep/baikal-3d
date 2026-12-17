extends Control
const INK=Color("111c20")
const METAL=Color("415352")
const PAPER=Color("f4e3bf")
const HOT=Color("ff8253")
const GOLD=Color("ecb863")
const LIVE=Color("85e8bd")
const PATH=[0,1,5,4,8,9,10,6,2,3,7,11]
const DIR=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const HOME=Vector2(560,300)
var stage=0
var cursor=Vector2(760,420)
var dragging=false
var turns=[]
var angles=[]
var target=[]
var powered=0.
var selected=0
var pull=0.
var age=0.
var error=0.
var scene
var font=ThemeDB.fallback_font

func _init():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(1440,810)
 for i in 12:
  var n=PATH.find(i)
  var a=direction(PATH[n-1]-i) if n else 2
  var b=direction(PATH[n+1]-i) if n<11 else 0
  target.append([a,b])
  var initial_turn=randi_range(1,3) if n in [1,3,4,6,8,9,10] else 0
  turns.append(initial_turn)
  angles.append(initial_turn*PI*.5)
 hide()

func direction(d):
 return [1,4,-1,-4].find(d)

func center(i):
 return HOME+Vector2(i%4,int(i/4))*102.

func turn(i):
 if stage!=2:return
 turns[i]+=1
 scene.w.sound("relay",1.3)
 selected=i

func connected():
 var total=0
 for i in PATH:
  var mod=2 if abs(target[i][0]-target[i][1])==2 else 4
  if turns[i]%mod!=0 or absf(angles[i]-turns[i]*PI*.5)>.01:break
  total+=1
 return total

func action(e,key):
 if e is InputEventMouse:cursor=e.position
 var click=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
 var enter=key in [KEY_SPACE,KEY_ENTER]
 if stage==0 and (enter or (click and e.pressed and cursor.distance_to(Vector2(387,382))<68)):
  stage=1
  scene.w.sound("hiss")
 elif stage==1:
  if click and e.pressed:dragging=cursor.distance_to(Vector2(387,553))<71
  if enter or (click and not e.pressed and dragging):
   dragging=false
   if enter or cursor.distance_to(Vector2(387,382))<68:
    stage=2
    scene.w.sound("relay")
   else:error=.6
 elif stage==2:
  if key in [KEY_LEFT,KEY_A]:selected=wrapi(selected-1,0,12)
  if key in [KEY_RIGHT,KEY_D]:selected=(selected+1)%12
  if key in [KEY_UP,KEY_W]:selected=wrapi(selected-4,0,12)
  if key in [KEY_DOWN,KEY_S]:selected=(selected+4)%12
  if enter:turn(selected)
  if e is InputEventMouse:
   for i in 12:
    if cursor.distance_to(center(i))<47:
     selected=i
     if click and e.pressed:turn(i)
 elif stage==3:
  if click:dragging=e.pressed and cursor.distance_to(Vector2(1057,337+pull*185))<55

func advance(dt):
 age+=dt
 error=maxf(0.,error-dt)
 if stage==2:
  for i in 12:angles[i]=move_toward(angles[i],turns[i]*PI*.5,dt*11.)
  powered=move_toward(powered,connected(),dt*10.)
  if powered>=12.:
   stage=3
   scene.w.sound("relay",.6)
 elif stage==3:
  if dragging:pull=clampf((cursor.y-337)/185.,0.,1.)
  elif Input.is_physical_key_pressed(KEY_SPACE):pull+=dt
  else:pull=move_toward(pull,0.,dt*2.)
  if pull>.94:
   stage=4
   scene.repaired()
 queue_redraw()

func rect(x,y,b,h,c):
 draw_rect(Rect2(x,y,b,h),c)
func label(x,y,msg,fs=18,c=PAPER):
 draw_string(font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
func fuse(p,burnt):
 draw_line(p-Vector2(0,47),p+Vector2(0,47),Color("9cb5ae"),27)
 draw_line(p-Vector2(0,36),p+Vector2(0,36),HOT if burnt else LIVE,6)
 for k in [-1,1]:rect(p.x-21,p.y+k*42-10,42,20,GOLD)
 if burnt:draw_line(p-Vector2(18,9),p+Vector2(20,6),INK,12)

func _draw():
 rect(258,135,924,553,Color("070e11"))
 rect(266,143,908,537,METAL)
 rect(273,150,894,521,INK)
 label(308,197,"АС–001     /     ТЯГОВОЕ РЕЛЕ",24,GOLD)
 label(949,196,"КОНТУР    %02d / 12"%int(powered),17,LIVE)
 rect(308,218,814,2,METAL)
 label(331,265,"ВСТАВКА",16)
 label(1017,265,"ЗАПУСК",16)
 for x in [287,1153]:
  for y in [163,658]:
   draw_circle(Vector2(x,y),7,METAL)
   draw_line(Vector2(x-4,y+2),Vector2(x+4,y-2),INK,2)
 rect(347,304,80,155,Color("080e12"))
 for y in [338,422]:rect(354,y-10,66,21,METAL)
 if stage!=1:fuse(Vector2(387,382),stage==0)
 if stage<2:fuse(cursor if dragging else Vector2(387,553),false)
 draw_polyline(PackedVector2Array([Vector2(425,338),Vector2(465,338),Vector2(465,300),Vector2(510,300)]),LIVE if stage>=2 else HOT,7)
 for i in 12:
  var p=center(i)
  var n=PATH.find(i)
  var live=powered>n
  var c=LIVE if live else GOLD if int(powered)==n and stage==2 else Color("94a6a0")
  draw_circle(p,47,GOLD if i==selected and stage==2 else METAL)
  draw_circle(p,44,Color("19282c"))
  for d in target[i]:
   var dir=DIR[d].rotated(angles[i])
   draw_line(p,p+dir*50,c,11,true)
   draw_line(p,p+dir*45,INK,3,true)
   if live:draw_circle(p+dir*fmod(age*72,45.),3,PAPER)
  draw_circle(p,10,c)
  draw_circle(p,4,INK)
  if n==int(powered) and stage==2:draw_arc(p,40,age*3,age*3+2.,22,GOLD,3,true)
 draw_line(Vector2(915,504),Vector2(1057,504),LIVE if stage>=3 else METAL,8)
 rect(1044,320,26,226,Color("04090b"))
 for i in 8:rect(1017,337+26*i,16,3,METAL)
 rect(1007,320+185*pull,100,35,LIVE if stage>=3 else HOT)
 rect(1012,326+185*pull,90,6,PAPER)
 var line=["Вынь перегоревшую вставку слева","Перетащи запасную вставку в пустое гнездо","Поворачивай звенья от входа к выходу по подсветке","Потяни рукоять вниз до упора","Питание есть"][stage]
 label(486,602,line,20,HOT if error>0 else PAPER)
 label(486,643,"ЛКМ    /    Стрелки и Пробел      •      Esc   отойти" if stage<3 else "ЛКМ   потянуть    /    Пробел   удерживать",16,GOLD)
