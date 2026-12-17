extends RefCounted

# A metre of new deck on either side. Move complete furniture groups, never
# the whole scene or its animated skeletons. Only spanning beams change length.
const SIDE=1.02
const WIDTH=3.4+SIDE*2.
const PORT=1.5
const BAYS=[-7.5,-4.5,-1.5,1.5,4.5,7.5]
static func move_point(p:Vector3)->Vector3:
 if absf(p.z)>8.55:
  p.x*=PORT
 elif absf(p.x)>.43:
  p.x+=signf(p.x)*SIDE
 return p

static func widen(mm:MultiMesh):
 var size=mm.mesh.get_aabb().size
 for i in mm.instance_count:
  var t=mm.get_instance_transform(i)
  var p=t.origin
  var span=(t.basis*Vector3(size.x,0,0)).abs().x+(t.basis*Vector3(0,size.y,0)).abs().x+(t.basis*Vector3(0,0,size.z)).abs().x
  if absf(p.x)<.02 and span>2.1:
   t.basis=t.basis.scaled(Vector3(1.+SIDE*2./span,1,1))
  elif absf(p.z)>8.55:
   t.origin.x*=PORT
   t.basis=t.basis.scaled(Vector3(PORT,1,1))
  elif p.y>2.39 and absf(p.x)<1.64 and (absf(p.x)>.1 or span>.9):
   t.origin.x*=1.62
   t.basis=t.basis.scaled(Vector3(1.62,1,1))
  elif absf(p.x)<.01 and p.y<0 and span>1.:
   t.basis=t.basis.scaled(Vector3(1.+SIDE*2./span,1,1))
  else:t.origin=move_point(p)
  mm.set_instance_transform(i,t)

