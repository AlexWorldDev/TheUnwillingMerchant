extends RefCounted
const SHAPES = {
 "ring":[[0,0]],"coins":[[0,0]],"bottle":[[0,0],[0,1]],
 "chalice":[[0,0],[1,0],[0,1],[1,1]],"dagger":[[0,0],[0,1]],
 "axe":[[0,0],[1,0],[0,1],[1,1],[0,2]],"relic":[[0,0],[1,0],[0,1],[1,1],[0,2],[1,2]],
 "book":[[0,0],[1,0],[0,1],[1,1]],"scales":[[0,0],[1,0],[2,0],[0,1],[1,1],[2,1],[0,2],[1,2],[2,2]],
 "cloth":[[0,0],[1,0],[2,0],[0,1],[1,1],[2,1]],"lantern":[[0,0],[1,0],[0,1],[1,1]],
 "crossbow":[[0,0],[1,0],[2,0],[0,1],[1,1],[2,1],[0,2],[1,2],[2,2]],
 "heal":[[0,0],[0,1]],"sleep":[[0,0],[0,1]],"perfume":[[0,0],[0,1]],"tonic":[[0,0],[0,1]],
 "ink":[[0,0],[0,1]],"antidote":[[0,0],[0,1]],"candles":[[0,0],[0,1],[0,2],[0,3]],
 "stew":[[0,0],[1,0],[0,1],[1,1]],"soup":[[0,0],[1,0],[0,1],[1,1]],"pie":[[0,0],[1,0],[0,1],[1,1]],
 "pickles":[[0,0],[0,1]],"roast":[[0,0],[1,0]],"cheese":[[0,0],[1,0]],"mead":[[0,0],[0,1]]}
static func shape(id: String, rotation: int = 0) -> Array[Vector2i]:
 var points: Array[Vector2i] = []
 for p in SHAPES.get(id,[[0,0]]):
  var v = Vector2i(p[0],p[1])
  for n in range(posmod(rotation,4)):
   v = Vector2i(-v.y,v.x)
  points.append(v)
 var origin = Vector2i(999,999)
 for p in points:
  origin.x = mini(origin.x,p.x)
  origin.y = mini(origin.y,p.y)
 for i in range(points.size()):
  points[i] -= origin
 return points
static func extent(points: Array[Vector2i]) -> Vector2i:
 var result = Vector2i.ONE
 for p in points:
  result.x = maxi(result.x,p.x+1)
  result.y = maxi(result.y,p.y+1)
 return result
static func fits(stock: Array,id: String,x: int,y: int,rot: int,cols: int,rows: int,ignore: String = "") -> bool:
 var occupied: Dictionary = {}
 for item in stock:
  if item.uid==ignore or not item.has("grid_x"):
   continue
  for p in shape(item.id,int(item.get("rotation",0))):
   occupied[p+Vector2i(int(item.grid_x),int(item.grid_y))] = true
 for p in shape(id,rot):
  p += Vector2i(x,y)
  if p.x<0 or p.y<0 or p.x>=cols or p.y>=rows or occupied.has(p):
   return false
 return true
static func place(stock: Array,item: Dictionary,cols: int,rows: int) -> bool:
 for rot in range(4):
  for y in range(rows):
   for x in range(cols):
    if fits(stock,item.id,x,y,rot,cols,rows,str(item.uid)):
     item.grid_x = x
     item.grid_y = y
     item.rotation = rot
     return true
 return false
static func place_batch(stock: Array,batch: Array,cols: int,rows: int) -> bool:
 var trial: Array = stock.duplicate(true)
 var placements: Array = []
 for source in batch:
  var item: Dictionary = source.duplicate(true)
  if not place(trial,item,cols,rows):
   return false
  trial.append(item)
  placements.append(item)
 for i in range(batch.size()):
  for key in ["grid_x","grid_y","rotation"]:
   batch[i][key] = placements[i][key]
 return true
