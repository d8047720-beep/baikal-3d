extends "res://Sanka.gd"

var identity=0
var skin=[]
var passenger=false
var waiting=false

func sit_down(seat):
 passenger=true
 position=Vector3(-1.07,0,.51+1.98*seat)
 rotation.y=.29 if seat==0 else PI-.29
 g.solid(Vector3(0,1.12,.06),Vector3(.58,.8,.39),"arrival"+str(identity),self)
 react(0.,0.,false,false)

func _process(dt):
 if passenger and g.running and not g.intro and g.chapter.mode=="" and g.car==29:
  react(dt,0.,false,g.voice.cue=="ask"+str(identity))

func arrive(post,id):
 identity=id
 setup(post,"Sanka" if id==2 else "Driver")
 position=Vector3(-.26,0.,-.239)
 rotation.y=.137
 dress(5+id)
 clock=id*1.72
 var coat=[Vector3(.158,.082,.038),Vector3(.044,.109,.108),Vector3(.07,.101,.164)][id]
 for obj in find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var mat=obj.get_surface_override_material(i)
   if not mat is ShaderMaterial:continue
   var key=obj.mesh.surface_get_material(i).resource_name
   if key=="Portrait Skin" or key=="Hands":
    skin.append(mat)
    mat.set_shader_parameter("age",[.89,.12,.02][id])
   if key=="Depot jacket":mat.set_shader_parameter("uniform_color",coat)
   if key in ["Wool","Oxide red wool","Weathered canvas","Tweed"]:mat.set_shader_parameter("dye",coat*.74)
   if key.begins_with("Whiskers"):mat.set_shader_parameter("dye",Vector3(.36,.34,.29) if id==0 else Vector3(.039,.025,.014))
 # A pair of round spectacles for the elderly passenger.
 if id==0:
  var frame=BoneAttachment3D.new()
  skeleton.add_child(frame)
  frame.bone_idx=joints.Head
  for s in [-1,1]:
   var rim=MeshInstance3D.new()
   rim.mesh=TorusMesh.new()
   rim.mesh.outer_radius=.031
   rim.mesh.inner_radius=.0288
   rim.material_override=post.mat("b49969")
   rim.position=Vector3(.034*s,.067,.117)
   rim.rotation.x=PI*.5
   frame.add_child(rim)
   post.piece(Vector3(.065*s,.069,.056),Vector3(.003,.004,.119),"a58b5f",0,Vector3.ZERO,frame)
  post.piece(Vector3(0,.073,.118),Vector3(.012,.004,.004),"a58b5f",0,Vector3.ZERO,frame)

func react(dt,cold,positive,speaking):
 var fever=smoothstep(.43,.88,cold) if positive else 0.
 var tremor=sin(clock*26.)*cold*(.005+fever*.024)
 var speech=g.voice.mouth() if speaking else 0.
 var turn=.13*sin(clock*.97+identity)+attention
 face(dt,Vector3(-.085+speech*.08+.21*fever+tremor,turn-.26*fever,.087*sin(clock*.6)),speech,.28*cold)
 pose("Spine",Vector3(.044*fever,.028*sin(clock),tremor))
 if waiting or passenger:
  var stretch=.5+.5*sin(clock*1.24+identity)
  var shift=.058*stretch
  # On a bench hands rest on the knees, away from the inspection counter.
  reach_arm(".R",Vector3(-.116+shift,.672+.089*speech+.42*shift,.381+shift*.36),Vector3(-.334,.768,.102),Quaternion.from_euler(Vector3(.17,.61,-.19)))
  reach_arm(".L",Vector3(.108,.68,.402),Vector3(.374,.752,.032),Quaternion.from_euler(Vector3(.23,-.592,.23)))
  exhale(dt,not g.power,3.3)
  return
 reach_arm(".R",Vector3(-.198,.969+.062*speech+tremor,.524),Vector3(-.35,.86,.132),Quaternion.from_euler(Vector3(.014,.25,-.16)))
 reach_arm(".L",Vector3(.174,.94+.051*cold,.462),Vector3(.39,.89,.16),Quaternion.from_euler(Vector3(.12,-.17,.32)))
 for mat in skin:mat.set_shader_parameter("reaction",fever)
 exhale(dt,cold>.19,2.1)
