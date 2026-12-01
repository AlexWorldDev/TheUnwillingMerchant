extends SceneTree
const E=preload("res://scripts/economy.gd")
const R=preload("res://scripts/supply_routes.gd")
var passed=0
var failed=0
func check(ok:bool,message:String):
 if ok: passed+=1
 else: failed+=1;push_error(message)
func game() -> E:
 var g=E.new(812)
 g.start();g.coins=10000;g.furnishings.supplies=2
 g.stock=[];g.town.events=[];g.town.stories=[]
 return g
func _initialize():
 check(R.PLACES.size()==10,"The map needs ten distinct suppliers, including farms, a mine and urban workshops")
 var keys:Dictionary={}
 for place in R.PLACES:
  keys[place.id]=true
  check(place.point.x>0 and place.point.x<1 and place.point.y>0 and place.point.y<1,"Every supplier must be on the map")
  var goods=R.offers(place.id)
  check(not goods.is_empty(),"Every clickable supplier must sell an actual selectable cargo")
  var selected:Dictionary={}
  for good in goods:
   selected[good.key]=1
   check(good.unit>0 and good.limit>0 and not good.name.is_empty(),"Cargo entries need actual products and positive bounded prices")
  var quote=R.quote(place.id,selected)
  check(quote.ok and quote.units==goods.size() and quote.cost==quote.goods_cost+int(place.fee),"A quote must include only selected goods and charge carriage once")
  var g=game()
  var before=g.coins
  var result=g.order_cargo(place.id,selected)
  check(result.ok and g.coins==before-int(quote.cost) and g.orders.size()==1,"Every map supplier must charge the exact itemised order once")
  check(not g.order_cargo(place.id,selected).ok and g.coins==before-int(quote.cost),"Repeated confirmation must never duplicate or charge an existing wagon")
  if int(place.days)>0:
   g.receive_order(result.uid)
   check(g.orders.size()==1 and g.stock.is_empty(),"A wagon must not unload before its saved arrival day")
  var raw=g.materials.duplicate()
  g.day=int(g.orders[0].ready_day)
  g.receive_order(result.uid)
  check(g.orders.is_empty(),"Each due map wagon must unload successfully")
  var count=0
  for good in goods:
   if good.type=="material": check(g.materials[good.id]==int(raw.get(good.id,0))+1,"Unloading must add exactly the chosen quantity of raw material")
   else: count+=1
  check(g.stock.size()==count and g.stock.all(func(item): return not item.fake and not item.stolen and item.condition==100),"Unloading must create exactly the chosen clean resale goods")
  var after=g.stock.size()
  g.receive_order(result.uid)
  check(g.stock.size()==after,"An unloaded manifest cannot grant goods a second time")
 check(keys.size()==10,"Map supplier identities must be unique")
 for selection in [{},{"item:axe":-1},{"item:axe":1.5},{"item:axe":99},{"item:bread":1},{"item:axe":NAN},{"item:axe":"1"}]:
  check(not R.quote("smith",selection).ok,"Unknown, empty, negative, noninteger or excessive cargo must be rejected")
 var g=game();g.furnishings.supplies=0
 check(not g.order_cargo("smith",{"item:axe":1}).ok and g.orders.is_empty(),"Locked trade contracts must not charge or dispatch")
 check(g.order_cargo("market",{"material:salt":3}).ok,"The town market must remain accessible before unlocking distant wagons")
 g=game();g.coins=1
 check(not g.order_cargo("smith",{"item:axe":1}).ok and g.orders.is_empty() and g.coins==1,"Unaffordable orders must be atomic")
 g=game()
 var result=g.order_cargo("caravan",{"item:ring":2,"material:oil":4})
 var manifest=g.orders[0].duplicate(true)
 var file="res://tests/supply-save.json"
 check(g.save_to(file),"An itemised wagon must save")
 var restored=E.new(1)
 check(restored.load_from(file) and JSON.stringify(restored.orders[0])==JSON.stringify(manifest),"Reload must preserve chosen quantities, agreed prices, departure and arrival")
 restored.day=int(manifest.ready_day)
 restored.shelf_placement=func(_batch): return false
 var oil=int(restored.materials.oil)
 restored.receive_order(manifest.uid)
 check(restored.orders.size()==1 and restored.stock.is_empty() and restored.materials.oil==oil,"Blocked shelving must preserve the entire paid mixed cargo without partially adding materials")
 restored.shelf_placement=func(_batch): return true
 restored.receive_order(manifest.uid)
 check(restored.orders.is_empty() and restored.stock.size()==2 and restored.materials.oil==oil+4,"Clearing space must unload the saved cargo exactly once")
 g=game();g.shelf_placement=func(_batch): return false
 result=g.order_cargo("mine",{"material:salt":9})
 g.day=int(g.orders[0].ready_day)
 var salt=int(g.materials.salt)
 g.receive_order(result.uid)
 check(g.orders.is_empty() and g.materials.salt==salt+9,"Raw-material wagons do not need physical item shelf capacity")
 g=game();g.orders=[{"supplier":"smith","ready_day":1,"uid":"legacy-wagon"}]
 g.save_to(file)
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(file));legacy.version=14
 var f=FileAccess.open(file,FileAccess.WRITE);f.store_string(JSON.stringify(legacy));f.close()
 restored=E.new(1)
 check(restored.load_from(file) and R.manifest(restored.orders[0]).size()==3,"Version14 saves must retain their original already-paid supplier bundle")
 restored.receive_order("legacy-wagon")
 check(restored.stock.size()==3 and restored.orders.is_empty(),"Legacy orders must unload their old three-item contents rather than a new cart selection")
 DirAccess.remove_absolute(file)
 print("SUPPLY_MAP_TESTS: ",passed," passed; ",failed," failed")
 quit(0 if failed==0 else 1)
