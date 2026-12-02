extends RefCounted
## Deterministic game state. No UI or scene dependencies.
const Catalog = preload("res://scripts/catalog.gd")
const Production = preload("res://scripts/production.gd")
const Storage = preload("res://scripts/storage.gd")
const Relations = preload("res://scripts/trade_relations.gd")
const Bargaining = preload("res://scripts/bargaining.gd")
const Authenticity = preload("res://scripts/authenticity.gd")
const Dialogues = preload("res://scripts/dialogues.gd")
const SpokenItems = preload("res://scripts/spoken_items.gd")
const Negotiation = preload("res://scripts/negotiation.gd")
const Town=preload("res://scripts/town_simulation.gd")
const Routes=preload("res://scripts/supply_routes.gd")
const Craft=preload("res://scripts/manual_crafting.gd")
const SAVE_VERSION = 16
var workbenches:Dictionary={}
var renovation:Dictionary={}
const FREEDOM_PRICE = 1200
const LORD_NAME = "барон Воронец"
var town: Dictionary = {}
var rng = RandomNumberGenerator.new()
var day: int = 1
var coins: int = 180
var reputation: Dictionary = {"town":0,"noble":0,"church":0,"shadow":0,"guild":0,"guard":0}
var personal_relations: Dictionary = {}
var citizen_records: Dictionary = {}
var pending_trade: Dictionary = {}
var cash_piles: Array = []
var cash_sequence: int = 0
var trade_log: Array = []
var trade_log_sequence: int = 0
var stock: Array = []
var ledger: Array = []
var visitor: Dictionary = {}
var served: int = 0
var capacity: int = 8
var income: int = 0
var spending: int = 0
var suspicion: int = 0
var day_opening: int = 180
var strike: int = 0
var won: bool = false
var lost: bool = false
var upgrade: int = 0
var news: String = "Караван добрался до города. На рынке обычные цены."
var demand: String = "Утварь"
var report: String = ""
var checks_left: int = 3
var inspected_today: bool = false
var closed: bool = false
var trading_open: bool = false
var furnishings: Dictionary = {"shelves":0,"sign":0,"rug":0,"lights":0,"alchemy":0,"kitchen":0,"planters":0,"supplies":0}
var materials: Dictionary = Production.STARTER.duplicate(true)
var jobs: Array = []
var pots: Array = [{},{}]
var orders: Array = []
var paid_week: int = 0
var arrears: int = 0
var missed_payments: int = 0
var tribute_paid: int = 0
var message: String = ""
var storage_rows_floor: int = 8
var shelf_placement: Callable

func _init(seed_value: int = 0):
 if seed_value == 0:
  rng.randomize()
 else:
  rng.seed = seed_value

func people() -> Array:
 return town.residents if not town.is_empty() else Catalog.PEOPLE

func citizen(index: int) -> Dictionary:
 return people()[index]

func profile_id(index: int) -> String:
 return str(citizen(index).get("archetype",citizen(index).id))

func story_choices() -> Array:
 return Town.choices(town,visitor) if visitor.get("type","")=="story" else []

func choose_story(choice: String) -> Dictionary:
 if visitor.get("type","")!="story": return {"ok":false,"text":""}
 var result=Town.decide(self,choice)
 if result.get("trade",false):
  var index=int(result.actor)
  served-=1
  if result.seller:
   var owned=clean_item(str(result.item))
   citizen(index).inventory.push_front(owned)
   visitor={"type":"seller","person":index,"item":owned,"town_goods":true}
   make_offers()
  else:
   visitor={"type":"buyer","person":index,"requests":[buyer_request(str(result.item),1,index)]}
  if not str(result.get("story_link","")).is_empty(): visitor.story_link=result.story_link
  result.text=visitor_words()
 return result

func start(open_immediately: bool=false):
 town=Town.create(int(rng.seed),day)
 var first = Catalog.create_item(rng,"axe")
 first.fake = false
 first.stolen = false
 first.royal = false
 first.condition = 86
 first.defects = 2
 first.known = ["material","condition","mark"]
 first.paid = 20
 stock.append(first)
 var second = Catalog.create_item(rng,"bottle")
 second.fake = false
 second.stolen = false
 second.royal = false
 second.known = ["material","condition","mark"]
 second.condition = 100
 second.defects = 0
 second.paid = 18
 stock.append(second)
 ensure_layout()
 record("Хозяин выделил лавку и сырьё. Вы крепостной барона Воронца; оброк — каждую неделю. Цена вольной: 1200 монет.")
 if open_immediately:
  open_shop()

func open_shop() -> bool:
 if trading_open or closed or won or lost:
  return false
 trading_open=true
 next_visitor()
 return true

func record(message: String):
 ledger.push_front("День %d • %s" % [day, message])
 if ledger.size() > 80:
  ledger.resize(80)

func daily_fee() -> int:
 return 4 + int(furnishings.alchemy) + int(furnishings.kitchen)

func week_number() -> int:
 return int((day-1)/7)+1

func tribute() -> int:
 return mini(180,90+(week_number()-1)*15)

func days_to_tribute() -> int:
 return 7-((day-1)%7)

func appeal() -> int:
 var total: int = 0
 for entry in Production.UPGRADES:
  total += int(furnishings[entry.id])*int(entry.appeal)
 return total

func customer_limit() -> int:
 return mini(20,8+int(appeal()/2))

func stock_limit() -> int:
 return 12*grid_rows()

func grid_rows() -> int:
 return maxi(storage_rows_floor,8+int(furnishings.shelves)*2)

func ensure_layout():
 # Legacy cell coordinates are read only as a migration hint, never a limit.
 for item in stock:
  if not item.has("location"):
   item.location="shelf"
   if item.has("grid_x"):
    item.physics_migrated=true
    item.physics_x=clampf((float(item.grid_x)+1.0)/12.0,.07,.93)
    item.physics_y=.18 if int(item.get("grid_y",0))<4 else .68
    item.physics_angle=float(item.get("rotation",0))*PI*.5

func place_on_shelves(batch: Array) -> bool:
 if shelf_placement.is_valid():
  return shelf_placement.call(batch)
 # Scene-independent fallback for headless model work. The live shop instead
 # reserves actual free rectangles in the shelf physics world, atomically.
 var Shapes=preload("res://scripts/physical_items.gd")
 var area=0.0
 for item in stock:
  if item.get("location","shelf") in ["shelf","alcove"]:
   area+=Shapes.geometry(item).area
 for item in batch:
  area+=Shapes.geometry(item).area
 if area>(565*197+412*302)*.60:
  return false
 for item in batch:
  item.location="shelf"
 return true

func move_stock(uid: String,x: int,y: int,rot: int) -> bool:
 for item in stock:
  if item.uid==uid and Storage.fits(stock,item.id,x,y,rot,12,grid_rows(),uid):
   item.grid_x = x
   item.grid_y = y
   item.rotation = posmod(rot,4)
   return true
 return false

func used_cells() -> int:
 var count: int = 0
 for item in stock:
  count += Storage.shape(item.id).size()
 return count

func can_work() -> bool:
 return not closed and not won and not lost and pending_trade.is_empty()

func price(item: Dictionary) -> int:
 var bonus=Catalog.mark_bonus(item)
 var v = Catalog.true_value(item)-bonus
 if Catalog.definition(item.id).kind == demand:
  v = roundi(v * 1.3)
 if not town.is_empty():
  if town.scene=="famine" and item.id in Town.FOODS: v=roundi(v*1.5)
  if "civil_war" in town.active and Catalog.definition(item.id).kind=="Оружие": v=roundi(v*1.35)
  if "plague" in town.active and Catalog.definition(item.id).kind=="Зелья": v=roundi(v*1.35)
  v=roundi(v*Town.market_multiplier(town,item))
 return v+bonus

func next_visitor():
 if served >= capacity or won or lost or closed or not trading_open:
  visitor = {}
  return
 checks_left = 3 + upgrade
 if not town.is_empty() and served<mini(3,capacity):
  var story_visit=Town.due_visit(town,day)
  if not story_visit.is_empty():
   visitor=story_visit
   remember_visit(int(visitor.person))
   return
 if day >= 3 and not inspected_today and (served == 3 or suspicion >= 40) and (town.is_empty() or Town.eligible(town).any(func(p): return p.faction=="guard")):
  var guards:Array=[]
  for p in people():
   if p.faction=="guard" and p.get("alive",true) and p.get("present",true) and p.get("age",18)>=16: guards.append(int(p.get("index",people().find(p))))
  if guards.is_empty(): guards.append(0)
  visitor = {"type":"inspection", "person":guards[rng.randi_range(0,guards.size()-1)], "patience":3}
  inspected_today = true
  remember_visit(int(visitor.person))
  return
 var person: int = Town.choose_customer(town,day) if not town.is_empty() else rng.randi_range(0,Catalog.PEOPLE.size()-1)
 if person<0:
  visitor={}
  served=capacity
  return
 var buying: bool = not (day==1 and served==0) and (served % 2 == 1 or rng.randf()<0.28)
 if buying:
  visitor = {"type":"buyer","person":person,"requests":[]}
  ensure_bargaining_visit()
  var entries=Catalog.all_items()
  var used: Dictionary={}
  for i in range(rng.randi_range(1,3)):
   var id: String=stock[rng.randi_range(0,stock.size()-1)].id if i==0 and not stock.is_empty() and rng.randf()<0.75 else entries[rng.randi_range(0,entries.size()-1)].id
   if not town.is_empty():
    if i==0 and int(citizen(person).get("hunger_days",0))>0: id="bread"
    elif i==0 and rng.randf()<.65: id=Town.preferred_item(citizen(person))
   while used.has(id):
    id=entries[rng.randi_range(0,entries.size()-1)].id
   used[id]=true
   visitor.requests.append(buyer_request(id,2 if rng.randf()<0.25 else 1,person))
 else:
  var item: Dictionary = Catalog.create_item(rng)
  if day == 1 and served == 0:
   person = 0
   item = Catalog.create_item(rng,"chalice")
   item.fake = false
   item.stolen = false
   item.royal = false
   item.condition = 86
   item.defects = 2
  var apparent: int = Catalog.definition(item.id).value+Catalog.mark_bonus(item)
  var pricing=seller_pricing(person)
  visitor = {"type":"seller", "person":person, "item":item, "offer":maxi(1,roundi(apparent*float(pricing.effective_rate))),"pricing":pricing, "limit":1, "patience":3,"turns":0}
  if not town.is_empty():
   visitor.town_goods=true
   if day==1 and served==0: citizen(person).inventory.push_front(item)
  ensure_bargaining_visit()
 make_offers()
 remember_visit(int(visitor.person))