static func build(g,n):
 var room=g.loaded[n]
 for item in room.get_children():
  if item is MultiMeshInstance3D:
   widen(item.multimesh)
  elif item.name=="Blanket":
   for batch in item.get_children():widen(batch.multimesh)
  elif item is Node3D:
   var p=item.position
   item.position=move_point(p)
   if item is StaticBody3D:
    var shape=item.get_child(0).shape
    if shape.size.x>3.:shape.size.x+=SIDE*2.
    elif absf(p.z)>8.55:
     shape.size.x*=PORT
     for m in item.get_children():
      if m is MeshInstance3D:
       m.position.x*=PORT
       m.scale.x*=PORT
   if item is OmniLight3D and item.get_meta("mode","")=="grid":
    item.omni_range*=1.22
    item.light_energy*=1.3
    item.set_meta("watts",item.light_energy)
    if absf(p.x)<.18:item.light_color=Color("acd7cb" if (n==16 or n>=28) else "ffcf8d" if n in [1,8,10,14,15,16,17] else "b5cce4")
 var med=(n==16 or n>=28)
 var workshop=n in [4,5,6,7,18,19,20,24,25]
 var accent="456866" if med else "a3612f" if workshop else ["774538","385756","404c62"][n%3]
 # Separate service lanes flank the worn runner. The central 1.8 m is clear.
 for i in 12:
  var z=-8.25+1.5*i
  for s in [-1,1]:
   for k in 4:
    g.box(Vector3(s*(.905+.195*k),.003,z),Vector3(.192,.009,1.492),["604b3d","594535","574636"][(i+k+n)%3],0,Vector3.ZERO,g.Finish.WOOD_GRAIN)
   g.box(Vector3(s*.808,.013,z),Vector3(.022,.014,1.495),g.BRASS)
   if i in [0,11]:continue
   g.box(Vector3(s*.707,.012,z),Vector3(.024,.005,1.498),"bf9b61",0,Vector3.ZERO,g.Finish.CLOTH)
   g.box(Vector3(s*.65,.012,z),Vector3(.009,.005,1.498),"b89764",0,Vector3.ZERO,g.Finish.CLOTH)
   for k in 6:
    g.box(Vector3(s*.748,.012,z-.624+k*.25),Vector3(.044,.005,.044),"987b4e",0,Vector3(0,.785,0),g.Finish.CLOTH)
  if i not in [0,11]:g.fabric(Vector3(0,.005,z),Vector3(1.59,.01,1.499),accent)
 for s in [-1,1]:
  # Longitudinal hot water lines with brass couplings and strap hangers.
  for x in [1.32,1.425]:
   g.box(Vector3(s*x,2.38,0),Vector3(.064,17.4,.064),g.BRASS if x<1.4 else g.STEEL,1,Vector3(PI/2,0,0))
  for z in BAYS:
   g.box(Vector3(s*1.375,2.343,z),Vector3(.27,.036,.085),g.DARK)
   for x in [1.32,1.425]:
    g.box(Vector3(s*x,2.38,z+.14),Vector3(.087,.077,.087),g.BRASS,1,Vector3(PI/2,0,0))
   g.box(Vector3(s*1.37,2.49,z),Vector3(.034,.32,.045),g.STEEL)
   if n and (int(z+7.5)+n+(1 if s>0 else 0))%3!=0:
    strap(g,s,z)
  for end in [-1,1]:
   if n==0 and end>0:continue
   var face=8.67*end
   g.box(Vector3(s*2.52,1.26,end*8.9),Vector3(.38,2.63,.19),g.DARK)
   g.solid(Vector3(s*2.52,1.26,end*8.9),Vector3(.38,2.63,.19))
   var p=Vector3(s*1.54,1.49,face)
   g.box(p,Vector3(.76,.59,.056),"282d2b")
   g.box(p-Vector3(0,0,end*.036),Vector3(.713,.542,.021),accent)
   g.sign3("✚" if med else "%02d"%n,p-Vector3(0,0,end*.055),.29,PI if end>0 else 0.0)
   g.box(p+Vector3(0,.38,0),Vector3(.64,.086,.14),g.STEEL)
   g.lamp(p+Vector3(0,.28,-end*.26),"a0d4c8" if med else "ffb572",.49,1.55)
  for i in 3:
   var z=-6.+i*6.
   g.box(Vector3(s*1.24,2.272,z),Vector3(.76,.065,.09),g.STEEL)
   g.box(Vector3(s*1.24,2.314,z),Vector3(.80,.021,.12),g.BRASS)
 for k in [-1,1]:
  if n==0 and k==1:continue
  var dest=n-k
  if dest<0 or dest>30:continue
  var y=2.06
  var p=Vector3(0,y,k*8.56)
  for s in [-1,1]:
   g.box(p+Vector3(.89*s,-1.,0),Vector3(.045,2.06,.08),"b39154")
   for j in 7:g.box(p+Vector3(.91*s,-.23-j*.24,0),Vector3(.062,.04,.11),g.BLACK)
 if n in [1,3,8,9,10,13,14,16,17,21,22,26,27,28]:
  for side in [-1,1]:
   for i in BAYS.size():
    var z=BAYS[i]
    if n==14 and i==1 and side==1:continue
    if n==16 and i==4 and side==-1:continue
    if n==17 and i==3 and side==-1:continue
    if n in [1,13,14]:
     if i%2==0:
      var p=Vector3(side*2.39,1.34,z+.23)
      g.box(p+Vector3(0,.51,0),Vector3(.018,1.06,.018),g.BRASS,1)
      g.box(p,Vector3(.24,.09,.24),g.GREEN,1)
      var bulb=g.mesh(room,p-Vector3.UP*.058,Vector3(.135,.113,.135),g.paint("ffbb65"),2)
      bulb.set_meta("mode","grid")
      g.lamp(p-Vector3.UP*.14,"ffa655",.85,1.67)
     for b in 4:
      var place=Vector3(side*1.82,.848,z+.16*(b-2))
      g.box(place,Vector3(.17,.007,.102),"dec798",0,Vector3(0,.04*(b-1),0))
      g.box(place+Vector3(0,.006,0),Vector3(.09,.002,.011),"685346")
    elif med or (n+i)%3==0:
     curtain(g,room,side,z,med)
    if n in [8,9,10,16,17,21,22,26]:
     var pt=Vector3(side*1.693,1.17,z+.88)
     g.box(pt,Vector3(.019,.15,.248),"303e37")
     g.sign3("%02d"%(2*i+1 if side<0 else 2*i+2),pt-Vector3(.014*side,0,0),.087,-PI*.5*side)
     if i%2==0:
      g.lamp(Vector3(side*1.61,1.23,z+.72),"ffc577",.44,1.83)
 g.flush()
 # Shorten the shell and furniture, keeping rigs and physics bodies unscaled.
 var ratio=g.watch.RATIO
 for item in room.get_children():
  if not item is Node3D:continue
  item.position.z*=ratio
  if item is StaticBody3D:
   for child in item.get_children():
    if child is CollisionShape3D and child.shape is BoxShape3D:
     child.shape.size.z*=ratio
    elif child is MeshInstance3D:child.scale.z*=ratio
  elif item is MultiMeshInstance3D or item.name=="Blanket":
   item.scale.z*=ratio
 if n in [0,15]:
  var exit=Node3D.new()
  room.add_child(exit)
  exit.name="EmergencyExit"
  exit.position=Vector3(1.47,0,g.watch.EXIT_Z)
  g.mesh(exit,Vector3(0,1.08,0),Vector3(.09,2.16,1.24),g.paint("273c3e"))
  for side in [-1,1]:
   g.mesh(exit,Vector3(-.06,1.1,.61*side),Vector3(.08,2.2,.06),g.paint("e08931"))
  g.mesh(exit,Vector3(-.09,1.,0),Vector3(.08,.07,.87),g.paint("e08931"))
  g.sign3("ВЫХОД  /  %02d"%n,Vector3(1.36,1.7,g.watch.EXIT_Z),.09,-PI*.5)
  g.lamp(Vector3(.97,2.,g.watch.EXIT_Z),"ff7931",1.,2.2)

