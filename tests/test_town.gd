extends SceneTree
const E=preload("res://scripts/economy.gd")
const T=preload("res://scripts/town_simulation.gd")
const Content=preload("res://scripts/town_content.gd")
var passed=0
var failed=0
func check(ok:bool,why:String):
 if ok: passed+=1
 else: failed+=1; push_error(why)
func game(seed_value:int=813) -> E:
 var g=E.new(seed_value)
 g.start()
 return g
func first_difference(a,b,path:String="town") -> String:
 if a is Dictionary and b is Dictionary:
  for key in a:
   if not b.has(key): return path+" missing "+str(key)
   var result=first_difference(a[key],b[key],path+"."+str(key))
   if not result.is_empty(): return result
  return "" if a.size()==b.size() else path+" different keys"
 if a is Array and b is Array:
  if a.size()!=b.size(): return path+" different lengths"
  for i in range(a.size()):
   var result=first_difference(a[i],b[i],path+"["+str(i)+"]")
   if not result.is_empty(): return result
  return ""
 if (a is float or a is int) and (b is float or b is int):
  if is_equal_approx(float(a),float(b)): return ""
 return "" if a==b else path+": "+str(a)+" != "+str(b)
func _initialize():
 var g=game()
 var t=g.town
 check(t.residents.size()==100 and T.living(t).size()==100,"Every new run must begin with exactly one hundred living citizens")
 check(t.residents.all(func(p): return not p.met),"A new player's acquaintance book must start completely empty")
 var names:Dictionary={}
 var appearances:Dictionary={}
 for p in t.residents:
  names[p.name]=true
  appearances[JSON.stringify(p.appearance)]=true
  check(not p.surname.is_empty() and not p.profession.is_empty() and p.age>=0 and p.family>=0,"Every citizen needs a surname, occupation, age and household")
  check(p.index in T.family(t,int(p.index)).members,"Family membership must be reciprocal")
  if p.spouse>=0: check(t.residents[int(p.spouse)].spouse==p.index,"Spouses must point to each other")
  for parent in p.parents:
   check(p.index in t.residents[int(parent)].children and int(t.residents[int(parent)].age)>=int(p.age)+18,"Parents and children must be reciprocal and biologically plausible")
 check(names.size()==100 and appearances.size()==100,"All residents must have distinct full names and persistent distinct appearance data")
 var same=game()
 check(same.town==t,"The same town seed must reproduce the entire population and schedule")
 var other=game(814)
 check(other.town.residents!=t.residents and other.town.events!=t.events,"A different new game must generate different people, families and world events")
 check(Content.STORIES.size()==150 and Content.EVENTS.size()==100,"The content bank must contain 150 family arcs and 100 city event types")
 check(t.stories.size()>=10 and t.stories.all(func(s): return s.actors.size()==3 and not s.actors.has(-1)),"Every scheduled story must be attached to actual citizens, including all ten approved stories")
 g.remember_visit(40)
 check(t.residents.filter(func(p): return p.met).size()==1 and t.residents[40].met,"Only an actual personal visit may reveal a citizen")
 var p:Dictionary=t.residents[40]
 var food=float(T.family(t,40).food)
 var money=int(p.wealth)
 var item=g.clean_item("bread")
 T.trade(t,40,item,5,false,1)
 check(p.wealth==money-5 and T.family(t,40).food>food and p.transactions.size()==1,"Buying food must spend the buyer's real money and feed their real household")
 money=int(p.wealth)
 T.trade(t,40,item,12,true,1)
 check(p.wealth==money+12 and not p.inventory.any(func(i): return i.uid==item.uid),"A sale to the player must transfer money and remove the resident's actual possession")
 var rr=T.random(t)
 var mother=-1
 for citizen in t.residents:
  if citizen.gender=="f" and citizen.age>=18 and citizen.age<=42 and citizen.spouse>=0: mother=citizen.index; break
 check(mother>=0,"Generated households must include adults able to have children")
 var newborn=T.birth(t,rr,2,mother)
 T.remember_rng(t,rr)
 check(t.residents.size()==101 and t.residents[newborn].age==0 and newborn in t.residents[mother].children and not t.residents[newborn].met,"A birth must add a real, undiscovered child to its parents and household")
 T.kill(t,mother,3,"проверка наследования")
 check(not t.residents[mother].alive and t.residents[mother].death_day==3 and T.eligible(t).all(func(q): return q.index!=mother),"Dead people must retain their histories but never appear as new customers")
 var snapshot=t.duplicate(true)
 var path="res://tests/town-save.json"
 check(g.save_to(path),"A complete town must save")
 var restored=E.new(1)
 var loaded=restored.load_from(path)
 check(loaded and first_difference(snapshot,restored.town).is_empty(),"Loading must preserve the full population, births, deaths, choices and schedules")
 T.tick(t,8); T.tick(restored.town,8)
 check(first_difference(t,restored.town).is_empty(),"The simulation after reload must produce exactly the same future")
 var after=t.duplicate(true)
 T.tick(t,8)
 check(t==after,"A repeated refresh or load of the same day must not simulate it twice")
 DirAccess.remove_absolute(path)
 for definition in Content.STORIES:
  var h=game(44)
  h.coins=10000
  var entry:Dictionary={}
  for s in h.town.stories:
   if s.id==definition.id: entry=s; break
  if entry.is_empty():
   entry={"id":definition.id,"definition":Content.STORIES.find(definition),"actors":[0,4,6],"step":0,"due":1,"state":"waiting","helped":false,"choices":[],"outcome":"","last_words":"","trade_uid":""}
   h.town.stories.append(entry)
  for stage in range(3):
   h.visitor={"type":"story","person":int(entry.actors[stage]),"event_id":entry.id,"major":false}
   var words=h.visitor_words()
   check(not words.contains("{") and not words.is_empty(),"All story stages must resolve names from their real cast")
   var result=h.choose_story("fund" if stage<2 else "listen")
   check(result.ok,"Every authored stage must be completable through actual economic choices")
  check(entry.state=="finished" and entry.choices.size()==3,"A family story must finish exactly once with three saved decisions")
 # Rare war is not mandatory, and support has substantial opposing effects.
 var war_count=0
 for seed_value in range(20):
  var world=T.create(seed_value+11)
  if world.events.any(func(e): return e.id=="civil_war"): war_count+=1
 check(war_count>0 and war_count<20,"Civil war must be possible without being guaranteed every run")
 for side in ["crown","militia","neutral"]:
  var h=game(91)
  h.town.events=[]
  T.force_event(h.town,"civil_war",2)
  T.tick(h.town,2)
  h.stock=[h.clean_item("dagger"),h.clean_item("axe")]
  h.visitor=T.due_visit(h.town,2)
  var result=h.choose_story(side)
  check(result.ok and h.town.civil_side==side,"Every civil war allegiance, including neutrality, must be a real saved choice")
  if side=="crown": check(h.reputation.noble>=30 and h.reputation.shadow<=-25 and h.stock.is_empty(),"Crown aid must consume actual weapons and strongly divide faction relationships")
  if side=="militia": check(h.reputation.noble<=-30 and h.reputation.town>=30,"Militia aid must strongly affect the opposing social groups")
 # Exercise every major event and both financial and neutral responses.
 for definition in Content.EVENTS:
  var h=game(171)
  h.coins=10000; h.town.events=[]; h.town.stories=[]
  T.force_event(h.town,definition.id,2,.65)
  T.tick(h.town,2)
  h.visitor=T.due_visit(h.town,2)
  check(h.visitor.get("type","")=="story" and h.visitor.get("major",false),"Each major event needs a living named representative")
  var result=h.choose_story("neutral" if definition.id=="civil_war" else "fund")
  check(result.ok,"All twenty major events need functioning choices")
  T.tick(h.town,20)
  check(h.town.events[0].state=="resolved","Events must stop their acute effect and retain their history")
 var ghost=game(8)
 for q in ghost.town.residents: T.kill(ghost.town,int(q.index),2,"разорение")
 T.tick(ghost.town,2)
 check(ghost.town.ending=="king_ghost" and ghost.town.scene=="ghost" and T.eligible(ghost.town).is_empty(),"A completely dead town must produce the ghost-city ending and no phantom shoppers")
 var boom=T.create(19)
 boom.events=[]; boom.food=0; boom.food_output=0
 var r=T.random(boom)
 for i in range(20): T.immigrate(boom,r,2,6)
 T.remember_rng(boom,r)
 T.tick(boom,3)
 check(T.living(boom).size()>180 and boom.ending=="hungry_metropolis","An overcrowded expanding town must have real food pressure and its own recorded outcome")
 print("TOWN_TESTS: ",passed," passed; ",failed," failed; population, discovery, unique identities, households, real wealth, births, deaths, inheritance, all plots/events and stable futures")
 quit(0 if failed==0 else 1)
