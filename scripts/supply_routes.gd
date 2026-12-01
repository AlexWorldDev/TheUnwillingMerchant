extends RefCounted
## Locations on the painted map and validated, itemised wagon manifests.
const P=preload("res://scripts/production.gd")
const C=preload("res://scripts/catalog.gd")
const SHOP=Vector2(.526,.511)
const PLACES=[
 {"id":"market","name":"Торговая площадь","short":"Рынок","point":Vector2(.48,.44),"level":0,"days":0,"fee":0,"description":"Городские торговцы. Мелкие закупки поднесут к лавке в тот же день.","goods":[]},
 {"id":"farmer","name":"Двор крестьянской артели","short":"Артель","point":Vector2(.18,.68),"level":1,"days":1,"fee":3,"description":"Хлебные поля за западными воротами. Здесь собирают овощи, коренья и семена.","goods":[["material","vegetable",2,40],["material","root",2,40],["material","grain",2,40],["material","seed_root",1,20],["material","seed_vegetable",1,20],["item","bread",9,6]]},
 {"id":"herbalist","name":"Травница с Белого луга","short":"Белый луг","point":Vector2(.18,.24),"level":1,"days":1,"fee":4,"description":"Лесные гряды, сушильня и грибной погреб. Травы и семена для домашней варки.","goods":[["material","herb",3,40],["material","flower",3,30],["material","mushroom",3,30],["material","seed_herb",2,20],["material","seed_flower",3,20],["material","seed_mushroom",3,20],["material","seed_mint",2,20],["item","bottle",23,4]]},
 {"id":"smith","name":"Кузница у моста","short":"Кузница","point":Vector2(.65,.45),"level":1,"days":2,"fee":6,"description":"Кузнецы собирают заказ из готовой работы. Клинки, инструменты и дорожная утварь.","goods":[["item","axe",25,6],["item","dagger",38,6],["item","lantern",28,6],["item","crossbow",65,3],["item","scales",43,4]]},
 {"id":"weaver","name":"Красильня у Южных ворот","short":"Красильня","point":Vector2(.584,.591),"level":1,"days":2,"fee":4,"description":"В красильном дворе сушат шерстяное сукно. Отрезы можно брать по одному.","goods":[["item","cloth",32,8]]},
 {"id":"caravan","name":"Стоянка дальнего тракта","short":"Дальний тракт","point":Vector2(.85,.80),"level":2,"days":3,"fee":12,"description":"Купцы привозят украшения, книги и редкости. Дальний обоз стоит дороже местной телеги.","goods":[["item","ring",49,4],["item","book",60,4],["item","scales",43,4],["item","coins",57,3],["item","relic",72,3],["material","bottle",1,40],["material","oil",3,30]]},
 {"id":"mine","name":"Соляные копи Каменного кряжа","short":"Соляные копи","point":Vector2(.84,.24),"level":1,"days":3,"fee":5,"description":"Под каменным кряжем добывают соль. Везут мешками: для засолки, сыра и горячей кухни.","goods":[["material","salt",1,60]]},
 {"id":"apiary","name":"Пасека у старого сада","short":"Пасека","point":Vector2(.12,.47),"level":1,"days":2,"fee":4,"description":"Пасечники отпускают мёд и чистый воск. Пригодятся и у очага, и у алхимического стола.","goods":[["material","honey",3,40],["material","wax",2,40],["item","candles",14,6]]},
 {"id":"mill","name":"Нижняя водяная мельница","short":"Мельница","point":Vector2(.30,.60),"level":1,"days":1,"fee":2,"description":"Мельник мелет зерно для городских пекарей. Отпускает муку прямо из амбара.","goods":[["material","grain",2,60],["item","bread",9,8]]},
 {"id":"dairy","name":"Молочный двор за рекой","short":"Молочный двор","point":Vector2(.43,.81),"level":1,"days":1,"fee":3,"description":"Пастбища и сырный погреб. Молоко везут небольшими партиями, сыр — готовыми головками.","goods":[["material","milk",3,40],["item","cheese",22,6]]}
]

static func place(id:String) -> Dictionary:
 for p in PLACES:
  if p.id==id: return p
 return {}

static func offers(id:String) -> Array:
 var p=place(id)
 if p.is_empty(): return []
 var result:Array=[]
 if id=="market":
  for key in P.MATERIALS:
   result.append({"key":"material:"+key,"type":"material","id":key,"name":P.MATERIALS[key].name,"unit":int(P.MATERIALS[key].price),"limit":40})
 else:
  for row in p.goods:
   result.append({"key":str(row[0])+":"+str(row[1]),"type":row[0],"id":row[1],"name":P.MATERIALS[row[1]].name if row[0]=="material" else C.definition(row[1]).name,"unit":int(row[2]),"limit":int(row[3])})
 return result

static func quote(id:String,selection:Dictionary) -> Dictionary:
 var p=place(id)
 if p.is_empty(): return {"ok":false,"text":"Такого места на карте нет."}
 var available:Dictionary={}
 for offer in offers(id): available[offer.key]=offer
 var cargo:Array=[]
 var cost=0
 var units=0
 for key in selection:
  if not available.has(key): return {"ok":false,"text":"В этом месте такого товара не отпускают."}
  var value=selection[key]
  if not (value is int or value is float) or not is_finite(float(value)):
   return {"ok":false,"text":"Количество в заказе должно быть целым."}
  var offer:Dictionary=available[key]
  if float(value)!=floorf(float(value)) or float(value)<0 or float(value)>int(offer.limit):
   return {"ok":false,"text":"За раз здесь отпускают не больше %d: %s." % [int(offer.limit),offer.name]}
  var qty=int(value)
  if qty==0: continue
  cargo.append({"type":offer.type,"id":offer.id,"qty":qty,"unit":int(offer.unit)})
  cost+=qty*int(offer.unit); units+=qty
 if cargo.is_empty(): return {"ok":false,"text":"В накладной пока ничего нет."}
 if units>120: return {"ok":false,"text":"На одну телегу такой груз не поместится. Раздели его на несколько заказов."}
 return {"ok":true,"cost":cost+int(p.fee),"goods_cost":cost,"fee":int(p.fee),"days":int(p.days),"units":units,"cargo":cargo}

static func cargo_name(line:Dictionary) -> String:
 return str(P.MATERIALS[line.id].name) if line.type=="material" else str(C.definition(line.id).name)

static func manifest(order:Dictionary) -> Array:
 if order.has("cargo"): return order.cargo
 # Old saves retain exactly the bundle paid for before the map was added.
 var old=P.lookup(P.SUPPLIERS,str(order.supplier))
 var result:Array=[]
 if old.is_empty(): return result
 for id in old.materials: result.append({"type":"material","id":id,"qty":int(old.materials[id]),"unit":0})
 for id in old.stock:
  var found=false
  for line in result:
   if line.type=="item" and line.id==id: line.qty+=1; found=true; break
  if not found: result.append({"type":"item","id":id,"qty":1,"unit":ceili(float(old.cost)/maxi(1,old.stock.size()))})
 return result
