extends SceneTree
const Economy = preload("res://scripts/economy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Sprites = preload("res://scripts/pixel_sprites.gd")
var passed: int = 0
var failed: int = 0

func check(condition: bool, message: String):
 if condition:
  passed += 1
 else:
  failed += 1
  push_error("FAIL: "+message)

func _initialize():
 var g = Economy.new(42)
 g.start(true)
 g.visitor.erase("offers")
 check(g.coins==180 and g.stock.size()==2,"new game has initial inventory")
 var first: Dictionary = g.visitor.item
 check(g.selected_offer_words().contains(str(g.visitor.offer)),"seller's spoken quote includes the exact asking price")
 check(Catalog.defect_mask(first)==2,"first visitor has visible wear rather than hidden inspection flags")
 var before: int = 0
 var count: int = g.stock.size()
 var purchase: int = g.visitor.limit
 var coins: int = g.coins
 var result: Dictionary = g.negotiate(purchase)
 check(result.ok and g.stock.size()==count+1 and g.coins==coins-purchase,"accepted purchase transfers exact money and item")
 check(g.visitor.is_empty(),"accepted visitor cannot transact twice")
 g.next_visitor()
 check(g.visitor.type=="buyer","second visitor buys initial inventory")
 check(not g.visitor.has("item") and not g.visitor.has("offers"),"buyer arrives with requests, without moving stock onto the counter")
 g.visitor.requests=[g.buyer_request(g.stock[0].id,1,int(g.visitor.person))]
 check(g.select_buyer_stock(g.stock[0].uid),"player chooses a real requested stock instance")
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 var uid: String = g.visitor.item.uid
 var sale: int = g.visitor.limit
 check(g.selected_offer_words().contains(str(g.visitor.offer)),"buyer's spoken quote includes the exact offer")
 coins = g.coins
 result = g.negotiate(sale)
 check(result.ok and g.coins==coins+sale,"sale credits exact proceeds")
 var still_here: bool = false
 for item in g.stock:
  if item.uid == uid:
   still_here = true
 check(not still_here,"sold item removed by unique identity")
 g.next_visitor()
 if g.visitor.type != "seller":
  g.visitor = {"type":"seller","person":0,"item":Catalog.create_item(g.rng),"limit":100,"offer":120,"patience":3,"turns":0}
 g.visitor.erase("offers")
 g.visitor.limit = 100
 for i in range(3):
  result = g.negotiate(i+1)
 check(g.visitor.is_empty() and result.get("left",false),"three refused bids exhaust patience")
 var theft = Catalog.create_item(g.rng,"relic")
 theft.stolen = true
 theft.known = ["mark"]
 g.visitor={"type":"seller","person":3,"item":theft,"offer":30,"limit":20,"patience":3,"turns":0}
 coins = g.coins
 var guard_rep_before=int(g.reputation.guard)
 g.report_theft()
 check(g.coins==coins+12 and g.reputation.guard==guard_rep_before+8,"proven theft rewards guard reputation and money")
 g.stock.append(theft)
 g.visitor = {"type":"inspection","person":5}
 coins = g.coins
 count = g.stock.size()
 g.inspection(false)
 check(g.coins==coins-18 and g.stock.size()==count-1 and g.strike==1,"inspection confiscates stolen goods and charges fine")
 g.visitor={"type":"inspection","person":5}
 g.coins=10
 result={"message":g.inspection(true)}
 check(g.coins==10 and not g.visitor.is_empty(),"insufficient bribe does not dismiss inspector")
 g.coins=200
 coins=g.coins
 var fee: int=g.daily_fee()
 g.close_day()
 check(g.coins==coins-fee and g.closed,"end of day charges correct fee")
 g.close_day()
 check(g.coins==coins-fee,"closing the same day cannot charge twice")
 g.next_visitor()
 check(g.visitor.is_empty(),"closed shop does not spawn visitors")
 var path: String="res://tests/test-save.json"
 check(g.save_to(path),"save succeeds")
 var loaded=Economy.new(1)
 check(loaded.load_from(path),"save loads")
 check(loaded.coins==g.coins and loaded.closed and loaded.stock.size()==g.stock.size(),"save preserves state and day phase")
 loaded.advance_day(true)
 check(loaded.day==2 and not loaded.closed and not loaded.visitor.is_empty(),"new day reopens and spawns visitor")
 g.advance_day(true)
 check(g.visitor==loaded.visitor,"save preserves random number generator continuity")
 loaded.coins=1199
 check(not loaded.buy_freedom(),"cannot win without freedom funds")
 loaded.coins=game_freedom_price()+loaded.tribute()
 check(not loaded.buy_freedom(),"unpaid current tribute blocks freedom")
 loaded.pay_tribute()
 check(loaded.buy_freedom() and loaded.won and loaded.coins==0,"paid-up serf receives freedom")
 g.coins=0
 g.close_day()
 check(g.lost,"negative closing balance produces loss")
 # Simulate a complete viable campaign using fair knowledge of inspected value.
 var campaign=Economy.new(812)
 campaign.start(true)
 # This test isolates ordinary economic viability; crises and all story paths
 # are covered separately in test_town.gd.
 campaign.town.events=[]
 campaign.town.stories=[]
 for d in range(150):
  if campaign.won or campaign.lost:
   break
  var actions=0
  while campaign.served<campaign.capacity and actions<campaign.capacity*5:
   actions+=1
   if campaign.visitor.is_empty():
    campaign.next_visitor()
   if campaign.visitor.get("type","")=="inspection":
    campaign.inspection(false)
   elif campaign.visitor.get("type","")=="seller":
    if campaign.visitor.item.stolen:
     campaign.report_theft()
    elif campaign.coins>=campaign.visitor.limit+campaign.daily_fee() and campaign.visitor.limit<=campaign.price(campaign.visitor.item)*.85:
     campaign.negotiate(campaign.visitor.limit)
    else:
     campaign.refuse()
   elif campaign.visitor.get("type","")=="buyer":
    var attempts=0
    while campaign.visitor.get("type","")=="buyer" and attempts<100:
     attempts+=1
     var chosen=""
     for candidate in campaign.stock:
      if not campaign.requested(candidate.id).is_empty():
       chosen=candidate.uid
       break
     if chosen.is_empty():
      campaign.refuse()
      break
     campaign.select_buyer_stock(chosen)
     if campaign.visitor.get("presentation_pending",false): campaign.present_item(not campaign.visitor.item.fake)
     campaign.negotiate(campaign.visitor.limit)
  if campaign.coins>=campaign.FREEDOM_PRICE+campaign.tribute()+campaign.arrears:
   campaign.pay_tribute()
   if campaign.buy_freedom():
    break
  campaign.close_day()
  if not campaign.lost:
   campaign.advance_day(true)
 print("CAMPAIGN_STATE: day=",campaign.day," coins=",campaign.coins," lost=",campaign.lost," stock=",campaign.stock.size())
 check(campaign.won,"trading campaign can reach freedom while paying weekly tribute")
 buyer_checks()
 royal_checks()
 production_checks()
 DirAccess.remove_absolute(path)
 print("ECONOMY_TESTS: %d passed, %d failed" % [passed,failed])
 quit(0 if failed==0 else 1)

func game_freedom_price() -> int:
 return Economy.FREEDOM_PRICE

func buyer_checks():
 var g=Economy.new(486)
 g.start(true)
 var axe=g.stock[0]
 var bottle=g.stock[1]
 var ring=g.clean_item("ring")
 g.stock.append(ring)
 g.ensure_layout()
 g.visitor={"type":"buyer","person":0,"requests":[g.buyer_request("axe",1,0),g.buyer_request("bottle",1,0),g.buyer_request("relic",1,0)]}
 g.visitor.bargaining_visit={"budget":500,"spent":0,"urgent":false,"urgency_points":0.0}
 var before_stock=g.stock.duplicate(true)
 var before_requests=g.visitor.requests.duplicate(true)
 check(not g.select_buyer_stock(ring.uid) and g.stock==before_stock and g.visitor.requests==before_requests,"unrequested stock cannot be sold or consume a request")
 var money=g.coins
 var served=g.served
 g.select_buyer_stock(axe.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 var amount=int(g.visitor.limit)
 var result=g.negotiate(amount)
 check(result.ok and g.coins==money+amount and g.stock.size()==2 and g.requested("axe").is_empty(),"one requested item transfers exactly once")
 check(g.visitor.type=="buyer" and g.served==served and g.visitor.requests.size()==2 and not g.visitor.has("item"),"partial sale leaves the buyer and remaining requests")
 check(not g.select_buyer_stock(axe.uid),"sold UID cannot be offered a second time")
 g.select_buyer_stock(bottle.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 result=g.negotiate(g.visitor.limit)
 check(result.ok and g.stock.size()==1 and g.visitor.requests.size()==1 and g.visitor.requests[0].id=="relic","available requests can be fulfilled while a missing item remains")
 var path="res://tests/buyer-requests-save.json"
 g.save_to(path)
 var loaded=Economy.new(1)
 var did_load=loaded.load_from(path)
 check(did_load and JSON.stringify(loaded.visitor)==JSON.stringify(g.visitor) and loaded.stock==g.stock,"partial request list survives save and load")
 money=g.coins
 g.refuse()
 check(g.visitor.is_empty() and g.served==served+1 and g.coins==money and g.stock.size()==1,"refusing the remainder ends only one visit without undoing completed sales")
 DirAccess.remove_absolute(path)
 g=Economy.new(413)
 g.start(true)
 axe=g.stock[0]
 g.visitor={"type":"buyer","person":1,"requests":[g.buyer_request("axe",2,1)]}
 g.visitor.bargaining_visit={"budget":500,"spent":0,"urgent":false,"urgency_points":0.0}
 g.select_buyer_stock(axe.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 g.negotiate(g.visitor.limit)
 check(g.visitor.requests[0].qty==1 and not g.select_buyer_stock(axe.uid),"quantity requests consume actual separate instances")
 g.refuse()
 var a=g.clean_item("bottle")
 var b=g.clean_item("bottle")
 g.stock=[a,b]
 g.ensure_layout()
 g.visitor={"type":"buyer","person":1,"requests":[g.buyer_request("bottle",1,1)]}
 g.select_buyer_stock(a.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 g.negotiate(g.visitor.limit+1000)
 var patience=g.visitor.patience
 g.select_buyer_stock(b.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 check(g.visitor.patience==patience and patience==2,"switching stock instances cannot restore bargaining patience")
 var missing=false
 var multi=false
 for seed_value in range(40):
  var sample=Economy.new(seed_value+1000)
  sample.start(true)
  sample.stock.clear()
  sample.served=1
  sample.next_visitor()
  if sample.visitor.get("type","")=="buyer":
   missing=missing or not sample.visitor.requests.is_empty()
   multi=multi or sample.visitor.requests.size()>1
 check(missing and multi,"buyers can request multiple products even when the shop has no stock")

func royal_checks():
 var values_ok=true
 var pictures_ok=true
 for definition in Catalog.all_items():
  for mask in range(8):
   for fake in [false,true]:
    var item={"id":definition.id,"uid":"price-check","condition":Catalog.condition_for(mask),"defects":mask,"fake":fake,"royal":false,"stolen":false}
    var ordinary=Catalog.true_value(item)
    var ordinary_image=Sprites.texture_for(item,true).region
    item.stolen=true
    pictures_ok=pictures_ok and Sprites.texture_for(item,true).region==ordinary_image
    values_ok=values_ok and Catalog.true_value(item)==ordinary
    item.royal=true
    values_ok=values_ok and Catalog.true_value(item)==ordinary+100
    var royal_image=Sprites.texture_for(item,true).region
    item.stolen=false
    pictures_ok=pictures_ok and Sprites.texture_for(item,true).region==royal_image
    values_ok=values_ok and Catalog.true_value(item)==ordinary+100
 check(values_ok,"crown adds exactly100 coins for every item, wear and authenticity; theft never changes price")
 check(pictures_ok,"hidden theft never changes ordinary or royal artwork")
 var market=Economy.new(314)
 var sample={"id":"dagger","condition":100,"defects":0,"fake":false,"royal":false,"stolen":false}
 market.demand=Catalog.definition(sample.id).kind
 var ordinary_market=market.price(sample)
 sample.royal=true
 check(market.price(sample)==ordinary_market+100,"market demand does not multiply the flat noble premium")
 var random=RandomNumberGenerator.new()
 random.seed=19831
 var nobles=0
 var stolen_nobles=0
 var stolen_ordinary=0
 for i in range(10000):
  var item=Catalog.create_item(random)
  if item.royal:
   nobles+=1
   if item.stolen:
    stolen_nobles+=1
  elif item.stolen:
   stolen_ordinary+=1
 check(nobles>800 and nobles<1200,"noble orders are rare, about10 percent")
 check(absf(float(stolen_nobles)/nobles-float(stolen_ordinary)/(10000-nobles))<0.04,"crown is statistically independent of hidden theft")
 var legacy=Economy.new(517)
 legacy.start(true)
 legacy.visitor={"type":"buyer","person":1,"item":legacy.stock[0].duplicate(true),"offer":40,"limit":50,"patience":3,"turns":1}
 legacy.visitor.offers=[{"item":legacy.visitor.item,"offer":40,"limit":50,"patience":3,"turns":1}]
 var path="res://tests/legacy-mark-save.json"
 legacy.save_to(path)
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 data.version=3
 for item in data.stock:
  item.erase("royal")
 data.visitor.item.erase("royal")
 for offer in data.visitor.offers:
  offer.item.erase("royal")
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(data))
 file.close()
 var restored=Economy.new(1)
 check(restored.load_from(path),"version3 save upgrades to independent mark classes")
 var inventory_kept=restored.coins==legacy.coins and restored.stock.size()==legacy.stock.size()
 for i in range(restored.stock.size()):
  for field in ["uid","grid_x","grid_y","rotation","stolen","paid","condition","defects","fake"]:
   inventory_kept=inventory_kept and restored.stock[i].get(field)==legacy.stock[i].get(field)
 check(inventory_kept,"mark migration preserves money, possessions, layout and hidden provenance")
 check(restored.visitor.item.royal==restored.stock[0].royal and restored.visitor.requests[0].id==restored.stock[0].id and not restored.visitor.has("offers"),"legacy buyers migrate to requests while preserving the selected item's mark")
 restored.stock[0].royal=true
 restored.save_to(path)
 var again=Economy.new(1)
 check(again.load_from(path) and again.stock[0].royal,"version4 persists noble status independently")
 DirAccess.remove_absolute(path)

func production_checks():
 var g=Economy.new(613)
 g.start(true)
 var original_herbs: int=g.materials.herb
 g.start_recipe("heal")
 check(g.jobs.size()==1 and g.materials.herb==original_herbs-2,"alchemy consumes exact ingredients once")
 var uid: String=g.jobs[0].uid
 var before: int=g.stock.size()
 g.collect_job(uid)
 check(g.stock.size()==before and g.jobs.size()==1,"cannot collect unfinished production")
 var before_flower: int=g.materials.flower
 g.start_recipe("perfume")
 check(g.jobs.size()==1 and g.materials.flower==before_flower,"locked recipe consumes nothing")
 g.plant(0,"herb")
 check(g.pots[0].watered and g.materials.seed_herb==1,"sowing consumes a seed and waters initial soil")
 g.close_day()
 g.advance_day(true)
 check(g.pots[0].growth==1 and not g.pots[0].watered,"watered crop grows overnight and dries")
 g.collect_job(uid)
 check(g.stock.size()==before+2 and g.jobs.is_empty(),"finished batch becomes two sellable goods")
 var product: Dictionary=g.stock.back()
 check(product.id=="heal" and not product.fake and not product.stolen and product.condition==100,"crafted stock is clean and fully appraised")
 g.collect_job(uid)
 check(g.stock.size()==before+2,"batch cannot be collected twice")
 g.close_day()
 g.advance_day(true)
 check(g.pots[0].growth==1,"unwatered crop does not grow")
 g.water_pots()
 g.close_day()
 g.advance_day(true)
 check(g.pots[0].ready,"daily care ripens the crop")
 before=g.materials.herb
 g.harvest(0)
 check(g.pots[0].is_empty() and g.materials.herb==before+5,"harvest gives ingredients and clears pot")
 g.coins=2000
 before=g.capacity
 g.upgrade_furniture("sign")
 check(g.capacity>before and g.appeal()==4,"decorative sign raises actual customer capacity")
 before=g.stock_limit()
 g.upgrade_furniture("shelves")
 check(g.stock_limit()==before+24,"shelves add two complete rows of storage cells")
 g.upgrade_furniture("planters")
 check(g.pots.size()==4,"planter rack adds two pots")
 var money: int=g.coins
 g.order_delivery("smith")
 check(g.orders.is_empty() and g.coins==money,"supplier stays locked before trade upgrade")
 g.upgrade_furniture("supplies")
 money=g.coins
 g.order_delivery("smith")
 check(g.orders.size()==1 and g.coins==money-62,"supplier order charges once upfront")
 uid=g.orders[0].uid
 g.order_delivery("smith")
 check(g.orders.size()==1 and g.coins==money-62,"duplicate caravan cannot charge twice")
 before=g.stock.size()
 g.receive_order(uid)
 check(g.stock.size()==before,"cannot receive caravan before arrival")
 g.close_day()
 g.advance_day(true)
 g.close_day()
 g.advance_day(true)
 g.stock.clear()
 while g.stock.size()<g.stock_limit():
  var filler: Dictionary = g.clean_item("bread")
  g.Storage.place(g.stock,filler,12,g.grid_rows())
  g.stock.append(filler)
 g.receive_order(uid)
 check(g.orders.size()==1,"full shelves preserve paid pending caravan")
 g.stock.resize(0)
 g.receive_order(uid)
 check(g.orders.is_empty() and g.stock.size()==3,"arrived delivery adds resale goods")
 check(g.stock[0].id=="axe" and not g.stock[0].stolen,"supplier goods are authentic and legal")
 # The seventh night charges tribute once; early payment also suppresses auto-pay.
 var lord=Economy.new(92)
 lord.start(true)
 lord.coins=1000
 lord.day=7
 money=lord.coins
 lord.close_day()
 check(lord.coins==money-lord.daily_fee()-lord.tribute() and lord.paid_week==1,"seventh night collects weekly tribute")
 money=lord.coins
 lord.close_day()
 check(lord.coins==money,"repeated closing cannot double-charge tribute")
 lord.advance_day(true)
 lord.pay_tribute()
 lord.day=14
 money=lord.coins
 lord.close_day()
 check(lord.coins==money-lord.daily_fee(),"early weekly payment prevents second charge")
 var debt=Economy.new(32)
 debt.start(true)
 debt.day=7
 debt.coins=10
 debt.close_day()
 check(debt.arrears==90 and not debt.lost,"first missed tribute creates arrears instead of instant loss")
 debt.advance_day(true)
 debt.coins=1000
 debt.pay_tribute()
 check(debt.arrears==0 and debt.missed_payments==0 and debt.paid_week==2,"settling arrears restores standing")
 debt.closed=false
 debt.day=21
 debt.coins=10
 debt.close_day()
 debt.advance_day(true)
 debt.day=28
 debt.coins=10
 debt.close_day()
 check(debt.lost,"two unpaid weeks remove shop")
 # All delayed work and the lord's records survive an atomic save/load.
 g.plant(1,"mint")
 g.start_recipe("bread")
 g.order_delivery("herbalist")
 var path: String="res://tests/production-save.json"
 g.save_to(path)
 var loaded=Economy.new(1)
 check(loaded.load_from(path),"production save loads")
 check(loaded.jobs==g.jobs and loaded.pots==g.pots and loaded.orders==g.orders,"save keeps batches crops and incoming deliveries")
 check(loaded.materials==g.materials and loaded.furnishings==g.furnishings and loaded.paid_week==g.paid_week,"save keeps ingredients furniture and tribute")
 DirAccess.remove_absolute(path)
