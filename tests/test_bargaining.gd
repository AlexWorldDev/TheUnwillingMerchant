extends SceneTree
const E=preload("res://scripts/economy.gd")
const B=preload("res://scripts/bargaining.gd")
const C=preload("res://scripts/catalog.gd")
const Trace=preload("res://scripts/trade_trace.gd")
var failures=0
var passed=0
func check(ok: bool,message: String):
 if ok:
  passed+=1
 else:
  failures+=1
  push_error(message)

func buyer() -> E:
 var g=E.new(721)
 g.start(true)
 var item=g.clean_item("dagger")
 g.stock=[item]
 g.visitor={"type":"buyer","person":1,"requests":[],"bargaining_visit":{"budget":200,"spent":0,"urgent":false,"urgency_points":0.0}}
 var request=g.buyer_request("dagger",1,1)
 request.initial_rate=6250
 request.bargaining.base=.30
 request.bargaining.expert_points=0.0
 request.bargaining.urgency_points=0.0
 g.visitor.requests=[request]
 g.select_buyer_stock(item.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 return g

func _initialize():
 for person in C.PEOPLE:
  check(B.PROFILES.has(person.id),"Each named citizen needs an individual bargaining profile")
 check(B.profile("severin")["class"]!=B.profile("matvey")["class"],"Religious affiliation must not imply identical personal wealth")
 var random=RandomNumberGenerator.new()
 random.seed=9271
 var seen: Dictionary={}
 var poor=0.0
 var rich=0.0
 for i in range(200):
  for seller in [true,false]:
   for id in ["marfa","teodor","greta","ratmir","fox","agata"]:
    var q=B.roll(random,id,"unknown",seller,{"urgency_points":0.0})
    check(q.base>=q.range_min and q.base<=q.range_max,"Base rolls must remain inside caste ranges")
    if seller and id=="marfa":
     poor+=q.base
     seen[snappedf(q.base,.00001)]=true
    if seller and id=="teodor": rich+=q.base
 check(seen.size()>30 and poor>rich*3,"A citizen must vary between visits while poor sellers concede substantially more")
 var a=RandomNumberGenerator.new()
 var b=RandomNumberGenerator.new()
 a.seed=82
 b.seed=82
 var expert=B.roll(a,"sava","Оружие",true,{"urgency_points":0.0})
 var other=B.roll(b,"sava","Ткани",true,{"urgency_points":0.0})
 check(is_equal_approx(B.concession(other,0,true)-B.concession(expert,0,true),.04),"A smith's own trade must tighten concessions by four points")
 var neutral={"base":.20,"expert_points":0.0,"urgency_points":0.0}
 var urgent=neutral.duplicate(true)
 urgent.urgency_points=.10
 check(is_equal_approx(B.concession(urgent,0,true)-B.concession(neutral,0,true),.10),"Urgency adds percentage points rather than multiplying the price")
 check(B.limit(100,neutral,100,true)==72 and B.limit(100,neutral,-100,true)==88,"Friendship must change seller concessions by at most eight points")
 check(B.limit(100,neutral,100,false)==128 and B.limit(100,neutral,-100,false)==112,"Friendship must change buyer concessions symmetrically")
 check(B.limit(100,neutral,0,false,107)==107,"A willing buyer cannot exceed the actual purse")
 check(B.limit(41,neutral,0,true)==33 and B.limit(41,neutral,0,false)==49,"Whole coins must round towards the first quote on both sides")
 var g=buyer()
 var uid=str(g.stock[0].uid)
 var original_quote=g.visitor.bargaining.duplicate(true)
 var rng_state=g.rng.state
 var initial_limit=int(g.visitor.limit)
 var original_log=g.trade_log.size()
 for i in range(8): g.select_buyer_stock(uid)
 check(g.rng.state==rng_state and g.visitor.bargaining==original_quote and g.visitor.limit==initial_limit,"Repeated selection must never reroll circumstances or concessions")
 check(g.trade_log.size()==original_log,"Repeated inspection must not spam duplicate initial quote entries")
 var result=g.negotiate(90)
 check(not result.ok and is_equal_approx(g.personal_relation(1),-.4),"A rejected bid must lose one percent of the first quote")
 var refusal=g.trade_log.back().duplicate(true)
 check(refusal.initial==40 and refusal.amount==90 and refusal.limit==initial_limit and refusal.next_offer==g.visitor.offer,"A rejection log must snapshot the attempted and counter prices before mutation")
 check(is_equal_approx(refusal.raw_relation,-.4) and refusal.relation_after==g.personal_relation(1),"A rejection log must explain the real relationship penalty")
 var path="res://tests/bargaining-save.json"
 var saved=g.save_to(path)
 var restored=E.new(1)
 var loaded=restored.load_from(path)
 restored.select_buyer_stock(uid)
 if restored.visitor.get("presentation_pending",false): restored.present_item(not restored.visitor.item.fake)
 check(saved and loaded and restored.visitor.bargaining==g.visitor.bargaining and restored.visitor.limit==g.visitor.limit,"Loading a negotiated quote must preserve its random roll and personal limit")
 check(restored.rng.state==g.rng.state and restored.trade_log.size()==g.trade_log.size(),"Loading and reinspection must not consume random state or duplicate the saved journal")
 var expected=restored.negotiate(50)
 result=g.negotiate(50)
 check(result.ok and expected.ok and g.personal_relation(1)==restored.personal_relation(1),"Resuming the same bid after load must yield the same result")
 var success=g.trade_log.back()
 check(is_equal_approx(success.adverse,.25) and is_equal_approx(success.multiplier,.5625) and is_equal_approx(success.raw_relation,.28125),"The log must expose the exact squared adverse-price multiplier")
 check(is_equal_approx(success.item_relation_total,-.11875) and success.budget_after==150 and success.coins_after==g.coins,"The journal must show net relationship movement, actual payment and remaining client funds")
 var earlier=g.trade_log.filter(func(entry): return int(entry.seq)==int(refusal.seq))
 check(earlier.size()==1 and earlier[0]==refusal,"Earlier log entries must remain immutable whether the client concedes or holds their price")
 for entry in g.trade_log:
  var words=Trace.format_entry(entry)
  check(words.contains(entry.item_name) and words.contains("Первое предложение"),"Saved events must format into a readable Russian explanation")
 # A multi-item client has a single purse, shared across all actual purchases.
 g=buyer()
 var second=g.clean_item("dagger")
 g.stock.append(second)
 g.visitor.requests[0].qty=2
 g.visitor.bargaining_visit.budget=65
 result=g.negotiate(50)
 check(result.ok and g.visitor.type=="buyer" and g.buyer_budget()==15,"Buying one item must reduce the client's visit-wide purse")
 g.select_buyer_stock(second.uid)
 if g.visitor.get("presentation_pending",false): g.present_item(not g.visitor.item.fake)
 check(g.visitor.initial_offer==15 and g.visitor.limit==15,"The next quoted item must honour only the remaining money")
 result=g.negotiate(15)
 check(result.ok and g.visitor.is_empty(),"A spent purse ends the remaining shopping visit cleanly")
 # Seller rolls belong to each physical item and persist across selection.
 g=E.new(527)
 g.start(true)
 var first=g.visitor.item.uid
 var quote=g.visitor.bargaining.duplicate(true)
 g.select_offer(first)
 g.negotiate(1)
 g.select_offer(first)
 check(g.visitor.bargaining==quote and g.visitor.initial_offer==g.visitor.offers[0].initial_offer,"Seller haggling must preserve each item's first quote and its roll")
 var events=g.trade_log.size()
 var relation=g.personal_relation(0)
 g.coins=0
 g.negotiate(100)
 check(g.trade_log.size()==events+1 and g.trade_log.back().title=="Предложение не отправлено" and g.personal_relation(0)==relation,"An unfunded player bid must be logged without a relationship penalty")
 for i in range(205): g.trace_blocked(10,"Проверка ограничения журнала")
 check(g.trade_log.size()==200,"The persisted diagnostic journal must stay bounded")
 g.clear_trade_log()
 check(g.trade_log.is_empty(),"Clearing the journal must leave business state unchanged")
 DirAccess.remove_absolute(path)
 print("BARGAINING_TESTS: ",passed," passed; ",failures," failed; caste rolls, expertise, urgency, eight-point relationships, budget, stable saves and exact diagnostic history")
 quit(0 if failures==0 else 1)