func make_offers():
 if visitor.get("type","")=="buyer":
  ensure_buyer_requests()
  return
 if visitor.is_empty() or not visitor.has("item"):
  return
 if visitor.get("town_goods",false):
  var goods:Array=citizen(int(visitor.person)).inventory
  if goods.is_empty():
   var index=int(visitor.person)
   visitor={"type":"buyer","person":index,"requests":[]}
   visitor.requests.append(buyer_request(Town.preferred_item(citizen(index)),1,index))
   return
  visitor.offers=[]
  for n in range(mini(3,goods.size())):
   var owned:Dictionary=goods[n].duplicate(true)
   var pricing=seller_pricing(int(visitor.person))
   var price=maxi(1,roundi((Catalog.definition(owned.id).value+Catalog.mark_bonus(owned))*float(pricing.effective_rate)))
   var quote={"item":owned,"offer":price,"pricing":pricing,"limit":1,"patience":3,"turns":0}
   prepare_quote(quote,int(visitor.person))
   visitor.offers.append(quote)
  layout_offers()
  select_offer(str(visitor.offers[0].item.uid))
  return
 var offers: Array = []
 offers.append({"item":visitor.item,"offer":visitor.offer,"limit":visitor.limit,"pricing":visitor.get("pricing",{}),"patience":3,"turns":0})
 prepare_quote(offers[0],int(visitor.person))
 if visitor.type=="seller":
  for i in range(rng.randi_range(0,2)):
   var item: Dictionary = Catalog.create_item(rng)
   var pricing=seller_pricing(int(visitor.person))
   offers.append({"item":item,"offer":maxi(1,roundi((Catalog.definition(item.id).value+Catalog.mark_bonus(item))*float(pricing.effective_rate))),"pricing":pricing,"limit":1,"patience":3,"turns":0})
   prepare_quote(offers.back(),int(visitor.person))
 visitor.offers = offers
 layout_offers()
 select_offer(str(offers[0].item.uid))

func layout_offers():
 if visitor.get("type","")!="seller":
  return
 var placed: Array = []
 for offer in visitor.get("offers",[]):
  Storage.place(placed,offer.item,12,4)
  placed.append(offer.item)

func visitor_words() -> String:
 if visitor.is_empty():
  return ""
 if visitor.type=="story":
  return Town.words(town,visitor)
 if visitor.type=="inspection":
  return say("inspection_intro",{},"arrival")
 var person: Dictionary=citizen(int(visitor.person))
 var trust=personal_relation(int(visitor.person))
 var seller=visitor.type=="seller"
 if not seller: ensure_buyer_requests()
 var business=say("seller_intro" if seller else "buyer_intro",{} if seller else {"wants":buyer_wants()},"arrival")
 var values={"business":business}
 if visitor.get("bargaining_visit",{}).get("urgent",false):
  return say("urgent_sell" if seller else "urgent_buy",values,"arrival")
 if trust>=25: return say("friendly",values,"arrival")
 if trust<=-25: return say("hostile",values,"arrival")
 var words=preload("res://scripts/dialogue_people.gd").line(person.get("archetype",person.id),speech_seed(),business)
 if not town.is_empty():
  var local_news=Town.personal_news(town,int(visitor.person),day)
  if not local_news.is_empty(): words=local_news+business
 if not town.is_empty() and int(person.get("hunger_days",0))>2: words="Дома с едой совсем худо. "+business
 return words

func selected_offer_words() -> String:
 if visitor.get("presentation_pending",false):
  return say("presentation",{},str(visitor.item.uid))
 if not visitor.has("item") or not visitor.has("offer"):
  return visitor_words()
 var reference: String=Catalog.TRADE_REFERENCES.get(visitor.item.id,"этот товар")
 var kind="buyer_quote" if visitor.type=="buyer" else ("copy_seller_quote" if visitor.get("seller_disclosed",false) else "seller_quote")
 return say(kind,{"item":reference,"price":visitor.offer},str(visitor.item.uid)+":"+str(visitor.offer))

func speech_seed() -> String:
 if visitor.is_empty():
  return "%d:%d" % [day,served]
 if not visitor.has("speech_seed"):
  visitor.speech_seed="%d:%d:%d:%s" % [day,served,int(visitor.person),str(rng.state)]
 return str(visitor.speech_seed)

func say(kind: String,values: Dictionary={},token: String="") -> String:
 var seed_text=speech_seed()
 values=values.duplicate(true)
 if values.has("wants") and visitor.get("type","")=="buyer":
  var grammar=SpokenItems.words(visitor.get("requests",[]))
  for field in ["goods","needed","found"]:
   values[field]=grammar[field]
 if visitor.is_empty():
  return Dialogues.line(kind,seed_text+":"+token,values)
 if not visitor.has("speech_cache"):
  visitor.speech_cache={}
 var key=str(Dialogues.REVISION)+":"+kind+":"+token+":"+JSON.stringify(values)
 # Ignore pre-change cached questions about copies in existing saves.
 if kind=="presentation":
  key="neutral:"+key
 if not visitor.speech_cache.has(key):
  visitor.speech_cache[key]=Dialogues.for_person(kind,seed_text+":"+token,values,profile_id(int(visitor.person)))
 return str(visitor.speech_cache[key])

func evening_words() -> String:
 return Dialogues.line("evening","%d:%s" % [day,str(rng.seed)])

func seller_pricing(person: int) -> Dictionary:
 var goodwill=1.0-float(reputation[citizen(person).faction])*.002
 var rate=rng.randf_range(.65,1.10)
 return {"random_rate":rate,"faction_factor":goodwill,"effective_rate":rate*goodwill}

func buyer_request(id: String, qty: int, person: int) -> Dictionary:
 var goodwill=1.0+float(reputation[citizen(person).faction])*0.002
 var offer_rate=roundi(rng.randf_range(0.80,1.05)*10000)
 var random_rate=offer_rate/10000.0
 offer_rate=roundi(offer_rate*goodwill)
 var context=ensure_bargaining_visit() if visitor.get("type","")=="buyer" and int(visitor.person)==person else Bargaining.visit(rng,profile_id(person),false)
 return {"id":id,"qty":qty,"offer_rate":offer_rate,"initial_rate":offer_rate,"initial_offers":{},"counter_offers":{},"limit_rate":offer_rate,"authenticity":true,"presentations":{},"negotiations":{},"pricing":{"random_rate":random_rate,"faction_factor":goodwill,"effective_rate":offer_rate/10000.0},"bargaining":Bargaining.roll(rng,profile_id(person),Catalog.definition(id).kind,false,context),"patience":3,"turns":0}

func ensure_buyer_requests():
 if visitor.get("type","")!="buyer":
  return
 if visitor.has("requests"):
  visitor.erase("offers")
  return
 # Convert old visitors without moving or inventing a single stock item.
 var requests: Array=[]
 var offers: Array=visitor.get("offers",[])
 if offers.is_empty() and visitor.has("item"):
  offers=[{"item":visitor.item,"offer":visitor.get("offer",5),"limit":visitor.get("limit",5),"patience":visitor.get("patience",3),"turns":visitor.get("turns",0)}]
 for offer in offers:
  var value=maxi(1,price(offer.item))
  requests.append({"id":offer.item.id,"qty":1,"offer_rate":roundi(float(offer.offer)*10000/value),"limit_rate":roundi(float(offer.limit)*10000/value),"patience":int(offer.get("patience",3)),"turns":int(offer.get("turns",0))})
  if visitor.has("item") and visitor.item.uid==offer.item.uid:
   for key in ["item","offer","limit","patience","turns"]:
    visitor[key]=offer.get(key,visitor.get(key))
 visitor.requests=requests
 if visitor.has("item"):
  visitor.request_id=visitor.item.id
 visitor.erase("offers")

func buyer_wants() -> String:
 return str(SpokenItems.words(visitor.get("requests",[])).wants)

func requested(id: String) -> Dictionary:
 for request in visitor.get("requests",[]):
  if request.id==id and int(request.qty)>0:
   return request
 return {}

