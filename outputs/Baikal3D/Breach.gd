extends Node3D

var g
var wheel=Node3D.new()
var intruder=Node3D.new()
var lamp=OmniLight3D.new()
var pending=0.
var turn=0.
var impact=0.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK

func build(s):
 g=s.game
 add_child(wheel)
 wheel.position=Vector3(0,-.303,.14)
 s.pipe(-Z*.031,Vector3(.108,.15,.108),s.K,4,X*PI*.5)
 s.ring(Vector3.ZERO,.191,.031,"bd5431",0,X*PI*.5)
 for j in 6:
  var end=X.rotated(Z,j*PI/3.)*.19
  s.line(Vector3.ZERO,end,.023,s.S)
  s.egg(end,Vector3.ONE*.038,s.B,4)
 s.pipe(Z*.041,Vector3(.068,.023,.068),s.B,4,X*PI*.5)
 s.line(X*.18,Z*.09+X*.18,.032,s.K)
 s.bake(wheel)
 var glass=StandardMaterial3D.new()
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.albedo_color=Color("6798a328")
 glass.roughness=.29
 g.mesh(self,Y*.348,Vector3(.54,.72,.008),glass)
 add_child(lamp)
 lamp.position=Vector3(.08,.98,.46)
 lamp.light_color=Color("ff5524")
 lamp.omni_range=3.9
 lamp.hide()
 add_child(intruder)
 intruder.hide()
 # Head, collar and torn work coat behind the glass.
 s.egg(Vector3(0,-.42,-.22),Vector3(.73,.61,.41),"282d2a",5)
 for k in [-1,1]:
  s.egg(Vector3(.144*k,-.22,-.13),Vector3(.17,.37,.22),"454841",5,Z*k*.55)
 s.egg(Vector3.ZERO,Vector3(.267,.349,.26),"494746",3,Z*.14)
 var rng=RandomNumberGenerator.new()
 rng.seed=16001
 for j in 59:
  var x=rng.randf_range(-.107,.11)
  var y=.146-4.*x*x
  var z=.106*sqrt(maxf(.01,1.-x*x/.015))
  var a=Vector3(x,y,z*.66)
  s.arc([a-Z*.061,a,Vector3(x-.018,y-rng.randf_range(.022,.115),z+.023)],rng.randf_range(.006,.021),"161615",5)
 s.egg(Vector3(.01,-.101,.043),Vector3(.204,.16,.17),"353131",3)
 s.egg(Vector3(.01,-.092,.128),Vector3(.105,.078,.024),"0f0c0b",5,Z*.09)
 for j in 7:
  s.egg(Vector3(-.031+j*.014,-.077+sin(j)*.005,.139),Vector3(.011,.019,.009),"a2967c",4)
 s.egg(Vector3(0,-.03,.124),Vector3(.041,.077,.054),"4e4640",3)
 for k in [-1,1]:
  var eye=Vector3(.051*k,.007,.117)
  s.egg(eye,Vector3(.075,.054,.03),"110f0d",4)
  s.egg(eye+Y*.029,Vector3(.102,.039,.052),"453e3b",3,Z*k*.22)
  g.mesh(intruder,eye+Z*.016,Vector3(.009,.006,.007),g.paint("ff8a36"),2)
  var palm=Vector3(k*.193,-.094+k*.047,.133)
  s.line(palm,palm+Vector3(k*.14,-.3,-.25),.095,"242320",3)
  s.egg(palm,Vector3(.104,.145,.05),"342b28",3)
  for j in 5:
   var a=palm+Vector3((j-2)*.021*k,.02,.014)
   var b=a+Vector3((j-2)*.008*k,.053,.015)
   var c=b+Vector3((j-2)*.009*k,.074-abs(j-2)*.019,.008)
   if j==0:c=b+Vector3(-k*.037,.012,0)
   s.arc([a,b,c],.018,"25201f",3)
   s.egg(c,Vector3(.016,.022,.012),"776459",3)
   if j%2==1:crack(a+Z*.012,b+Z*.012)
  s.egg(eye+Vector3(k*.029,-.039,-.013),Vector3(.064,.046,.048),"413532",3,Z*k*.43)
  var p=eye+Vector3(.015*k,-.023,.022)
  for j in range(10 if k<0 else 6):
   var q=p+Vector3(rng.randf_range(-.015,.014),-.012,rng.randf_range(-.005,.002))
   crack(p,q)
   if j%3==0:crack(q,q+Vector3(.016*k,-.012,-.007))
   p=q
 s.bake(intruder)
 var rim=OmniLight3D.new()
 intruder.add_child(rim)
 rim.position=Vector3(-.32,.19,.228)
 rim.light_color=Color("8abfdf")
 rim.omni_range=1.1
 rim.light_energy=.45