static func curtain(g,room,side,z,med):
 var curtain_mesh=MeshInstance3D.new()
 var drop=1.89 if med else 1.18
 var reach=1.08 if med else .56
 curtain_mesh.mesh=g.sleeper.grid(42,9,func(u,v):
  var fold=sin(u*TAU*7.1+v*.63)
  var x=.055*fold+.08*v*v
  return Vector3(-side*x,-drop*v+v*.018*fold,u*reach*(.83+.18*v)+.051*v*v))
 var material=g.hands.cloth.duplicate()
 material.albedo_color=Color("679991" if med else "8b614e")
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 curtain_mesh.material_override=material
 curtain_mesh.position=Vector3(side*1.63,2.22,z-1.11)
 room.add_child(curtain_mesh)
 register_sway(room,curtain_mesh,z+side,false)
 g.box(Vector3(side*1.63,2.25,z),Vector3(.032,2.34,.032),g.BRASS,1,Vector3(PI/2,0,0))
 for j in 7:g.box(curtain_mesh.position+Vector3(0,.016,.119*j*reach),Vector3(.024,.092,.03),g.DARK)

static func strap(g,s,z):
 var node=Node3D.new()
 g.root.add_child(node)
 node.position=Vector3(s*1.32,2.36,z)
 register_sway(g.root,node,z*.35+s,true)
 g.mesh(node,Vector3(0,-.106,0),Vector3(.03,.213,.042),g.paint("613e27"))
 var ring=MeshInstance3D.new()
 ring.mesh=TorusMesh.new()
 ring.mesh.outer_radius=.093
 ring.mesh.inner_radius=.069
 ring.mesh.rings=18
 ring.mesh.ring_segments=6
 ring.material_override=g.paint("836948")
 node.add_child(ring)
 ring.rotation.x=PI*.5
 ring.position.y=-.278

# Both decorations are permanent direct children of the streamed room.
# The room owns the ordered index and frees it with those children.
static func register_sway(room:Node3D,child:Node3D,phase:float,is_strap:bool):
 if not room.has_meta(&"carriage_sway"):room.set_meta(&"carriage_sway",[])
 var entries:Array=room.get_meta(&"carriage_sway")
 entries.append([child,phase,is_strap])

static func sway(g):
 var room:Node3D=g.loaded[g.car]
 if not room.has_meta(&"carriage_sway"):return
 var entries:Array=room.get_meta(&"carriage_sway")
 for entry in entries:
  var child:Node3D=entry[0]
  var phase:float=entry[1]
  if entry[2]:
   child.rotation.z=.092*sin(g.ride.time*2.2+phase)+.055*g.ride.sway
   child.rotation.x=.037*g.ride.shock
  else:child.rotation.z=.034*sin(g.ride.time*1.82+phase)+.026*g.ride.sway