func select_buyer_stock(uid: String,automatic: bool=true) -> bool:
 if not pending_trade.is_empty(): return false
 if visitor.get("type","")!="buyer":
  return false
 ensure_buyer_requests()
 for item in stock:
  if item.uid!=uid:
   continue
  var request=requested(item.id)
  if request.is_empty():
   return false
  visitor.item=item.duplicate(true)
  visitor.request_id=item.id
  var value=price(item)
  visitor.presentation_pending=false
  visitor.erase("presentation")
  if request.get("authenticity",false):
   if not request.get("presentations",{}).has(uid):
    visitor.presentation_pending=true
    for field in ["offer","initial_offer","limit","limit_base","bargaining","pricing"]:
     visitor.erase(field)
    if automatic:
     present_item(not bool(item.fake) or bool(item.get("sell_as_original",false)))
    return true
   visitor.presentation=request.presentations[uid].duplicate(true)
   value=price(Authenticity.valued_item(item,bool(visitor.presentation.accepted_original)))
  if not request.has("initial_rate"):
   request.initial_rate=request.offer_rate
  if not request.has("initial_offers"):
   request.initial_offers={}
  if not request.has("counter_offers"):
   request.counter_offers={}
  if not request.initial_offers.has(uid):
   var initial=maxi(1,roundi(value*int(request.initial_rate)/10000.0))
   request.initial_offers[uid]=mini(initial,maxi(1,buyer_budget())) if request.has("bargaining") else initial
  visitor.initial_offer=int(request.initial_offers[uid])
  visitor.offer=int(request.counter_offers.get(uid,visitor.initial_offer))
  visitor.limit_base=maxi(1,roundi(value*int(request.limit_rate)/10000.0))
  visitor.erase("bargaining")
  if request.has("bargaining"):
   visitor.bargaining=request.bargaining.duplicate(true)
  visitor.pricing=request.get("pricing",{}).duplicate(true)
  refresh_personal_limit()
  visitor.patience=int(request.patience)
  visitor.turns=int(request.turns)
  visitor.negotiation=request.negotiations.get(uid,Negotiation.fresh()) if request.has("negotiations") else {}
  trace_quote()
  return true
 return false

func sale_preference_locked(uid: String) -> bool:
 if visitor.get("type","")!="buyer": return false
 for request in visitor.get("requests",[]):
  if request.get("presentations",{}).has(uid): return true
 return false

func set_sale_preference(uid: String,enabled: bool) -> bool:
 if sale_preference_locked(uid): return false
 for item in stock:
  if str(item.uid)==uid and bool(item.fake):
   item.sell_as_original=enabled
   return true
 return false

func clear_buyer_selection():
 for key in ["item","request_id","offer","limit","limit_base","initial_offer","bargaining","pricing","presentation_pending","presentation","negotiation","patience","turns"]:
  visitor.erase(key)

func complete_buyer_request(refused: bool=false):
 var id: String=visitor.get("request_id",visitor.get("item",{}).get("id",""))
 for i in range(visitor.get("requests",[]).size()):
  var request: Dictionary=visitor.requests[i]
  if request.id!=id:
   continue
  request.qty=int(request.qty)-1
  if refused or int(request.qty)<=0:
   visitor.requests.remove_at(i)
  break
 clear_buyer_selection()
 if visitor.has("bargaining_visit") and buyer_budget()<=0:
  visitor.requests=[]
 if visitor.get("requests",[]).is_empty():
  served+=1
  visitor={}

func select_offer(uid: String) -> bool:
 if not pending_trade.is_empty(): return false
 if visitor.get("type","")!="seller":
  return false
 for offer in visitor.get("offers",[]):
  if offer.item.uid==uid:
   if not offer.has("initial_offer"):
    offer.initial_offer=offer.offer
   if not offer.has("limit_base"):
    offer.limit_base=float(offer.limit)/Relations.limit_factor(personal_relation(int(visitor.person)),true)
   for key in ["item","offer","limit","limit_base","initial_offer","patience","turns"]:
    visitor[key] = offer[key]
   visitor.erase("bargaining")
   if offer.has("bargaining"):
    visitor.bargaining=offer.bargaining.duplicate(true)
   visitor.pricing=offer.get("pricing",{}).duplicate(true)
   visitor.seller_disclosed=bool(offer.get("seller_disclosed",false))
   visitor.accusation=offer.get("accusation",{}).duplicate(true)
   visitor.negotiation=offer.get("negotiation",{})
   refresh_personal_limit()
   trace_quote()
   return true
 return false

func sync_offer():
 if visitor.get("type","")=="buyer":
  var request=requested(visitor.item.id)
  if not request.is_empty():
   request.offer_rate=roundi(float(visitor.offer)*10000/maxi(1,price(visitor.item)))
   if not request.has("counter_offers"):
    request.counter_offers={}
   request.counter_offers[str(visitor.item.uid)]=visitor.offer
   request.patience=int(visitor.patience)
   request.turns=int(visitor.turns)
   if visitor.has("negotiation"):
    if not request.has("negotiations"): request.negotiations={}
    request.negotiations[str(visitor.item.uid)]=visitor.negotiation
  return
 for offer in visitor.get("offers",[]):
  if offer.item.uid==visitor.item.uid:
   for key in ["offer","limit","limit_base","initial_offer","patience","turns","seller_disclosed","accusation","pricing","negotiation"]:
    if not visitor.has(key):
     continue
    offer[key] = visitor[key]

func finish_offer():
 if visitor.get("type","")=="buyer":
  complete_buyer_request()
  return
 if visitor.has("offers"):
  for i in range(visitor.offers.size()):
   if visitor.offers[i].item.uid==visitor.item.uid:
    visitor.offers.remove_at(i)
    break
  if not visitor.offers.is_empty():
   select_offer(visitor.offers[0].item.uid)
   layout_offers()
   return
 served += 1
 visitor = {}

func change_rep(faction: String, amount: int):
 reputation[faction] = clampi(int(reputation[faction])+amount,-100,100)

func personal_relation(person: int) -> float:
 return float(personal_relations.get(citizen(person).id,0.0))

func change_personal_relation(person: int,amount: float) -> float:
 var id: String=citizen(person).id
 var before=personal_relation(person)
 personal_relations[id]=clampf(before+amount,-100,100)
 return float(personal_relations[id])-before

func citizen_record(person: int) -> Dictionary:
 return citizen_records.get(citizen(person).id,{"visits":0,"trades":0,"volume":0,"failed_bids":0,"last_day":0})

func remember_visit(person: int):
 if not town.is_empty(): citizen(person).met=true
 var data=citizen_record(person)
 data.visits=int(data.visits)+1
 data.last_day=day
 citizen_records[citizen(person).id]=data

func remember_trade(person: int,amount: int,success: bool):
 var data=citizen_record(person)
 if success:
  data.trades=int(data.trades)+1
  data.volume=int(data.volume)+amount
 else:
  data.failed_bids=int(data.failed_bids)+1
 data.last_day=day
 citizen_records[citizen(person).id]=data

func ensure_bargaining_visit() -> Dictionary:
 if visitor.is_empty() or not visitor.get("type","") in ["buyer","seller"]:
  return {}
 if not visitor.has("bargaining_visit"):
  visitor.bargaining_visit=Bargaining.visit(rng,profile_id(int(visitor.person)),visitor.type=="seller")
  if not town.is_empty() and visitor.type=="buyer": visitor.bargaining_visit.budget=mini(int(visitor.bargaining_visit.budget),int(citizen(int(visitor.person)).wealth))
 return visitor.bargaining_visit

func buyer_budget() -> int:
 var context=ensure_bargaining_visit()
 return maxi(0,int(context.get("budget",0))-int(context.get("spent",0)))

func trade_snapshot(title: String) -> Dictionary:
 var person_index=int(visitor.get("person",0))
 var person: Dictionary=citizen(person_index)
 var result={"day":day,"title":title,"name":person.name,"role":person.role,"person_id":person.id,"seller":visitor.get("type","")=="seller"}
 if not visitor.has("item"):
  return result
 var item: Dictionary=visitor.item
 var entry=Catalog.definition(item.id)
 var relation=personal_relation(person_index)
 result.merge({"item_name":entry.name,"uid":str(item.uid),"price":Catalog.price_breakdown(item),"condition":item.condition,
  "market_value":price(item),"demand_factor":1.3 if entry.kind==demand else 1.0,"paid":int(item.get("paid",0)),
  "initial":int(visitor.get("initial_offer",visitor.get("offer",0))),"current":int(visitor.get("offer",0)),"limit":int(visitor.get("limit",0)),
  "bargaining":visitor.get("bargaining",{}).duplicate(true),"budget":buyer_budget() if visitor.has("bargaining") and not result.seller else -1,
  "relation_before":relation,"faction_before":int(reputation[person.faction]),"patience":int(visitor.get("patience",0)),"coins_before":coins,
  "pricing":visitor.get("pricing",{}).duplicate(true),"presentation":visitor.get("presentation",{}).duplicate(true),
  "copy_value":price(Authenticity.valued_item(item,false)),"original_value":price(Authenticity.valued_item(item,true)),"seller_disclosed":bool(visitor.get("seller_disclosed",false))})
 return result

func append_trade_log(entry: Dictionary):
 trade_log_sequence+=1
 entry.seq=trade_log_sequence
 trade_log.append(entry.duplicate(true))
 if trade_log.size()>200:
  trade_log.pop_front()

func trace_quote():
 if not visitor.has("item"):
  return
 if not visitor.has("logged_quotes"):
  visitor.logged_quotes={}
 var uid=str(visitor.item.uid)
 if visitor.logged_quotes.has(uid):
  return
 visitor.logged_quotes[uid]=true
 var entry=trade_snapshot("Начало торга за вещь")
 entry.message="Выбранные случайные параметры зафиксированы до конца этой встречи."
 append_trade_log(entry)

func trace_result(entry: Dictionary,accepted: bool,delta: float,raw: float):
 var index=int(visitor.person)
 var original=float(entry.initial)
 var adverse=maxf(0,(original-float(entry.amount) if entry.seller else float(entry.amount)-original)/maxf(1,original))
 var uid=str(entry.uid)
 if not visitor.has("trade_relation_totals"):
  visitor.trade_relation_totals={}
 visitor.trade_relation_totals[uid]=float(visitor.trade_relation_totals.get(uid,0))+delta
 entry.merge({"title":"Сделка принята" if accepted else "Цена отклонена","accepted":accepted,"adverse":adverse,
  "multiplier":pow(maxf(0,1-adverse),2),"raw_relation":raw,"relation_delta":delta,"relation_after":personal_relation(index),
  "item_relation_total":visitor.trade_relation_totals[uid],"faction_after":int(reputation[citizen(index).faction]),
  "budget_after":buyer_budget() if visitor.has("bargaining") and not entry.seller else -1,"patience":int(visitor.patience)},true)
 entry.coins_after=coins

