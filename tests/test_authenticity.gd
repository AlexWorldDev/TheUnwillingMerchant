extends SceneTree
const E=preload("res://scripts/economy.gd")
const A=preload("res://scripts/authenticity.gd")
const B=preload("res://scripts/bargaining.gd")
const D=preload("res://scripts/dialogues.gd")
const P=preload("res://scripts/dialogue_people.gd")
const Trace=preload("res://scripts/trade_trace.gd")
var passed=0
var failed=0
func check(ok: bool,why: String):
 if ok: passed+=1
 else:
  failed+=1
  push_error(why)

func seller(seed_value: int,fake: bool,disclosed: bool=false) -> E:
 var g=E.new(seed_value)
 g.start()
 g.trading_open=true
 var item=g.clean_item("ring")
 item.fake=fake
 var context=B.visit(g.rng,"marfa",true)
 var quote=B.roll(g.rng,"marfa","Украшения",true,context)
 var amount=g.price(item) if disclosed else 100
 g.visitor={"type":"seller","person":0,"bargaining_visit":context,"offers":[{"item":item,"offer":amount,"initial_offer":amount,"limit":amount,"limit_base":amount,"seller_disclosed":disclosed,"bargaining":quote,"patience":3,"turns":0}]}
 g.select_offer(item.uid)
 g.rng.seed=seed_value
 return g

func buyer(seed_value: int,person: int,fake: bool=true) -> E:
 var g=E.new(seed_value)
 g.start()
 g.trading_open=true
 var item=g.clean_item("ring")
 item.fake=fake
 item.location="counter"
 g.stock=[item]
 g.visitor={"type":"buyer","person":person,"requests":[],"bargaining_visit":{"budget":1000,"spent":0,"urgent":false,"urgency_points":0.0}}
 var request=g.buyer_request(item.id,1,person)
 request.initial_rate=10000
 request.pricing={"random_rate":1.0,"effective_rate":1.0,"faction_factor":1.0}
 g.visitor.requests=[request]
 g.select_buyer_stock(item.uid,false)
 g.rng.seed=seed_value
 return g

