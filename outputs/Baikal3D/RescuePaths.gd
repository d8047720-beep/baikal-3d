extends RefCounted

# Every endpoint is in Terminal local metres. Paths derive from its actual colliders.
const SPOTS=[Vector3(-9.34,0,-5.22),Vector3(-6.34,0,-4.88),Vector3(-4.52,0,-7.76),Vector3(9.25,0,-5.),Vector3(6.4,0,-4.77),Vector3(7.43,0,-7.93)]
const SECTORS=["левая стена","между креслами слева","первая касса","правая стена","между креслами справа","дальняя дверь справа"]
const STEP=.25
const PATH_CACHE_LIMIT=4096
var grid=AStarGrid2D.new()
var path_cache:Dictionary={}
var path_keys:Array[Vector4i]=[]
var path_cursor:=0

func build(obstacles):
 path_cache.clear()
 path_keys.clear()
 path_cursor=0
 grid.region=Rect2i(-118,-40,263,102)
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for z in range(-40,3):
  for x in range(41,145):
   grid.set_point_solid(Vector2i(x,z))
   if x<=118:grid.set_point_solid(Vector2i(-x,z))
 for box in obstacles:
  var r=box.grow(.32)
  var a=Vector2i((r.position/STEP).ceil())
  var b=Vector2i((r.end/STEP).floor())
  if b.x>=a.x and b.y>=a.y:grid.fill_solid_region(Rect2i(a,b-a+Vector2i.ONE))
 # Only the boarding queue may approach the narrow threshold.
 grid.fill_solid_region(Rect2i(-118,59,263,3))

func layout(seed_value):
 var rng=RandomNumberGenerator.new()
 rng.seed=seed_value
 var pool=[0,1,2,3,4,5]
 var result=[]
 for i in 3:result.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
 return result

func seat(slot,i):
 var side=Vector3.BACK if slot in [0,3] else Vector3.RIGHT
 return SPOTS[slot]+side*[0.,.78,-.78][i]

func cell(pos):
 return Vector2i((Vector2(pos.x,pos.z)/STEP).round())

func clear(c):
 return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

func nearest(pos):
 var c=cell(pos)
 if clear(c):return c
 for d in range(1,8):
  for x in range(-d,d+1):
   for y in range(-d,d+1):
    if clear(c+Vector2i(x,y)):return c+Vector2i(x,y)
 return c

func path(a,b):
 var start=nearest(a)
 var end=nearest(b)
 var out=[]
 if not clear(start) or not clear(end):return out
 # The static grid and resolved endpoints fully determine the route.
 var key=Vector4i(start.x,start.y,end.x,end.y)
 if path_cache.has(key):return path_cache[key].duplicate()
 for pt in grid.get_point_path(start,end):out.append(Vector3(pt.x,0,pt.y))
 if path_keys.size()==PATH_CACHE_LIMIT:
  path_cache.erase(path_keys[path_cursor])
  path_keys[path_cursor]=key
  path_cursor=(path_cursor+1)%PATH_CACHE_LIMIT
 else:
  path_keys.append(key)
 path_cache[key]=out.duplicate()
 return out

func advance(unit,dest,dt,pace):
 unit.plan-=dt
 if unit.plan<=0. or unit.route_cursor>=unit.route.size():
  unit.route=path(unit.pos,dest)
  unit.plan=.45+unit.id%4*.04
  unit.route_cursor=1 if unit.route.size()>1 else 0
 var left=pace*dt
 while left>0. and unit.route_cursor<unit.route.size():
  var goal=unit.route[unit.route_cursor]
  var d=unit.pos.distance_to(goal)
  unit.pos=unit.pos.move_toward(goal,left)
  left-=d
  if left>=0.:unit.route_cursor+=1