func trace_blocked(amount: int,reason: String):
 var entry=trade_snapshot("Предложение не отправлено")
 entry.amount=amount
 entry.message=reason
 append_trade_log(entry)

func clear_trade_log():
 trade_log.clear()
 trade_log_sequence+=1

func negotiation_state() -> Dictionary:
 if not visitor.has("negotiation") or visitor.negotiation.is_empty():
  visitor.negotiation=Negotiation.fresh()
  # Recover the last submitted price from older mid-bargain saves without
  # granting another roll or charging the old relationship losses again.
  if visitor.has("item") and int(visitor.get("turns",0))>0:
   for i in range(trade_log.size()-1,-1,-1):
    var entry: Dictionary=trade_log[i]
    if str(entry.get("uid",""))==str(visitor.item.uid) and entry.has("raw_relation") and not entry.get("accepted",true):
     visitor.negotiation.last_player=int(entry.amount)
     visitor.negotiation.attempts=int(visitor.turns)
     visitor.negotiation.penalties=int(visitor.turns)
     visitor.negotiation.final_claimed=true
     break
 return visitor.negotiation

func negotiation_bounds() -> Vector2i:
 if not visitor.has("item"): return Vector2i(1,9999)
 return Negotiation.bounds(negotiation_state(),visitor.get("type","")=="seller")

func log_authenticity(title: String,detail: Dictionary,before: float,raw: float):
 var entry=trade_snapshot(title)
 var after=personal_relation(int(visitor.person))
 var uid=str(visitor.item.uid)
 if not visitor.has("trade_relation_totals"):
  visitor.trade_relation_totals={}
 visitor.trade_relation_totals[uid]=float(visitor.trade_relation_totals.get(uid,0))+after-before
 entry.auth_detail=detail.duplicate(true)
 entry.auth_before=before
 entry.auth_after=after
 entry.auth_raw=raw
 entry.auth_delta=after-before
 entry.auth_total=visitor.trade_relation_totals[uid]
 append_trade_log(entry)

func accuse_counterfeit() -> Dictionary:
 if visitor.get("type","")!="seller" or not visitor.has("item"):
  return {"ok":false,"text":""}
 if not visitor.get("accusation",{}).is_empty():
  if int(visitor.accusation.get("speech_revision",0))!=Dialogues.REVISION:
   var kinds={"already_disclosed":"fake_already","stubborn":"fake_stubborn","exposed":"fake_apology","false_believed":"false_believed","false_rejected":"false_accusation"}
   var kind: String=kinds.get(visitor.accusation.outcome,"fake_already")
   visitor.accusation.text=say(kind,{"price":visitor.initial_offer},str(visitor.item.uid))
   visitor.accusation.speech_revision=Dialogues.REVISION
   sync_offer()
  return visitor.accusation.duplicate(true)
 refresh_personal_limit()
 var item: Dictionary=visitor.item
 var person=int(visitor.person)
 var before=personal_relation(person)
 var prior=int(visitor.initial_offer)
 var genuine_value=price(Authenticity.valued_item(item,true))
 var copy_value=price(Authenticity.valued_item(item,false))
 var detail={"actual_fake":bool(item.fake),"original_value":genuine_value,"copy_value":copy_value,"previous_initial":prior,"chance":0.0,"roll":-1.0,"penalty_rate":0.0,"penalty_basis":0}
 var outcome=""
 var kind=""
 var raw=0.0
 var revise=false
 if item.fake and (visitor.get("seller_disclosed",false) or prior<=ceili(copy_value*1.15)):
  visitor.seller_disclosed=true
  outcome="already_disclosed"
  kind="fake_already"
 elif item.fake:
  detail.chance=Authenticity.stubborn_chance(profile_id(person))
  detail.roll=rng.randf()
  if float(detail.roll)<float(detail.chance):
   outcome="stubborn"
   kind="fake_stubborn"
  else:
   outcome="exposed"
   kind="fake_apology"
   revise=true
 else:
  detail.chance=.05
  detail.roll=rng.randf()
  if float(detail.roll)<.05:
   outcome="false_believed"
   kind="false_believed"
   revise=true
  else:
   outcome="false_rejected"
   kind="false_accusation"
   detail.penalty_rate=.03
   detail.penalty_basis=genuine_value
   raw=-.03*genuine_value
   change_personal_relation(person,raw)
   visitor.offer=prior
 if revise:
  var revised=maxi(1,floori(copy_value*rng.randf_range(.70,.95))) if item.fake else copy_value
  visitor.offer=revised
  visitor.initial_offer=revised
  visitor.seller_disclosed=true
  visitor.negotiation=Negotiation.fresh()
  visitor.pricing={"valuation":"copy","random_rate":revised/float(maxi(1,copy_value)),"faction_factor":1.0,"effective_rate":revised/float(maxi(1,copy_value))}
  visitor.limit_base=Bargaining.limit(revised,visitor.bargaining,0,true) if visitor.has("bargaining") else revised
 refresh_personal_limit()
 detail.outcome=outcome
 detail.new_initial=int(visitor.initial_offer)
 detail.actual_limit=int(visitor.limit)
 var words=say(kind,{"price":visitor.offer},str(item.uid))
 visitor.accusation={"ok":revise,"text":words,"outcome":outcome,"speech_revision":Dialogues.REVISION}
 sync_offer()
 log_authenticity("Проверка заявления «Это подделка!»",detail,before,raw)
 return visitor.accusation.duplicate(true)

func present_item(original: bool) -> Dictionary:
 if visitor.get("type","")!="buyer" or not visitor.has("item"):
  return {"ok":false,"text":""}
 var request=requested(visitor.item.id)
 if request.is_empty():
  return {"ok":false,"text":""}
 var uid=str(visitor.item.uid)
 if not request.has("presentations"):
  request.presentations={}
 if request.presentations.has(uid):
  select_buyer_stock(uid)
  var past: Dictionary=request.presentations[uid]
  if int(past.get("speech_revision",0))!=Dialogues.REVISION:
   var kind="buyer_detected" if past.detected else ("buyer_quote" if past.claim_original else "buyer_copy")
   past.words=say(kind,{"price":visitor.initial_offer,"item":Catalog.TRADE_REFERENCES.get(visitor.item.id,"этот товар")},uid+":presentation")
   past.speech_revision=Dialogues.REVISION
   visitor.presentation=past.duplicate(true)
  return {"ok":true,"text":str(request.presentations[uid].get("words",selected_offer_words()))}
 var person=int(visitor.person)
 var item: Dictionary=visitor.item
 var before=personal_relation(person)
 var genuine_value=price(Authenticity.valued_item(item,true))
 var copy_value=price(Authenticity.valued_item(item,false))
 var context=ensure_bargaining_visit()
 var chance=clampf(Authenticity.detection_chance(profile_id(person),Catalog.definition(item.id).kind)+float(citizen(person).get("education",0))*.15,.03,.95)
 var roll=rng.randf() if original and item.fake else -1.0
 var caught=original and item.fake and roll<chance
 var data={"claim_original":original,"accepted_original":original and not caught,"detected":caught,"actual_fake":bool(item.fake),"chance":chance,"roll":roll}
 var raw=0.0
 if caught:
  raw=-genuine_value*.05
  change_personal_relation(person,raw)
  context.deception_points=maxf(.10,float(context.get("deception_points",0)))
 request.presentations[uid]=data
 request.authenticity=true
 request.get("initial_offers",{}).erase(uid)
 request.get("counter_offers",{}).erase(uid)
 select_buyer_stock(uid)
 var words=say("buyer_detected" if caught else ("buyer_quote" if original else "buyer_copy"),{"price":visitor.offer,"item":Catalog.TRADE_REFERENCES.get(item.id,"этот товар")},uid+":presentation")
 data.words=words
 data.speech_revision=Dialogues.REVISION
 visitor.presentation=data.duplicate(true)
 var detail=data.duplicate(true)
 detail.merge({"outcome":"detected" if caught else ("original_claim" if original else "declared_copy"),"original_value":genuine_value,"copy_value":copy_value,
  "previous_initial":mini(buyer_budget(),maxi(1,roundi(genuine_value*int(request.initial_rate)/10000.0))),"new_initial":visitor.initial_offer,"penalty_rate":.05 if caught else 0.0,"penalty_basis":genuine_value if caught else 0,"distrust_points":float(context.get("deception_points",0))},true)
 log_authenticity("Заявление подлинности нашего товара",detail,before,raw)
 return {"ok":true,"text":words,"detected":caught}

func prepare_quote(offer: Dictionary,person: int):
 if not offer.has("pricing"):
  offer.pricing={}
 offer.seller_disclosed=bool(offer.item.fake) and rng.randf()<.35
 if offer.seller_disclosed:
  offer.offer=maxi(1,roundi(price(offer.item)*float(offer.get("pricing",{}).get("effective_rate",1))))
  offer.pricing["valuation"]="copy"
 offer.initial_offer=offer.offer
 offer.negotiation=Negotiation.fresh()
 var context=ensure_bargaining_visit()
 offer.bargaining=Bargaining.roll(rng,profile_id(person),Catalog.definition(offer.item.id).kind,true,context)
 offer.limit_base=Bargaining.limit(int(offer.initial_offer),offer.bargaining,0,true)
 offer.limit=Bargaining.limit(int(offer.initial_offer),offer.bargaining,personal_relation(person),true)