func _initialize():
 var outcomes: Dictionary={}
 var believed=0
 for seed_value in range(1,1001):
  var g=seller(seed_value,false)
  var value=g.price(g.visitor.item)
  var result=g.accuse_counterfeit()
  if result.outcome=="false_believed":
   believed+=1
   check(g.personal_relation(0)==0 and g.visitor.offer==g.price(A.valued_item(g.visitor.item,false)),"The rare mistaken belief must reprice a genuine item as a copy with no relationship loss")
  else:
   check(result.outcome=="false_rejected" and is_equal_approx(g.personal_relation(0),-.03*value) and g.visitor.offer==100,"False accusation must cost exactly three percent of genuine value and restore the original asking price")
  var state=g.rng.state
  var relation=g.personal_relation(0)
  var count=g.trade_log.size()
  var repeat=g.accuse_counterfeit()
  check(repeat.text==result.text and g.rng.state==state and g.personal_relation(0)==relation and g.trade_log.size()==count,"Repeated accusations must not reroll, repeat penalties or duplicate the speech/log")
  if seed_value<200:
   g=seller(seed_value,true)
   result=g.accuse_counterfeit()
   outcomes[result.outcome]=seed_value
   if result.outcome=="exposed":
    check(g.visitor.offer<g.price(g.visitor.item) and g.personal_relation(0)==0,"An exposed fake must be offered below its actual value, without blaming the player")
   else:
    check(result.outcome=="stubborn" and g.visitor.offer==100,"An obstinate fake seller must keep the original price")
 check(believed>=25 and believed<=80,"Mistaken belief must occur near the specified five percent, not every repeated click")
 check(outcomes.has("exposed") and outcomes.has("stubborn"),"Fake sellers must exhibit both apology and rare stubbornness")
 var g=seller(92,true,true)
 var price=int(g.visitor.offer)
 var result=g.accuse_counterfeit()
 check(result.outcome=="already_disclosed" and g.visitor.offer==price and g.personal_relation(0)==0,"An honestly priced copy must not get a second discount or penalty")
 check(A.detection_chance("sava","Оружие")>A.detection_chance("sava","Ткани") and A.detection_chance("fox","Украшения")>A.detection_chance("marfa","Украшения"),"Recognition must depend on profession, personal experience and the specific category")
 var detected_seed=0
 var missed_seed=0
 for seed_value in range(1,80):
  g=buyer(seed_value,3)
  result=g.present_item(true)
  if result.detected: detected_seed=seed_value
  else: missed_seed=seed_value
 check(detected_seed>0 and missed_seed>0,"Recognition must have real random successes and misses")
 g=buyer(detected_seed,3)
 var genuine=g.price(A.valued_item(g.visitor.item,true))
 var copy=g.price(g.visitor.item)
 result=g.present_item(true)
 check(result.detected and g.visitor.initial_offer==copy and is_equal_approx(g.personal_relation(3),-.05*genuine),"A caught fake must cost five percent of genuine value and move the quote to the copy's value")
 check(is_equal_approx(g.visitor.bargaining.distrust_points,.10),"Detection must tighten concessions by another ten points for this encounter")
 var uid=str(g.visitor.item.uid)
 var state=g.rng.state
 var relation=g.personal_relation(3)
 var words=result.text
 g.clear_buyer_selection()
 g.select_buyer_stock(uid)
 result=g.present_item(true)
 check(g.rng.state==state and g.personal_relation(3)==relation and result.text==words,"Withdrawing/re-presenting a caught item must preserve recognition and not repeat the penalty")
 var path="res://tests/authenticity-save.json"
 var saved=g.save_to(path)
 var loaded=E.new(2)
 var did_load=loaded.load_from(path)
 loaded.select_buyer_stock(uid)
 result=loaded.present_item(true)
 check(saved and did_load and loaded.rng.state==state and is_equal_approx(loaded.personal_relation(3),relation) and result.text==words,"Saving cannot reroll recognition or alter the spoken response")
 var net=relation+g.visitor.offer*.01
 var accepted=g.negotiate(g.visitor.offer)
 check(accepted.ok and is_equal_approx(g.personal_relation(3),net),"The later normal trade bonus must add to the existing deception loss")
 g=buyer(missed_seed,3)
 result=g.present_item(true)
 check(not result.detected and g.visitor.initial_offer==g.price(A.valued_item(g.visitor.item,true)) and g.personal_relation(3)==0,"An unnoticed fake must be negotiated at genuine value without an omniscient penalty")
 g=buyer(1,3)
 result=g.present_item(false)
 check(not result.detected and g.visitor.initial_offer==g.price(g.visitor.item) and g.personal_relation(3)==0,"An openly declared copy must trade normally at copy value")
 var rep=int(g.reputation.shadow)
 accepted=g.negotiate(g.visitor.offer)
 check(accepted.ok and g.reputation.shadow==rep+3,"Selling a disclosed copy must not secretly punish faction reputation")
 g=buyer(1,3,false)
 check(g.visitor.presentation_pending and not g.visitor.has("offer"),"Genuine goods must expose exactly the same claim choice, without revealing truth")
 var blocked=g.negotiate(1)
 check(not blocked.ok and g.personal_relation(3)==0,"A price cannot be submitted before choosing how to present the item")
 result=g.present_item(false)
 check(not result.detected and g.visitor.initial_offer==g.price(A.valued_item(g.visitor.item,false)),"A genuine item may also be voluntarily sold as a copy")
 for entry in loaded.trade_log:
  check(not Trace.format_entry(entry).is_empty(),"Every authenticity and bargaining event must render in the diagnostic journal")
 g=buyer(42,3)
 var old_question="За подлинную работу это выдаёшь или за копию?"
 g.visitor.speech_cache={}
 g.visitor.speech_cache["presentation:"+str(g.visitor.item.uid)+":{}"]=old_question
 saved=g.save_to(path)
 loaded=E.new(2)
 did_load=loaded.load_from(path)
 check(saved and did_load and not loaded.visitor.presentation_pending and loaded.visitor.has("offer"),"A saved unfinished presentation must resume automatically using the item preference")
 var neutral_words=loaded.selected_offer_words().to_lower()
 check(neutral_words!=old_question.to_lower() and not neutral_words.contains("копи") and not neutral_words.contains("подлин") and not neutral_words.contains("поддел") and not neutral_words.contains("оригинал"),"An existing save must replace cached speculative questions with a neutral buyer reaction")
 g.present_item(false)
 saved=g.save_to(path)
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(path))
 legacy.version=8
 legacy.visitor.erase("presentation")
 legacy.visitor.erase("presentation_pending")
 for request in legacy.visitor.requests:
  request.erase("authenticity")
  request.erase("presentations")
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(legacy))
 file.close()
 loaded=E.new(2)
 did_load=loaded.load_from(path)
 uid=str(g.stock[0].uid)
 loaded.select_buyer_stock(uid)
 check(did_load and not loaded.visitor.presentation_pending and loaded.visitor.initial_offer==g.visitor.initial_offer,"A pre-feature save must preserve the valuation of an already-quoted item")
 var fresh=loaded.clean_item("ring")
 loaded.stock.append(fresh)
 loaded.select_buyer_stock(fresh.uid)
 check(not loaded.visitor.presentation_pending and loaded.visitor.presentation.claim_original,"Unquoted genuine goods in an old save must be presented automatically as originals")
 g=seller(42,false)
 result=g.accuse_counterfeit()
 saved=g.save_to(path)
 loaded=E.new(3)
 did_load=loaded.load_from(path)
 var restored_result=loaded.accuse_counterfeit()
 check(saved and did_load and restored_result.text==result.text and loaded.rng.state==g.rng.state and is_equal_approx(loaded.personal_relation(0),g.personal_relation(0)),"The saved seller accusation must not repeat either its throw or its relationship penalty")
 g=seller(42,true)
 uid=str(g.visitor.item.uid)
 g.visitor.item.sell_as_original=true
 var purchased=g.negotiate(g.visitor.initial_offer)
 var owned: Dictionary={}
 for stored in g.stock:
  if str(stored.uid)==uid: owned=stored
 check(purchased.ok and not owned.get("sell_as_original",true),"A purchased copy must default to honest resale even if the incoming item had a disguise flag")
 check(g.set_sale_preference(uid,true) and owned.sell_as_original,"The owned copy preference must be editable before presentation")
 saved=g.save_to(path)
 loaded=E.new(7)
 did_load=loaded.load_from(path)
 for stored in loaded.stock:
  if str(stored.uid)==uid: owned=stored
 check(saved and did_load and owned.sell_as_original,"The resale preference must persist with the individual owned item")
 g=buyer(42,3)
 uid=str(g.stock[0].uid)
 g.select_buyer_stock(uid)
 check(not g.visitor.presentation_pending and not g.visitor.presentation.claim_original and g.visitor.initial_offer==g.price(g.visitor.item),"An unmarked copy must automatically be sold honestly at copy value, without a choice step")
 check(not g.set_sale_preference(uid,true),"An already-discussed copy cannot be relabelled for the same buyer to reroll recognition")
 g=buyer(detected_seed,3)
 uid=str(g.stock[0].uid)
 check(g.set_sale_preference(uid,true),"The player can choose deception in the owned item's inspection")
 g.select_buyer_stock(uid)
 check(g.visitor.presentation.detected and is_equal_approx(g.personal_relation(3),-.05*genuine),"A marked copy must automatically use the existing detection check and penalty")
 for kind in D.BANKS:
  var unique: Dictionary={}
  for line in D.BANKS[kind]: unique[line]=true
  check(D.BANKS[kind].size()==15 and unique.size()==15,"Every dialogue event needs fifteen genuinely distinct alternatives: "+kind)
  for i in range(20):
   check(not D.line(kind,str(i),{"price":32,"item":"этот кубок","wants":"хлеб","count":2,"fine":36}).contains("{"),"Dialogue templates must never leave placeholders on screen")
 for person in P.TALKS:
  var unique: Dictionary={}
  for i in range(1000): unique[P.line(person,str(i))]=true
  check(unique.size()==15,"Every named NPC needs fifteen distinct personal introductions: "+person)
 g=seller(104,true)
 state=g.rng.state
 words=g.visitor_words()
 for i in range(20): check(g.visitor_words()==words and g.rng.state==state,"Redraw must not change dialogue or consume trading randomness")
 DirAccess.remove_absolute(path)
 print("AUTHENTICITY_TESTS: ",passed," passed; ",failed," failed; exposure, false claims, open copies, profession detection, saved outcomes, fair pricing and fifteen dialogue variants")
 quit(0 if failed==0 else 1)