func crack(a,b):
 var edge=g.mesh(intruder,(a+b)*.5,Vector3(.0026,a.distance_to(b),.0026),g.paint("ff6921"),1)
 edge.quaternion=Quaternion(Y,(b-a).normalized())

func targeted():
 return g.aim.is_colliding() and g.aim.get_collider()==get_parent()

func advance(dt):
 if pending>0:
  pending=maxf(0,pending-dt)
  if pending==0 and g.power:g.enter_tunnel()
 if g.tunnel<=0:return
 var prev=g.tunnel
 g.tunnel=maxf(0,prev-dt)
 if prev>32.5 and g.tunnel<=32.5:
  g.power=false
  g.update_all()
  g.effect(.53)
 if prev>31.5 and g.tunnel<=31.5:
  g.announce("Санька    /    «Дим! Там кто-то ломится из шестнадцатого! Закрой затвор!»",5.)
 if g.tunnel<=32.5:
  lamp.show()
  impact=maxf(0,impact-dt*4.)
  if int(prev/2.7)!=int(g.tunnel/2.7):
   impact=1.
   g.effect(.39+g.tunnel*.006)
  lamp.light_energy=.58+.27*sin(g.tunnel*5.)+impact
  intruder.visible=g.tunnel<29.
  intruder.rotation.y=.18*sin(g.tunnel*.95)
  intruder.position=Vector3(.025*sin(g.tunnel*2.),.38+.015*sin(g.tunnel*3.),-.34+.053*impact)
  intruder.rotation.z=-.19+.13*sin(g.tunnel*1.6)
  if targeted() and Input.is_physical_key_pressed(KEY_E):
   var old=turn
   turn=minf(1.,turn+dt/2.4)
   if int(old*6)!=int(turn*6):g.effect(1.48)
 wheel.rotation.z=-turn*TAU
 if turn>=1. or g.tunnel<=0:finish(turn>=1.)

func finish(ok):
 g.tunnel=0.
 g.power=ok
 g.repaired=false
 intruder.hide()
 lamp.hide()
 wheel.rotation.z=0.
 impact=0.
 g.update_all()
 g.effect(.55 if ok else .31)
 g.result="Удержал дверь №16. Санька цел." if ok else "Сработала запасная заслонка. В тоннеле выбило свет."
 g.announce("Санька    /    «Всё. Слышишь? Отстал… Дим, руки-то у тебя трясутся»." if ok else "Резервная заслонка выдержала. Включи фонарь [F] и восстанови питание в №25.",8.)

func prompt():
 if g.tunnel>32.5:
  g.top.text="АС–001    /    ВХОД В ТОННЕЛЬ"
  return
 var distance=ceili(absf(g.player.position.z+9.))
 g.top.text="ПЕРЕХОД В №16     •     %d м     /     %d с     •     F   фонарь"%[distance,ceili(g.tunnel)]
 if targeted():
  g.tip.text="Удерживай E   ·   Закрыть затвор    %d%%"%int(turn*100)
 elif g.seated:g.tip.text="Пробел   встать и идти к красной лампе"
 else:g.tip.text="К красной лампе у двери №16   •   Удерживай E"