func refresh_personal_limit():
 var seller=visitor.get("type","")=="seller"
 if visitor.has("bargaining"):
  visitor.bargaining.distrust_points=float(visitor.get("bargaining_visit",{}).get("deception_points",0))
  visitor.limit=Bargaining.limit(int(visitor.initial_offer),visitor.bargaining,personal_relation(int(visitor.person)),seller,buyer_budget() if not seller else -1)
  return
 var factor=Relations.limit_factor(personal_relation(int(visitor.person)),seller)
 if not visitor.has("initial_offer"):
  visitor.initial_offer=visitor.offer
 if not visitor.has("limit_base"):
  visitor.limit_base=float(visitor.limit)/factor
 var limit=maxi(1,roundi(float(visitor.limit_base)*factor))
 visitor.limit=mini(limit,int(visitor.initial_offer)) if seller else maxi(limit,int(visitor.initial_offer))

func negotiate(amount: int,defer_payment: bool=false) -> Dictionary:
 if not pending_trade.is_empty():
  return {"ok":false,"pending":true,"text":payment_words()}
 if visitor.get("presentation_pending",false):
  trace_blocked(amount,"Сначала нужно заявить подлинность товара. Штрафа отношений нет.")
  return {"ok":false,"text":selected_offer_words()}
 if visitor.is_empty() or not visitor.has("item") or amount < 1:
  trace_blocked(amount,"Нет выбранного предмета или цена меньше одной монеты.")
  return {"ok":false,"text":say("missing_item",{},"unselected")}
 var seller: bool = visitor.type == "seller"
 if not seller:
  ensure_buyer_requests()
  var exists=false
  for stored in stock:
   if stored.uid==visitor.item.uid:
    exists=true
    break
  if not exists or requested(visitor.item.id).is_empty():
   trace_blocked(amount,"Предмет отсутствует или больше не нужен клиенту. Штрафа отношений нет.")
   return {"ok":false,"text":say("missing_item",{},"missing")}
 if seller and coins < amount:
  trace_blocked(amount,"У лавочника недостаточно монет. Штрафа отношений нет.")
  return {"ok":false,"text":say("no_coins",{},str(amount))}
 refresh_personal_limit()
 var state=negotiation_state()
 var allowed=negotiation_bounds()
 if amount<allowed.x or amount>allowed.y:
  trace_blocked(amount,"Нужно сделать встречный шаг: допустимое предложение %d…%d. Проверка и штраф не повторяются." % [allowed.x,allowed.y])
  return {"ok":false,"blocked":true,"text":say("seller_progress" if seller else "buyer_progress",{},str(visitor.item.uid)+":"+str(state.last_player))}
 var person_index=int(visitor.person)
 var original=float(visitor.initial_offer)
 var trace=trade_snapshot("Предложение игрока")
 trace.amount=amount
 var decision=Negotiation.decide(rng,amount,int(original),int(visitor.offer),int(visitor.limit),seller,profile_id(person_index),personal_relation(person_index),visitor.get("bargaining",{}),state,buyer_budget() if not seller and visitor.has("bargaining") else -1)
 trace.negotiation_decision=decision.duplicate(true)
 var accepted: bool=decision.accepted
 if accepted:
  if defer_payment:
   return begin_settlement(amount,trace)
  return finalize_trade(amount,trace)
 var loss=Relations.failed_loss(original) if decision.penalty else 0.0
 var relation_delta=change_personal_relation(person_index,loss)
 refresh_personal_limit()
 if decision.penalty:
  remember_trade(person_index,amount,false)
  visitor.patience-=1
  state.penalties=int(state.penalties)+1
 if not decision.moved: state.stood_firm=int(state.stood_firm)+1
 state.last_player=amount
 state.attempts=int(state.attempts)+1
 state.final_claimed=bool(decision.final)
 visitor.turns += 1
 trace_result(trace,false,relation_delta,loss)
 if visitor.patience <= 0:
  var words=say("patience_done",{},str(visitor.item.uid))
  change_rep(citizen(visitor.person).faction,-1)
  trace.faction_after=reputation[citizen(person_index).faction]
  trace.message="Цена отклонена. Терпение исчерпано; клиент отказывается от этой вещи."
  append_trade_log(trace)
  if seller:
   finish_offer()
  else:
   complete_buyer_request(true)
  return {"ok":false,"left":true,"text":words,"relationship_delta":relation_delta,"person_id":citizen(person_index).id}
 visitor.offer=int(decision.counter)
 trace.next_offer=visitor.offer
 trace.next_limit=visitor.limit
 trace.message="Клиент уступил без штрафа отношений." if decision.moved and not decision.penalty else ("Первое обычное предложение: клиент остался при своём без штрафа." if not decision.penalty else "Клиент не уступил либо предложение сочтено оскорбительным. Потеря отношений.")
 append_trade_log(trace)
 sync_offer()
 var kind=("seller_" if seller else "buyer_")+("irritated" if decision.penalty else ("last" if decision.final else "concede"))
 return {"ok":false,"text":say(kind,{"price":visitor.offer},str(visitor.item.uid)+":"+str(visitor.turns)),"relationship_delta":relation_delta,"person_id":citizen(person_index).id}

func cash_box_coins() -> int:
 var outside=int(pending_trade.get("paid",0))
 for pile in cash_piles:
  if pile.owner=="player": outside+=int(pile.amount)
 return maxi(0,coins-outside)

func cash_pile(uid: String) -> Dictionary:
 for pile in cash_piles:
  if str(pile.uid)==uid: return pile
 return {}

func make_cash_pile(amount: int,owner: String,location: String="counter") -> Dictionary:
 cash_sequence+=1
 var pile={"id":"coins","uid":"cash-%d" % cash_sequence,"currency":true,"amount":amount,"owner":owner,"location":location,"fake":false,"stolen":false,"royal":false,"condition":100,"defects":0,"paid":0,"physics_x":.68,"physics_y":.90,"physics_angle":0.0}
 cash_piles.append(pile)
 return pile

func withdraw_cash(amount: int) -> Dictionary:
 if amount<1 or amount>cash_box_coins(): return {}
 return make_cash_pile(amount,"player","hand")

func payment_words() -> String:
 if pending_trade.is_empty(): return ""
 return say("payment_wait_seller" if pending_trade.seller else "payment_wait_buyer",{"price":int(pending_trade.amount)-int(pending_trade.get("paid",0))},str(pending_trade.uid))

func begin_settlement(amount: int,trace: Dictionary) -> Dictionary:
 pending_trade={"seller":visitor.type=="seller","person":int(visitor.person),"uid":str(visitor.item.uid),"amount":amount,"paid":0,"trace":trace.duplicate(true)}
 if not pending_trade.seller:
  var pile=make_cash_pile(amount,"client")
  pile.payment_for=pending_trade.uid
 var entry=trace.duplicate(true)
 entry.title="Цена согласована — ожидается физический расчёт"
 entry.message="Деньги, товар и бонус отношений ещё не переданы."
 append_trade_log(entry)
 return {"ok":true,"pending":true,"text":payment_words()}

func remove_cash_pile(uid: String):
 for i in range(cash_piles.size()):
  if str(cash_piles[i].uid)==uid:
   cash_piles.remove_at(i)
   return

func pay_cash_pile(uid: String) -> Dictionary:
 var pile=cash_pile(uid)
 if pile.is_empty() or pile.owner!="player" or pending_trade.is_empty() or not pending_trade.seller:
  return {"ok":false,"text":""}
 var payment=int(pile.amount)
 remove_cash_pile(uid)
 pending_trade.paid=int(pending_trade.paid)+payment
 if int(pending_trade.paid)<int(pending_trade.amount):
  return {"ok":true,"partial":true,"text":payment_words()}
 var agreed=pending_trade.duplicate(true)
 pending_trade={}
 var result=finalize_trade(int(agreed.amount),agreed.trace)
 var change=int(agreed.paid)-int(agreed.amount)
 if change>0:
  make_cash_pile(change,"player")
  result.text+=" "+say("payment_change",{"price":change},str(agreed.uid))
 result.settled=true
 return result

func deposit_cash(uid: String) -> Dictionary:
 var pile=cash_pile(uid)
 if pile.is_empty(): return {"ok":false,"text":""}
 if pile.owner=="player":
  remove_cash_pile(uid)
  return {"ok":true,"returned":true,"text":""}
 if pending_trade.is_empty() or pending_trade.seller or str(pile.get("payment_for",""))!=str(pending_trade.uid):
  return {"ok":false,"text":""}
 var agreed=pending_trade.duplicate(true)
 remove_cash_pile(uid)
 pending_trade={}
 var result=finalize_trade(int(agreed.amount),agreed.trace)
 result.settled=true
 return result

func cancel_settlement():
 if pending_trade.is_empty(): return
 pending_trade={}
 # No transfer was committed. Every reserved player coin returns to the box;
 # the client's uncollected payment leaves with them.
 cash_piles.clear()

