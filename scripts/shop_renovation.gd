extends RefCounted
const P=preload("res://scripts/production.gd")
const CELLS={"sign":0,"rug":1,"shelves":8,"lights":3,"alchemy":4,"kitchen":5,"planters":6,"supplies":7}
const SLOTS={"sign":Rect2(22,319,165,84),"rug":Rect2(1195,135,305,194),"lights":Rect2(1460,326,82,130),"alchemy":Rect2(354,374,136,120),"kitchen":Rect2(44,837,187,142),"planters":Rect2(374,675,100,106),"supplies":Rect2(1300,274,152,128)}

static func slot(id:String,level:int=1) -> Rect2:
 if id=="shelves": return Rect2(1125,649+302*(1-.25*level)-9,412,20)
 return SLOTS.get(id,Rect2())

static func begin(game,id:String) -> Dictionary:
 var d=P.lookup(P.UPGRADES,id)
 if d.is_empty() or not game.can_work(): return {"ok":false,"text":"Сейчас не до ремонта."}
 if not game.renovation.is_empty(): return {"ok":false,"text":"Сперва закончим начатую работу."}
 var level=int(game.furnishings[id])+1
 if level>int(d.max): return {"ok":false,"text":"Всё уже обустроено."}
 if game.cash_box_coins()<int(d.cost)*level: return {"ok":false,"text":"На эту работу пока не хватает монет."}
 game.renovation={"id":id,"level":level,"cost":int(d.cost)*level,"phase":"held","nails":[false,false,false,false]}
 return {"ok":true,"text":""}

static func place(game,point:Vector2) -> Dictionary:
 var r:Dictionary=game.renovation
 if r.is_empty(): return {"ok":false}
 var area=slot(r.id,int(r.level))
 if not area.grow(35).has_point(point): return {"ok":false,"text":"Здесь будет мешать. Подберём место получше."}
 r.phase="placed"
 return {"ok":true}

static func nails(game) -> Array:
 var r:Dictionary=game.renovation
 if r.is_empty(): return []
 var area=slot(r.id,int(r.level))
 if r.id=="shelves": return [area.position+Vector2(area.size.x*.08,10),area.position+Vector2(area.size.x*.32,10),area.position+Vector2(area.size.x*.68,10),area.position+Vector2(area.size.x*.92,10)]
 var inset=Vector2(minf(18,area.size.x*.15),minf(14,area.size.y*.20))
 return [area.position+inset,area.position+Vector2(area.size.x-inset.x,inset.y),area.end-inset,area.position+Vector2(inset.x,area.size.y-inset.y)]

static func hit(game,point:Vector2) -> Dictionary:
 var r:Dictionary=game.renovation
 if r.is_empty() or r.phase!="placed" or not game.can_work(): return {"ok":false}
 if int(game.furnishings[r.id])+1!=int(r.level): game.renovation={};return {"ok":false,"text":"Здесь уже всё изменилось."}
 var positions=nails(game)
 var index=-1
 var distance=INF
 for i in range(positions.size()):
  if r.nails[i]: continue
  var gap=point.distance_squared_to(positions[i])
  if gap<distance: distance=gap;index=i
 if index<0 or distance>32*32: return {"ok":false}
 if r.nails.count(false)==1 and game.cash_box_coins()<int(r.cost): return {"ok":false,"text":"Не хватает монет на завершение работы."}
 r.nails[index]=true
 if not r.nails.has(false):
  var id:String=r.id
  var message=game.upgrade_furniture(id)
  if int(game.furnishings[id])!=int(r.level): r.nails[index]=false;return {"ok":false,"text":message}
  game.renovation={}
  return {"ok":true,"installed":true,"text":"Держится крепко. Так лучше."}
 return {"ok":true,"installed":false,"text":""}

static func cancel(game):
 game.renovation={}
