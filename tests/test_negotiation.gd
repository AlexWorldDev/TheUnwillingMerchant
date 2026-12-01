extends SceneTree
const E=preload("res://scripts/economy.gd")
const N=preload("res://scripts/negotiation.gd")
var passed=0
var failed=0
func check(ok: bool,message: String):
 if ok: passed+=1
 else:
  failed+=1
  push_error(message)

func fixture(seed_value: int) -> E:
 var g=E.new(seed_value)
 g.start()
 g.trading_open=true
 var item=g.clean_item("bottle")
 g.visitor={"type":"seller","person":0,"offers":[{"item":item,"offer":29,"initial_offer":29,"limit":23,"limit_base":23,"patience":3,"turns":0}]}
 g.select_offer(item.uid)
 return g

func _initialize():
 var first_seed=0
 var second_seed=0
 var first_stood=0
 var later_stood=0
 for candidate in range(1,1000):
  var g=fixture(candidate)
  var result=g.negotiate(20)
  if result.ok: continue
  check(g.personal_relation(0)==0,"A reasonable opening bid must not charge relationship damage")
  check(g.negotiation_bounds().x==21,"An opening of twenty must require at least twenty-one next")
  if g.visitor.offer==25 and first_seed==0: first_seed=candidate
  if g.visitor.offer==29: first_stood+=1
  if g.visitor.offer==25:
   result=g.negotiate(21)
   if not result.ok and g.visitor.offer==23 and second_seed==0:
    second_seed=candidate
    check(g.personal_relation(0)==0 and g.negotiation_bounds().x==22,"Mutual concessions 20→25→21→23 must remain friendly and require twenty-two next")
   elif not result.ok and g.visitor.offer==25:
    later_stood+=1
    check(is_equal_approx(g.personal_relation(0),-.29),"A later refusal to concede must charge one percent of the first quote")
  if first_seed>0 and second_seed>0 and first_stood>0 and later_stood>0: break
 check(first_seed>0 and second_seed>0 and first_stood>0 and later_stood>0,"Different clients' decisions must cover both concession and stubborn outcomes")
 var g=fixture(second_seed)
 g.negotiate(20)
 var state=g.rng.state
 var relation=g.personal_relation(0)
 var result=g.negotiate(20)
 check(result.get("blocked",false) and g.rng.state==state and g.personal_relation(0)==relation,"Repeating or worsening the same bid must not reroll or charge a penalty")
 var uid=str(g.visitor.item.uid)
 g.select_offer(uid)
 check(g.negotiation_bounds().x==21 and g.rng.state==state,"Reopening the item must preserve its next valid bid")
 var path="res://tests/negotiation-save.json"
 g.save_to(path)
 var loaded=E.new(1)
 check(loaded.load_from(path),"Mid-negotiation saves must load")
 check(loaded.negotiation_bounds()==g.negotiation_bounds() and loaded.rng.state==g.rng.state,"Loading must preserve the player's concession and the exact next random outcome")
 result=g.negotiate(21)
 var resumed=loaded.negotiate(21)
 check(result==resumed and g.visitor.offer==loaded.visitor.offer and g.personal_relation(0)==loaded.personal_relation(0),"The same resumed counteroffer must have exactly the same result")
 DirAccess.remove_absolute(path)
 var n=N.fresh()
 n.last_player=50
 check(N.bounds(n,false)==Vector2i(1,49),"When selling, the player's next ask must drop symmetrically from fifty to at most forty-nine")
 n.final_claimed=true
 n.attempts=2
 n.last_player=21
 var softened=0
 var firm=0
 var rng_value=RandomNumberGenerator.new()
 for i in range(600):
  rng_value.seed=i+7
  var decision=N.decide(rng_value,22,29,23,23,true,"marfa",0,{},n)
  if decision.accepted or decision.moved: softened+=1
  else: firm+=1
  check(decision.accept_chance>0 and (decision.accepted or decision.move_chance>0),"Saying 'last price' must never switch either persuasion chance to zero")
 check(softened>0 and firm>0,"A 'final' price must sometimes soften and sometimes remain firm")
 rng_value.seed=18
 var over_budget=N.decide(rng_value,90,40,40,100,false,"marfa",100,{},N.fresh(),45)
 check(not over_budget.accepted and over_budget.counter<=45,"Willingness may bend but an actual client's purse must not")
 print("NEGOTIATION_TESTS: ",passed," passed; ",failed," failed; natural concessions, progressive bids, real stubbornness, soft final prices, stable saves and budget")
 quit(0 if failed==0 else 1)