func finalize_trade(amount: int,trace: Dictionary) -> Dictionary:
 var seller=visitor.type=="seller"
 var person_index=int(visitor.person)
 var original=float(visitor.initial_offer)
 var state=negotiation_state()
 var item: Dictionary = visitor.item.duplicate(true)
 var name: String = Catalog.definition(item.id).name
 var person: Dictionary = citizen(visitor.person)
 if seller:
  coins -= amount
  spending += amount
  item.paid = amount
  item.location="counter"
  item.sell_as_original=false
  stock.append(item)
  if item.stolen:
   suspicion = mini(100, suspicion+12)
   change_rep("shadow",3)
  record("Куплено: %s за %d мон." % [name,amount])
 else:
  var found: bool = false
  for i in range(stock.size()):
   if stock[i].uid == item.uid:
    stock.remove_at(i)
    found = true
    break
  if not found:
   return {"ok":false,"text":say("missing_item",{},"gone")}
  coins += amount
  income += amount
  if visitor.has("bargaining"):
   var context=ensure_bargaining_visit()
   context.spent=int(context.spent)+amount
  change_rep(person.faction,2)
  record("Продано: %s за %d мон. Прибыль: %+d." % [name,amount,amount-int(item.paid)])
 change_rep(person.faction,1)
 var relation_delta=change_personal_relation(person_index,Relations.success_bonus(amount,original,seller))
 remember_trade(person_index,amount,true)
 trace_result(trace,true,relation_delta,Relations.success_bonus(amount,original,seller))
 trace.message="Сделка состоялась. %s %d монет." % ["Лавочник заплатил" if seller else "Клиент заплатил",amount]
 append_trade_log(trace)
 if not town.is_empty():
  Town.trade(town,person_index,item,amount,seller,day)
  Town.completed_trade(self,str(visitor.get("story_link","")))
 var line_seed=speech_seed()+":"+str(item.uid)+":"+str(amount)
 var adverse=maxf(0,(original-amount if seller else amount-original)/maxf(1,original))
 var reluctant=adverse>=.15
 var cold=int(state.penalties)>0 or float(trace.relation_before)<=-25 or visitor.get("presentation",{}).get("detected",false) or visitor.get("accusation",{}).get("outcome","")=="false_rejected"
 finish_offer()
 var kind=("seller_more" if not visitor.is_empty() else "seller_done") if seller else ("buyer_done_more" if not visitor.is_empty() else "buyer_done")
 if reluctant: kind+="_reluctant"
 elif cold: kind+="_cold"
 var values=SpokenItems.words(visitor.get("requests",[]))
 values.price=amount
 var words=Dialogues.for_person(kind,line_seed,values,person.get("archetype",person.id))
 return {"ok":true,"text":words,"relationship_delta":relation_delta,"person_id":person.id}

func refuse():
 cancel_settlement()
 if visitor.is_empty():
  return
 if visitor.get("type","")=="story": Town.defer_visit(town,visitor,day)
 var entry=trade_snapshot("Лавочник завершил встречу")
 entry.message="Оставшиеся товары отклонены без нового ценового предложения. Изменение личных отношений: 0."
 append_trade_log(entry)
 record("Не предложено покупателю: %s." % buyer_wants() if visitor.get("type","")=="buyer" else "Отказано посетителю.")
 served += 1
 visitor = {}

func refuse_offer():
 cancel_settlement()
 if visitor.has("item"):
  var entry=trade_snapshot("Лавочник отказался от вещи")
  entry.message="Отказ без нового ценового предложения. Изменение личных отношений: 0."
  append_trade_log(entry)
  record("Отказ от предмета: %s." % Catalog.definition(visitor.item.id).name)
  if visitor.get("type","")=="buyer":
   complete_buyer_request(true)
  else:
   finish_offer()

func report_theft() -> String:
 if visitor.is_empty() or visitor.get("type","") != "seller":
  return "Сейчас некого выдавать страже."
 var stolen: bool = visitor.item.stolen
 if stolen:
  coins += 12
  change_rep("guard",8)
  change_rep("shadow",-8)
  record("Страже сообщено о краденом. Награда 12 мон.")
 else:
  # A compulsory compensation is collected from all our cash, including
  # loose stacks. Reclaim them before debiting the balance.
  cash_piles.clear()
  coins -= 10
  change_rep("town",-5)
  record("Ложное обвинение. Компенсация 10 мон.")
 finish_offer()
 return say("theft_true" if stolen else "theft_false",{},"theft-result")

func inspection(bribe: bool) -> String:
 if visitor.get("type", "") != "inspection":
  return "Проверки сейчас нет."
 if bribe:
  if cash_box_coins() < 25:
   return "Для подношения нужно 25 монет."
  coins -= 25
  spending += 25
  suspicion = mini(100,suspicion+5)
  change_rep("guard",-2)
  record("Сержанту передан кошель: 25 мон.")
  served += 1
  visitor = {}
  return say("bribe_done",{},"inspection-result")
 var confiscated: int = 0
 for i in range(stock.size()-1,-1,-1):
  if stock[i].stolen:
   stock.remove_at(i)
   confiscated += 1
 var fine: int = confiscated * 18
 if fine>0: cash_piles.clear()
 coins -= fine
 spending += fine
 suspicion = maxi(0,suspicion-20)
 if confiscated > 0:
  strike += 1
  change_rep("guard",-6)
 else:
  change_rep("guard",4)
 var message: String = say("inspection_fine",{"count":confiscated,"fine":fine},"inspection-result") if confiscated > 0 else say("inspection_clean",{},"inspection-result")
 record(message)
 served += 1
 visitor = {}
 return message

func repair(uid: String) -> String:
 for item in stock:
  if item.uid != uid:
   continue
  if item.condition >= 100:
   return "Эта вещь уже в отличном состоянии."
  var cost: int = maxi(8,roundi(Catalog.definition(item.id).value*0.12))
  if cash_box_coins() < cost:
   return "На ремонт не хватает монет."
  coins -= cost
  spending += cost
  item.paid += cost
  item.condition = 100
  item.defects = 0
  if not "condition" in item.known:
   item.known.append("condition")
  record("Отремонтировано: %s. Расход: %d мон." % [Catalog.definition(item.id).name,cost])
  return "Вещь отремонтирована. Уплачено %d монет." % cost
 return "Предмет не найден."

func expand() -> String:
 return upgrade_furniture("shelves")

func close_day() -> String:
 cancel_settlement()
 cash_piles.clear()
 if won or lost or closed:
  return report
 closed = true
 trading_open = false
 var fee: int = daily_fee()
 coins -= fee
 var payment: String = ""
 if day%7 == 0:
  if paid_week < week_number():
   if coins >= tribute()+arrears:
    var amount: int = tribute()+arrears
    coins -= amount
    tribute_paid += amount
    paid_week = week_number()
    arrears = 0
    missed_payments = 0
    payment = "Управляющий забрал оброк: %d мон." % amount
    record(payment)
   else:
    arrears += tribute()
    missed_payments += 1
    payment = "Оброк просрочен. Долг хозяину: %d мон. Ещё одна просрочка — и лавку отберут." % arrears
    record(payment)
 report = "Выручка: %d мон.\nЗакупки и расходы: %d мон.\nДрова и пропитание: %d мон.\n" % [income,spending,fee]
 if not payment.is_empty():
  report+=payment+"\n"
 report+="Остаток: %d мон." % coins
 record("Лавка закрыта. Дрова и пропитание: %d мон." % fee)
 visitor = {}
 if coins < 0 or missed_payments>=2:
  lost = true
  report += "\n\nУправляющий забрал ключи. Хозяин отправляет вас на барщину. До вольной вы так и не добрались."
 return report

func advance_day(open_immediately: bool=false):
 if lost or won:
  return
 day += 1
 closed = false
 trading_open = false
 visitor = {}
 served = 0
 income = 0
 spending = 0
 day_opening = coins
 inspected_today = false
 suspicion = maxi(0,suspicion-4)
 capacity = customer_limit()
 for pot in pots:
  if pot.is_empty() or pot.get("ready",false):
   continue
  if pot.watered:
   pot.growth = int(pot.growth)+1
  pot.watered = false
  var crop: Dictionary = Production.lookup(Production.CROPS,pot.crop)
  pot.ready = int(pot.growth)>=int(crop.days)
 var ready_count: int = 0
 for job in jobs:
  if int(job.ready_day)<=day:
   ready_count += 1
 var events = [
  ["В город прибыл отряд наёмников. Оружие подорожало.","Оружие"],
  ["В монастыре готовятся к празднику. Ищут реликвии.","Реликвии"],
  ["Холодные ночи. Горожане скупают тёплое сукно.","Ткани"],
  ["К ярмарке съехались лекари. Зелья в цене.","Зелья"],
  ["Свадьба в доме наместника. Украшения подорожали.","Украшения"],
  ["Гильдия принимает подмастерьев. Нужны инструменты.","Инструменты"],
  ["Ярмарочный день. Горячую еду разбирают с утра.","Еда"]]
 var event: Array = events[(day-2)%events.size()]
 news = event[0]
 demand = event[1]
 if not town.is_empty():
  Town.tick(town,day)
  Town.adjust_deliveries(town,orders,day)
  if town.ending=="king_ghost":
   won=true
   report="В городе больше не осталось жителей. Ты свободен от хозяев, долгов и покупателей. Король города-призрака — один среди пустых домов."
  elif not str(town.pending_message).is_empty():
   record(town.pending_message)
   town.pending_message=""
 for order in orders:
  if int(order.ready_day)<=day:
   ready_count += 1
 if ready_count>0:
  record("Готовых партий и прибывших поставок: %d. Заберите их у рабочих принадлежностей и ящика." % ready_count)
 if open_immediately:
  open_shop()

func freedom_price() -> int:
 return maxi(700,FREEDOM_PRICE-int(town.get("freedom_discount",0)))

func buy_freedom() -> bool:
 if not pending_trade.is_empty() or cash_box_coins() < freedom_price() or won or lost or closed or arrears>0 or paid_week<week_number():
  return false
 coins -= freedom_price()
 won = true
 visitor = {}
 record("Вольная скреплена печатью. Вы больше не принадлежите барону Воронцу.")
 return true

func pay_tribute() -> String:
 if not can_work():
  return "Вернитесь к управляющему в торговый день."
 var amount: int = arrears + (tribute() if paid_week<week_number() else 0)
 if amount<=0:
  return "Оброк этой недели уже уплачен."
 if cash_box_coins()<amount:
  return "Нужно %d монет. Не хватает %d." % [amount,amount-coins]
 coins -= amount
 spending += amount
 tribute_paid += amount
 paid_week = week_number()
 arrears = 0
 missed_payments = 0
 record("Управляющему передан оброк: %d мон." % amount)
 return "Управляющий пересчитал %d монет и поставил отметку на грамоте." % amount

func upgrade_furniture(id: String) -> String:
 if not can_work():
  return "Лавка закрыта."
 var entry: Dictionary = Production.lookup(Production.UPGRADES,id)
 if entry.is_empty():
  return "Неизвестное улучшение."
 var level: int = int(furnishings[id])
 if level>=int(entry.max):
  return "Уже установлено всё необходимое."
 var cost: int = int(entry.cost)*(level+1)
 if cash_box_coins()<cost:
  return "Для улучшения нужно %d монет." % cost
 coins -= cost
 spending += cost
 furnishings[id] = level+1
 if id=="planters":
  pots.append({})
  pots.append({})
 # Once the last guest has left, improvements take effect next morning.
 if not trading_open or served<capacity:
  capacity = customer_limit()
 upgrade = maxi(int(furnishings.alchemy),int(furnishings.kitchen))
 record("Установлено: %s, уровень %d. Расход: %d мон." % [entry.name,level+1,cost])
 return "Установлено: %s. Привлекательность: %d." % [entry.name,appeal()]

func buy_material(id: String, quantity: int = 5) -> String:
 if not can_work() or not Production.MATERIALS.has(id) or quantity<1:
  return "Закупка сейчас недоступна."
 var cost: int = int(Production.MATERIALS[id].price)*quantity
 if cash_box_coins()<cost:
  return "На сырьё нужно %d монет." % cost
 coins -= cost
 spending += cost
 materials[id] = int(materials.get(id,0))+quantity
 record("Куплено сырьё: %s ×%d за %d мон." % [Production.MATERIALS[id].name,quantity,cost])
 return "В кладовую добавлено: %s ×%d." % [Production.MATERIALS[id].name,quantity]

func start_recipe(id: String) -> String:
 if not can_work():
  return "Начать работу можно после открытия лавки."
 var recipe: Dictionary = Production.lookup(Production.RECIPES,id)
 if recipe.is_empty():
  return "Рецепт не найден."
 if int(furnishings[recipe.station])<int(recipe.level):
  return "Улучшите %s до уровня %d." % ["стол алхимика" if recipe.station=="alchemy" else "очаг",recipe.level]
 var active: int = 0
 for job in jobs:
  if job.station==recipe.station:
   active += 1
 if active>=2+int(furnishings[recipe.station]):
  return "Все рабочие места заняты. Заберите готовую партию или дождитесь утра."
 for key in recipe.inputs:
  if int(materials.get(key,0))<int(recipe.inputs[key]):
   return "Не хватает сырья: %s." % Production.MATERIALS[key].name
 var cost: int = 0
 for key in recipe.inputs:
  materials[key] = int(materials.get(key,0))-int(recipe.inputs[key])
  cost += int(Production.MATERIALS[key].price)*int(recipe.inputs[key])
 jobs.append({"recipe":id,"station":recipe.station,"ready_day":day+int(recipe.days),"uid":str(rng.randi()),"cost":cost})
 record("Начата партия: %s ×%d. Готовность: день %d." % [recipe.name,recipe.qty,day+recipe.days])
 return "Работа начата. %s: %d шт., готовность утром дня %d." % [recipe.name,recipe.qty,day+recipe.days]

func collect_job(uid: String) -> String:
 if not can_work():
  return "Лавка закрыта."
 for i in range(jobs.size()):
  var job: Dictionary = jobs[i]
  if job.uid!=uid:
   continue
  if int(job.ready_day)>day:
   return "Партия ещё не готова."
  var recipe: Dictionary = Production.lookup(Production.RECIPES,job.recipe)
  var batch: Array = []
  for n in range(int(recipe.qty)):
   var item: Dictionary = clean_item(recipe.output)
   item.paid = ceili(float(job.cost)/int(recipe.qty))
   batch.append(item)
  if not place_on_shelves(batch):
   return "На полках нет свободного места. Партия останется у рабочего места."
  stock.append_array(batch)
  jobs.remove_at(i)
  record("На полки выставлено: %s ×%d." % [recipe.name,recipe.qty])
  return "Готовая партия выставлена на полки: %s ×%d." % [recipe.name,recipe.qty]
 return "Эта партия уже забрана."

func clean_item(id: String) -> Dictionary:
 var item: Dictionary = Catalog.create_item(rng,id)
 item.condition = 100
 item.defects = 0
 item.fake = false
 item.stolen = false
 item.royal = false
 item.known = ["material","condition","mark"]
 return item

func plant(index: int, crop_id: String) -> String:
 if not can_work() or index<0 or index>=pots.size():
  return "Горшок недоступен."
 if not pots[index].is_empty():
  return "В этом горшке уже что-то растёт."
 var crop: Dictionary = Production.lookup(Production.CROPS,crop_id)
 if crop.is_empty() or int(materials.get(crop.seed,0))<1:
  return "Не хватает семян. Их можно купить у ящика поставок."
 materials[crop.seed] = int(materials[crop.seed])-1
 pots[index] = {"crop":crop_id,"growth":0,"watered":true,"ready":false}
 record("Посажено: %s. Горшок %d." % [crop.name,index+1])
 return "Посажено: %s. Земля полита. Уход нужен каждый день." % crop.name

func water_pots() -> String:
 if not can_work():
  return "Вернитесь к растениям утром."
 var count: int = 0
 for pot in pots:
  if not pot.is_empty() and not pot.get("ready",false) and not pot.watered:
   pot.watered = true
   count += 1
 return "Полито горшков: %d. Рост продолжится при смене дня." % count

func harvest(index: int) -> String:
 if not can_work() or index<0 or index>=pots.size() or not pots[index].get("ready",false):
  return "Урожай ещё не готов."
 var crop: Dictionary = Production.lookup(Production.CROPS,pots[index].crop)
 materials[crop.output] = int(materials.get(crop.output,0))+int(crop["yield"])
 pots[index] = {}
 record("Собран урожай: %s ×%d." % [Production.MATERIALS[crop.output].name,crop["yield"]])
 return "Собрано: %s ×%d. Можно посадить новое растение." % [Production.MATERIALS[crop.output].name,crop["yield"]]

func order_cargo(id:String,selection:Dictionary) -> Dictionary:
 if not can_work(): return {"ok":false,"text":"Сначала закончим расчёт. Потом отправим заказ."}
 var place=Routes.place(id)
 if place.is_empty(): return {"ok":false,"text":"Поставщик не найден."}
 if int(furnishings.supplies)<int(place.level): return {"ok":false,"text":"Сначала нужно договориться с купцами у ворот."}
 for order in orders:
  if str(order.supplier)==id: return {"ok":false,"text":"Один обоз отсюда уже заказан. Сначала дождёмся его."}
 var quote=Routes.quote(id,selection)
 if not quote.ok: return quote
 if cash_box_coins()<int(quote.cost): return {"ok":false,"text":"В кассе не хватает монет. За груз и дорогу нужно %d." % int(quote.cost)}
 var order={"supplier":id,"ordered_day":day,"ready_day":day+int(quote.days),"uid":str(rng.randi()),"cargo":quote.cargo.duplicate(true),"cost":int(quote.cost),"fee":int(quote.fee),"goods_cost":int(quote.goods_cost)}
 if int(quote.days)>0 and not town.is_empty(): Town.adjust_deliveries(town,[order],day)
 coins-=int(quote.cost); spending+=int(quote.cost)
 orders.append(order)
 var text="Заказ из %s: %d монет. %s" % [place.name,int(quote.cost),"Груз уже у ворот лавки." if int(order.ready_day)<=day else "Прибудет утром дня %d." % int(order.ready_day)]
 record(text)
 return {"ok":true,"text":text,"uid":order.uid,"cost":order.cost}

func order_delivery(id: String) -> String:
 if not can_work():
  return "Заказать поставку можно в торговый день."
 var supplier: Dictionary = Production.lookup(Production.SUPPLIERS,id)
 if supplier.is_empty():
  return "Поставщик не найден."
 if int(furnishings.supplies)<int(supplier.level):
  return "Сперва обустройте торговое место у ворот до уровня %d." % supplier.level
 for order in orders:
  if order.supplier==id:
   return "От этого поставщика уже идёт обоз."
 if cash_box_coins()<int(supplier.cost):
  return "Для заказа нужно %d монет." % supplier.cost
 coins -= int(supplier.cost)
 spending += int(supplier.cost)
 orders.append({"supplier":id,"ready_day":day+int(supplier.days),"uid":str(rng.randi())})
 record("Оплачен обоз: %s. %d мон., прибытие в день %d." % [supplier.name,supplier.cost,day+supplier.days])
 return "Заказ оплачен. Обоз прибудет утром дня %d." % (day+int(supplier.days))

func receive_order(uid: String) -> String:
 if not can_work():
  return "Примите обоз после открытия лавки."
 for i in range(orders.size()):
  var order: Dictionary = orders[i]
  if order.uid!=uid:
   continue
  if int(order.ready_day)>day:
   return "Обоз ещё в пути."
  var batch: Array = []
  var manifest=Routes.manifest(order)
  if manifest.is_empty(): return "Не удалось прочесть накладную. Оплаченный заказ сохранён."
  for line in manifest:
   if line.type!="item": continue
   for n in range(int(line.qty)):
    var item:Dictionary=clean_item(str(line.id))
    item.paid=ceili(float(line.unit)*float(order.get("cost",1))/maxi(1,int(order.get("goods_cost",order.get("cost",1))))) if order.has("cargo") else int(line.unit)
    batch.append(item)
  if not batch.is_empty() and not place_on_shelves(batch):
   return "На полках тесно. Обоз подождёт, оплата не пропадёт."
  stock.append_array(batch)
  for line in manifest:
   if line.type=="material": materials[line.id]=int(materials.get(line.id,0))+int(line.qty)
  orders.remove_at(i)
  var place=Routes.place(str(order.supplier))
  var title:String=place.get("name",str(order.supplier))
  record("Принят обоз: %s. Товары и сырьё разобраны." % title)
  return "Обоз принят: %s. Товары на полках, сырьё в кладовой." % title
 return "Этот обоз уже принят."

func save_to(path: String) -> bool:
 var data: Dictionary = {"version":SAVE_VERSION, "rng_seed":str(rng.seed),"rng_state":str(rng.state)}
 data.storage_rows_floor = storage_rows_floor
 for key in ["day","coins","reputation","stock","ledger","visitor","served","capacity","income","spending","suspicion","day_opening","strike","won","lost","upgrade","news","demand","report","checks_left","inspected_today","closed","trading_open","town","personal_relations","citizen_records","pending_trade","cash_piles","cash_sequence","trade_log","trade_log_sequence","furnishings","materials","jobs","pots","orders","paid_week","arrears","missed_payments","tribute_paid","workbenches","renovation"]:
  data[key] = get(key)
 var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
 if file == null:
  return false
 file.store_string(JSON.stringify(data,"\t",true,true))
 file.close()
 return DirAccess.rename_absolute(path+".tmp",path) == OK

func load_from(path: String) -> bool:
 if not FileAccess.file_exists(path):
  return false
 var data = restore_integers(JSON.parse_string(FileAccess.get_file_as_string(path)))
 if not data is Dictionary or not int(data.get("version",0)) in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,SAVE_VERSION]:
  return false
 if not data.get("stock") is Array or not data.get("reputation") is Dictionary:
  return false
 for key in ["day","coins","served","capacity","income","spending","suspicion","day_opening","strike","upgrade","checks_left"]:
  if not data.has(key) or not (data[key] is int or data[key] is float):
   return false
 for key in ["day","coins","served","capacity","income","spending","suspicion","day_opening","strike","upgrade","checks_left"]:
  set(key,int(data[key]))
 for key in ["reputation","stock","ledger","visitor","won","lost","news","demand","report","inspected_today","closed","furnishings","materials","jobs","pots","orders"]:
  if data.has(key):
   set(key,data[key])
 for key in ["paid_week","arrears","missed_payments","tribute_paid"]:
  set(key,int(data.get(key,0)))
 town=data.town.duplicate(true) if data.get("town") is Dictionary else Town.create(int(data.get("rng_seed",1)),day)
 workbenches=data.get("workbenches",{}).duplicate(true) if data.get("workbenches") is Dictionary else {}
 renovation=data.get("renovation",{}).duplicate(true) if data.get("renovation") is Dictionary else {}
 if int(town.get("portrait_version",0))<2: preload("res://scripts/portrait_library.gd").assign_all(town)
 Town.upgrade_content(town,day)
 if not data.get("town") is Dictionary:
  for index in range(Catalog.PEOPLE.size()):
   town.residents[index].name=Catalog.PEOPLE[index].name+" "+town.residents[index].surname
 personal_relations=data.personal_relations.duplicate(true) if data.get("personal_relations") is Dictionary else {}
 citizen_records=data.citizen_records.duplicate(true) if data.get("citizen_records") is Dictionary else {}
 if not data.get("town") is Dictionary:
  for resident in town.residents:
   resident.met=int(citizen_records.get(resident.id,{}).get("visits",0))>0
 trade_log=data.trade_log.duplicate(true) if data.get("trade_log") is Array else []
 if trade_log.size()>200:
  trade_log=trade_log.slice(trade_log.size()-200)
 trade_log_sequence=int(data.get("trade_log_sequence",0))
 pending_trade=data.get("pending_trade",{}).duplicate(true) if data.get("pending_trade") is Dictionary else {}
 cash_piles=data.get("cash_piles",[]).duplicate(true) if data.get("cash_piles") is Array else []
 cash_sequence=int(data.get("cash_sequence",0))
 for pile in cash_piles:
  if pile.get("location","")=="hand" or pile.get("in_transit",false):
   pile.location="counter"
   pile.in_transit=false
   pile.physics_x=.65
   pile.physics_y=.35
 for person in people():
  if personal_relations.has(person.id):
   personal_relations[person.id]=clampf(float(personal_relations[person.id]),-100,100)
 # Existing saves keep an already-open trading day; new saves remember a
 # quiet morning separately from a day whose accounting is already closed.
 trading_open=bool(data.get("trading_open",not closed)) and not closed
 if not trading_open:
  visitor={}
 if int(data.version)==1:
  # Keep the old trader's belongings and history; replace only the old objective.
  won = false
  furnishings.shelves = mini(3,upgrade)
  while stock.size()>stock_limit() and int(furnishings.shelves)<3:
   furnishings.shelves = int(furnishings.shelves)+1
  paid_week = maxi(0,week_number()-1)
  record("В город пришла грамота барона. Теперь цель — вольная; оброк взимается каждую неделю. Старые товары и монеты сохранены.")
 capacity = customer_limit()
 storage_rows_floor = int(data.get("storage_rows_floor",8))
 ensure_layout()
 if visitor.has("item") and not visitor.has("offers") and not visitor.get("presentation_pending",false):
  var old_offer={"item":visitor.item,"offer":visitor.offer,"limit":visitor.limit,"patience":visitor.patience,"turns":visitor.get("turns",0)}
  for key in ["initial_offer","limit_base","bargaining","pricing","seller_disclosed","accusation","negotiation"]:
   if visitor.has(key):
    old_offer[key]=visitor[key].duplicate(true) if visitor[key] is Dictionary else visitor[key]
  visitor.offers = [old_offer]
  layout_offers()
 for item in stock:
  Catalog.ensure_mark(item)
  item.defects = Catalog.defect_mask(item)
  item.condition = Catalog.condition_for(item.defects)
 if visitor.has("bargaining_visit"):
  visitor.bargaining_visit.urgency_points=float(visitor.bargaining_visit.get("urgency_points",0))
 if visitor.has("bargaining"):
  Bargaining.restore_numbers(visitor.bargaining)
 if visitor.has("pricing"):
  Bargaining.restore_numbers(visitor.pricing)
 if visitor.has("presentation"):
  Authenticity.restore_numbers(visitor.presentation)
 for request in visitor.get("requests",[]):
  for presentation in request.get("presentations",{}).values():
   Authenticity.restore_numbers(presentation)
  if request.has("bargaining"):
   Bargaining.restore_numbers(request.bargaining)
  if request.has("pricing"):
   Bargaining.restore_numbers(request.pricing)
 for offer in visitor.get("offers",[]):
  if offer.has("bargaining"):
   Bargaining.restore_numbers(offer.bargaining)
  if offer.has("pricing"):
   Bargaining.restore_numbers(offer.pricing)
  var old_value=price(offer.item)
  var migrating_mark=not offer.item.has("royal")
  Catalog.ensure_mark(offer.item)
  offer.item.defects = Catalog.defect_mask(offer.item)
  offer.item.condition = Catalog.condition_for(offer.item.defects)
  if migrating_mark:
   var new_value=price(offer.item)
   for key in ["offer","limit"]:
    offer[key]=maxi(1,roundi(float(offer[key])*new_value/maxi(1,old_value)))
 if visitor.has("item"):
  Catalog.ensure_mark(visitor.item)
 if visitor.get("type","")=="buyer":
  ensure_buyer_requests()
  if int(data.version)<9:
   # Earlier builds had no declaration step. Keep their already-quoted items
   # at the old valuation; unquoted goods use the new neutral choice.
   for request in visitor.get("requests",[]):
    request.authenticity=true
    request.presentations={}
    for uid in request.get("initial_offers",{}):
     for item in stock:
      if str(item.uid)==str(uid):
       request.presentations[uid]={"claim_original":not item.fake,"accepted_original":not item.fake,"detected":false,"actual_fake":bool(item.fake),"chance":0.0,"roll":-1.0}
  if int(data.version)<10:
   for request in visitor.get("requests",[]):
    for uid in request.get("presentations",{}):
     for item in stock:
      if str(item.uid)==str(uid) and item.fake and not item.has("sell_as_original"):
       item.sell_as_original=bool(request.presentations[uid].claim_original)
 elif visitor.has("item"):
  layout_offers()
  select_offer(str(visitor.item.uid))
 if visitor.has("person") and not citizen_records.has(citizen(int(visitor.person)).id):
  remember_visit(int(visitor.person))
 rng.seed = int(data.get("rng_seed","1"))
 rng.state = int(data.get("rng_state","1"))
 if visitor.get("type","")=="buyer" and visitor.get("presentation_pending",false) and visitor.has("item"):
  select_buyer_stock(str(visitor.item.uid))
 return true

func restore_integers(value):
 # JSON has one number type. Restore count/day/money values recursively so
 # delayed jobs and crop state behave identically before and after loading.
 if value is float and float(int(value))==value:
  return int(value)
 if value is Dictionary:
  for key in value:
   value[key] = restore_integers(value[key])
 elif value is Array:
  for i in range(value.size()):
   value[i] = restore_integers(value[i])
 return value
