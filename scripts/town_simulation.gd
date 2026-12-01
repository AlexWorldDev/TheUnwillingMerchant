extends RefCounted
## One private, saveable town per run. This module never uses the trade RNG.
const C=preload("res://scripts/catalog.gd")
const B=preload("res://scripts/bargaining.gd")
const Content=preload("res://scripts/town_content.gd")
const Portraits=preload("res://scripts/portrait_library.gd")
const MALE=["Егор","Тихон","Лука","Фома","Пётр","Андрей","Назар","Глеб","Мирон","Степан","Илья","Гаврила","Данила","Иван","Семён","Яромир","Остап","Фёдор","Влас","Мартин"]
const FEMALE=["Дарья","Вера","Арина","Анна","Марта","Злата","Милена","Лада","Нина","Аксинья","Пелагея","Ольга","Таисия","Елена","Ярина","Аглая","Алёна","Устинья","Василиса","Надежда"]
const SURNAMES=["Руднев","Кузнецов","Боровиков","Лебедев","Мельников","Ткачёв","Дубровин","Луговцев","Соколов","Калинин","Крылов","Овчинников","Грачёв","Лапин","Туманов","Горин","Рябинин","Смолин","Зубов","Баженов","Громов","Дроздов","Корнеев","Ветров","Гончаров","Лесков","Рогов","Логинов","Зорин","Чернов","Серов","Долин","Каменев","Раков","Беликов","Жданов","Зимин","Ершов","Быков","Медведев"]
const WOMEN=[0,4,6,11,13,14,16]
const FOODS=["bread","stew","soup","pie","pickles","roast","cheese","mead"]

static func random(t: Dictionary) -> RandomNumberGenerator:
 var r=RandomNumberGenerator.new()
 r.seed=int(t.seed)
 r.state=int(t.rng_state)
 return r

static func remember_rng(t: Dictionary,r: RandomNumberGenerator):
 t.rng_state=str(r.state)

static func log_event(t: Dictionary,day: int,text: String,kind: String="news",person: int=-1):
 t.sequence=int(t.get("sequence",0))+1
 t.history.append({"seq":t.sequence,"day":day,"kind":kind,"person":person,"text":text})
 if t.history.size()>500: t.history.pop_front()

static func resident(t: Dictionary,index: int) -> Dictionary:
 return t.residents[index]

static func family(t: Dictionary,index: int) -> Dictionary:
 return t.families[int(t.residents[index].family)]

static func item_for(r: RandomNumberGenerator,id: String,owner: int,serial: int) -> Dictionary:
 var item=C.create_item(r,id)
 item.uid="town-%d-%d" % [owner,serial]
 item.owner=owner
 return item

static func make_person(r: RandomNumberGenerator,index: int,gender: String,age: int,day: int) -> Dictionary:
 var bases:Array=[]
 for n in range(C.PEOPLE.size()):
  if (n in WOMEN)==(gender=="f"): bases.append(n)
 var base=index if index<C.PEOPLE.size() else int(bases[r.randi_range(0,bases.size()-1)])
 var source:Dictionary=C.PEOPLE[base]
 var profile:Dictionary=B.profile(source.id)
 var first:String=(FEMALE if gender=="f" else MALE)[r.randi_range(0,19)]
 var jobs={"town":["земледелец","водонос","пасечник","пекарь","прачка"],"guild":["плотник","кожевник","гончар","ткач","кузнец"],"noble":["дворянский писарь","управляющий","сборщик податей"],"church":["служитель приюта","монастырский писец","помощник лекаря"],"guard":["городской дозорный","ветеран","сторож заставы"],"shadow":["возчик","перевозчик","ночной посредник"]}
 var role:String=source.role if index<18 else jobs[source.faction][r.randi_range(0,jobs[source.faction].size()-1)]
 if index==0: role="красильщица"
 if index==13: role="дворянка"
 if gender=="m" and role=="прачка": role="работник прачечной"
 if gender=="f":
  var feminine={"пекарь":"пекарка","земледелец":"земледелица","водонос":"водоноска","ткач":"ткачиха","городской дозорный":"городская дозорная","смотритель":"смотрительница"}
  role=feminine.get(role,role)
 if age<16: role="ребёнок" if age<10 else "ученик"
 var wealth=r.randi_range(35,150)
 if profile["class"]=="poor": wealth=r.randi_range(15,65)
 if profile["class"]=="wealthy": wealth=r.randi_range(240,650)
 var income=r.randi_range(4,9) if age>=16 else 0
 if profile["class"]=="wealthy": income=r.randi_range(10,18)
 var p={"id":source.id if index<18 else "resident_%04d" % index,"index":index,"first_name":first,"surname":"","name":first,"gender":gender,"age":age,"birth_day":day-age*360,"role":role,"profession":role,"faction":source.faction,"archetype":source.id,"portrait":source.portrait,"atlas":source.get("atlas","res://assets/detail/portraits.png"),"class":profile["class"],"appearance":{},"family":-1,"spouse":-1,"parents":[],"children":[],"marital":"не состоит в браке","alive":true,"present":true,"met":false,"health":r.randi_range(80,100),"wealth":wealth,"daily_income":income,"inventory":[],"transactions":[],"stories":[],"death_day":0,"death_cause":"","wellbeing":65.0,"hunger_days":0,"notes":[],"links":{},"pregnant_until":0}
 if age>=16:
  var typical=preferred_item(p)
  p.inventory.append(item_for(r,typical,index,0))
  p.inventory.append(item_for(r,["cloth","lantern","bottle","coins"][r.randi_range(0,3)],index,1))
 return p

static func preferred_item(p: Dictionary) -> String:
 if p.age<16: return "bread"
 var jobs={"town":["bread","cheese","mead","roast"],"guild":["axe","cloth","scales"],"noble":["ring","chalice","book"],"church":["candles","heal","book"],"guard":["dagger","crossbow","lantern"],"shadow":["lantern","coins","bottle"]}
 var choices:Array=jobs[p.faction]
 return choices[posmod(int(p.index),choices.size())]

static func set_family_name(t: Dictionary,p: Dictionary):
 var f:Dictionary=t.families[int(p.family)]
 var surname:String=f.surname
 if p.gender=="f": surname=surname+"а" if not surname.ends_with("ой") else surname.trim_suffix("ой")+"ая"
 p.surname=surname
 var names:Array=FEMALE if p.gender=="f" else MALE
 for retry in range(names.size()):
  var duplicate=false
  for other in t.residents:
   if int(other.index)<int(p.index) and other.get("name","")==p.first_name+" "+surname: duplicate=true; break
  if not duplicate: break
  p.first_name=names[posmod(names.find(p.first_name)+1,names.size())]
 p.name=p.first_name+" "+surname

static func create(seed_value: int,day: int=1) -> Dictionary:
 var r=RandomNumberGenerator.new()
 r.seed=absi((str(seed_value)+":living-town-v1").hash())+1
 var t={"version":1,"seed":str(r.seed),"rng_state":str(r.state),"residents":[],"families":[],"stories":[],"events":[],"history":[],"sequence":0,"last_day":day,"food":900.0,"food_output":105.0,"housing":125,"prosperity":50.0,"scene":"normal","ruin":0.0,"civil_side":"neutral","ending":"","active":[],"petition":0,"freedom_discount":0,"last_visit":-1,"births":0,"deaths":0,"immigrants":0,"departures":0,"pending_message":"","trade_count":0}
 var men:Array=[]
 var women:Array=[]
 for n in range(100):
  var gender="f" if (n in WOMEN if n<18 else n%2==0) else "m"
  var age=r.randi_range(22,65) if n<70 else r.randi_range(1,15)
  t.residents.append(make_person(r,n,gender,age,day))
  if n<70:
   if gender=="f": women.append(n)
   else: men.append(n)
 var surnames=SURNAMES.duplicate()
 for n in range(surnames.size()-1,0,-1):
  var k=r.randi_range(0,n)
  var tmp=surnames[n]; surnames[n]=surnames[k]; surnames[k]=tmp
 for n in range(25):
  var a=int(men.pop_front())
  var b=int(women.pop_front())
  var f={"id":n,"surname":surnames[n],"name":surnames[n]+"ы","members":[a,b],"food":r.randi_range(8,24)*1.0,"home":"двор %d у %s" % [n+1,["реки","мельницы","площади","заставы","мастерских"][n%5]],"shelter":100.0,"pregnancy":0}
  t.families.append(f)
  for i in [a,b]:
   t.residents[i].family=n
   t.residents[i].age=maxi(36,int(t.residents[i].age))
   t.residents[i].birth_day=day-int(t.residents[i].age)*360
   t.residents[i].marital="в браке"
  t.residents[a].spouse=b
  t.residents[b].spouse=a
 for i in men+women:
  var n=t.families.size()
  t.families.append({"id":n,"surname":surnames[n%surnames.size()],"name":surnames[n%surnames.size()]+"ы","members":[i],"food":8.0,"home":"комната у рынка %d" % n,"shelter":100.0,"pregnancy":0})
  t.residents[i].family=n
 for i in range(70,100):
  var f:Dictionary=t.families[posmod(i-70,25)]
  var child:Dictionary=t.residents[i]
  child.family=f.id
  child.parents=f.members.slice(0,2)
  f.members.append(i)
  for parent in child.parents: t.residents[parent].children.append(i)
 for p in t.residents:
  set_family_name(t,p)
  if p.gender=="f" and p.age>=18 and p.age<=42 and p.spouse>=0 and r.randf()<.12: p.pregnant_until=day+r.randi_range(12,50)
 Portraits.assign_all(t)
 for n in range(Content.STORIES.size()):
  var definition:Dictionary=Content.STORIES[n]
  if not definition.mandatory and r.randf()>.25: continue
  var a=cast(t,definition.role,r)
  var kin:Array=family(t,a).members.filter(func(i): return i!=a and int(t.residents[i].age)>=16)
  var b=int(kin[r.randi_range(0,kin.size()-1)]) if not kin.is_empty() else cast(t,"common",r,a)
  if definition.id=="rings":
   if int(t.residents[a].spouse)>=0: b=int(t.residents[a].spouse)
   else:
    var partners:Array=t.residents.filter(func(p): return p.gender!=t.residents[a].gender and p.age>=18 and p.spouse<0 and p.family!=t.residents[a].family)
    if not partners.is_empty(): b=int(partners[r.randi_range(0,partners.size()-1)].index)
  var c=cast(t,"common",r,a)
  var actors=[a,b,c]
  # This relationship is explicit and belongs to this run's actual citizens.
  t.residents[a].links[definition.id]=b
  for actor in actors: t.residents[actor].stories.append(definition.id)
  t.stories.append({"id":definition.id,"definition":n,"actors":actors,"step":0,"due":day+2+n*2+r.randi_range(0,5) if definition.mandatory else day+r.randi_range(3,85),"state":"waiting","helped":false,"choices":[],"outcome":"","last_words":"","trade_uid":""})
 for n in range(Content.EVENTS.size()):
  var d:Dictionary=Content.EVENTS[n]
  if r.randf()>float(d.chance): continue
  var actor=cast(t,d.role,r)
  t.events.append({"id":d.id,"definition":n,"due":day+r.randi_range(9,90),"duration":r.randi_range(5,15),"severity":r.randf_range(.35,1.0),"actor":actor,"state":"waiting","choice":"","until":0})
 t.content_version=3
 t.rng_state=str(r.state)
 log_event(t,day,"Создан город: 100 жителей, %d семей, %d семейных историй. Будущее ещё не известно." % [t.families.size(),t.stories.size()],"generation")
 return t

static func cast(t: Dictionary,group: String,r: RandomNumberGenerator,exclude: int=-1) -> int:
 var found:Array=[]
 for p in t.residents:
  if p.index!=exclude and p.alive and p.present and p.age>=18 and p["class"]==group: found.append(p.index)
 if found.is_empty():
  for p in t.residents:
   if p.index!=exclude and p.alive and p.present and p.age>=16: found.append(p.index)
 return int(found[r.randi_range(0,found.size()-1)]) if not found.is_empty() else -1

static func living(t: Dictionary) -> Array:
 return t.get("residents",[]).filter(func(p): return p.alive and p.present)

static func eligible(t: Dictionary) -> Array:
 return living(t).filter(func(p): return p.age>=16)

static func choose_customer(t: Dictionary,day: int) -> int:
 var r=random(t)
 var candidates=eligible(t)
 if candidates.is_empty(): return -1
 var p:Dictionary=candidates[r.randi_range(0,candidates.size()-1)]
 for retry in range(5):
  if int(p.index)!=int(t.last_visit) and (r.randf()<.35 or not p.met): break
  p=candidates[r.randi_range(0,candidates.size()-1)]
 t.last_visit=p.index
 remember_rng(t,r)
 return int(p.index)

static func substitute(t: Dictionary,text: String,actors: Array) -> String:
 if actors.is_empty(): return text
 var a:Dictionary=t.residents[int(actors[0])]
 var b:Dictionary=t.residents[int(actors[1])] if actors.size()>1 else a
 var forms={"поспорил":"поспорила","вернулся":"вернулась","нашёл":"нашла","исправил":"исправила","не получил":"не получила","уехал":"уехала","собрал":"собрала","попросил":"попросила","заметил":"заметила","велел":"велела","пошёл":"пошла","принёс":"принесла","считали погибшим":"считали погибшей"}
 for token in ["{a}","{b}"]:
  var speaker:Dictionary=a if token=="{a}" else b
  if speaker.gender=="f":
   for male in forms: text=text.replace(token+" "+male,token+" "+forms[male])
 return text.replace("{a}",a.name).replace("{b}",b.name).replace("{family}",family(t,int(a.index)).surname+"ых")

static func story_definition(story: Dictionary) -> Dictionary:
 return Content.STORIES[int(story.definition)]

static func event_definition(event: Dictionary) -> Dictionary:
 return Content.EVENTS[int(event.definition)]

static func due_visit(t: Dictionary,day: int) -> Dictionary:
 var candidates:Array=[]
 for event in t.events:
  if event.state=="active" and event.choice.is_empty() and int(event.get("next_visit",event.due))<=day: candidates.append({"major":true,"entry":event,"due":event.due})
 for story in t.stories:
  if story.state=="waiting" and int(story.due)<=day: candidates.append({"major":false,"entry":story,"due":story.due})
 candidates.sort_custom(func(a,b): return int(a.due)<int(b.due))
 for candidate in candidates:
  var e:Dictionary=candidate.entry
  if candidate.major:
   var actor=int(e.actor)
   if not t.residents[actor].alive or not t.residents[actor].present:
    var r=random(t); actor=cast(t,event_definition(e).role,r); remember_rng(t,r)
    if actor<0: continue
    e.actor=actor
   return {"type":"story","person":actor,"event_id":e.id,"major":true}
  var step=int(e.step)
  var actor=int(e.actors[mini(step,e.actors.size()-1)])
  if not t.residents[actor].alive or not t.residents[actor].present:
   e.state="interrupted"
   e.outcome="Историю прервала судьба её участника."
   log_event(t,day,"%s: %s" % [story_definition(e).title,e.outcome],"story",actor)
   continue
  return {"type":"story","person":actor,"event_id":e.id,"major":false}
 return {}

static func entry_for(t: Dictionary,id: String,major: bool) -> Dictionary:
 for e in t.events if major else t.stories:
  if e.id==id: return e
 return {}

static func defer_visit(t: Dictionary,v: Dictionary,day: int):
 var e=entry_for(t,v.event_id,v.major)
 if e.is_empty(): return
 if v.major: e.next_visit=day+2
 else: e.due=day+2

static func words(t: Dictionary,v: Dictionary) -> String:
 if not str(v.get("story_answer","")).is_empty(): return str(v.story_answer)
 var e=entry_for(t,v.event_id,v.major)
 if e.is_empty(): return "Потом поговорим. Сейчас голова другим занята."
 if v.major:
  return substitute(t,event_definition(e).line,[e.actor,int(family(t,int(e.actor)).members[0])])
 var d=story_definition(e)
 var step=int(e.step)
 return substitute(t,d.lines[step if step<2 else (2 if e.helped else 3)],e.actors)

static func choices(t: Dictionary,v: Dictionary) -> Array:
 var e=entry_for(t,v.event_id,v.major)
 if e.is_empty(): return []
 if not v.major:
  var d=story_definition(e)
  if int(e.step)>=2: return [{"id":"listen","text":"Берегите себя. Заглядывайте ещё."}]
  var gift:String=C.definition(d.item).name
  var action:String=d.get("action","donate")
  var help_text:String=d.choices[0]+(" · "+gift if action in ["donate","lend"] else "")
  var result:Array=[{"id":"help","text":help_text}]
  if action in ["donate","lend"]: result.append({"id":"fund","text":"Помогу деньгами · %d мон." % int(d.cost)})
  elif not int(e.step) in e.get("asked_steps",[]): result.append({"id":"ask","text":"Расскажи подробнее. Что здесь произошло?"})
  result.append({"id":"decline","text":d.choices[1]})
  return result
 var definition=event_definition(e)
 if definition.id=="civil_war":
  return [{"id":"crown","text":"Передать оружие отряду наместника"},{"id":"militia","text":"Передать припасы городскому ополчению"},{"id":"neutral","text":"Я не стану выбирать сторону"}]
 return [{"id":"aid","text":definition.get("aid_text","Передам припасы и помогу соседям")},{"id":"fund","text":definition.get("fund_text","Дам 35 монет на общее дело")},{"id":"neutral","text":definition.get("neutral_text","Сначала позабочусь о своей лавке")}]

static func take_goods(game,ids: Array,count: int) -> bool:
 var selected:Array=[]
 for item in game.stock:
  if item.id in ids: selected.append(item)
  if selected.size()==count: break
 if selected.size()<count: return false
 for item in selected: game.stock.erase(item)
 return true

static func decide(game,choice: String) -> Dictionary:
 var t:Dictionary=game.town
 var v:Dictionary=game.visitor
 var e=entry_for(t,v.event_id,v.major)
 if e.is_empty() or not game.pending_trade.is_empty(): return {"ok":false,"text":"Сначала закончим начатое дело."}
 var actor=int(v.person)
 if v.major: return decide_major(game,e,choice)
 var d=story_definition(e)
 var action:String=d.get("action","donate")
 if choice=="ask":
  if not e.has("asked_steps"): e.asked_steps=[]
  if not int(e.step) in e.asked_steps: e.asked_steps.append(int(e.step))
  var answer=substitute(t,d.get("ask","Дело касается семьи {family}. Я пришёл к тебе потому, что не хочу решать за спиной у родных."),e.actors)
  v.story_answer=answer
  return {"ok":true,"text":answer,"conversation":true}
 var helped=false
 if choice=="help":
  if action=="donate":
   if not take_goods(game,[d.item],1): return {"ok":false,"text":"Такой вещи у тебя сейчас нет. Можно помочь деньгами или вернуться к разговору позже."}
  elif action=="lend" and e.get("loan",{}).is_empty():
   var borrowed:Dictionary={}
   for item in game.stock:
    if item.id==d.item: borrowed=item; break
   if borrowed.is_empty(): return {"ok":false,"text":"Нужного инструмента сейчас нет. Я вернусь, если найдёшь."}
   e.loan=borrowed.duplicate(true)
   game.stock.erase(borrowed)
  helped=action!="trade"
 elif choice=="fund":
  if game.cash_box_coins()<int(d.cost): return {"ok":false,"text":"Сейчас не хватает монет. Не обещай того, чего не можешь дать."}
  game.coins-=int(d.cost)
  game.spending+=int(d.cost)
  t.residents[actor].wealth+=int(d.cost)
  helped=true
 if helped:
  e.helped=true
  if choice=="fund" or (action=="donate" and d.item in FOODS): family(t,actor).food+=6.0
  if d.item in ["cloth","axe"] and action in ["donate","lend"]: family(t,actor).shelter=minf(100,float(family(t,actor).shelter)+10)
  if d.item in ["heal","salve","tonic","antidote"] and action=="donate": t.residents[actor].health=mini(100,int(t.residents[actor].health)+8)
  game.change_personal_relation(actor,4.0)
  for f in d.rep: game.change_rep(f,int(d.rep[f]))
  if e.id=="charter": t.freedom_discount=mini(300,int(t.freedom_discount)+60)
  if e.id=="school": t.prosperity=minf(100,float(t.prosperity)+3)
  if e.id=="bridge": t.food_output+=2
  if e.id=="well": t.food+=25
  var effects:Dictionary=d.get("effects",{})
  t.food+=float(effects.get("food",0))
  t.food_output+=float(effects.get("food_output",0))
  t.housing+=int(effects.get("housing",0))
  t.prosperity=clampf(float(t.prosperity)+float(effects.get("prosperity",0)),0,100)
  t.residents[actor].wealth=maxi(0,int(t.residents[actor].wealth)+int(effects.get("family_wealth",0)))
  family(t,actor).shelter=clampf(float(family(t,actor).shelter)+float(effects.get("shelter",0)),0,100)
 if choice=="decline":
  for faction in d.get("other_rep",{}): game.change_rep(faction,int(d.other_rep[faction]))
  var reward=int(d.get("other_reward",0))
  if reward>0: game.coins+=reward; game.income+=reward
 if choice=="decline" and e.id=="charter" and int(e.step)==1:
  t.freedom_discount=mini(400,int(t.freedom_discount)+120)
  t.residents[actor].wealth=maxi(0,int(t.residents[actor].wealth)-100)
  game.change_rep("town",-24); game.change_rep("noble",10)
  game.change_personal_relation(actor,-18)
 if choice=="decline" and e.id=="runaway": game.change_rep("guard",12); game.change_rep("noble",12); game.change_rep("shadow",-18); game.change_rep("town",-10)
 if e.id=="midwife" and int(e.step)==1:
  var mothers:Array=family(t,actor).members.filter(func(i): return t.residents[int(i)].gender=="f" and t.residents[int(i)].alive and t.residents[int(i)].age>=18 and t.residents[int(i)].age<=45)
  if not mothers.is_empty():
   var r=random(t); var baby=birth(t,r,game.day,int(mothers[0])); remember_rng(t,r)
   t.residents[baby].health=95 if helped else 55
 e.choices.append({"day":game.day,"choice":choice,"person":actor})
 var step=int(e.step)
 var text="Спасибо. Я запомню, что ты помог." if helped else "Понимаю. У тебя тоже своя жизнь. Попробуем найти другой выход."
 if step>=2:
  e.state="finished"
  e.outcome="помощь и примирение" if e.helped else "без вмешательства лавочника"
  text="Спасибо, что выслушал. Ещё увидимся."
  if not e.get("loan",{}).is_empty():
   var returned:Dictionary=e.loan
   returned.location="counter"
   returned.erase("physics_x"); returned.erase("physics_y")
   game.stock.append(returned)
   e.loan={}
   text="Вот твой инструмент. Спасибо, что доверил. Без него дело бы не вышло."
 else:
  e.step=step+1
  var r=random(t)
  e.due=game.day+r.randi_range(int(d.get("delay",[2,5])[0]),int(d.get("delay",[2,5])[1]))
  remember_rng(t,r)
 e.last_words=text
 log_event(t,game.day,"%s · %s · %s" % [d.title,t.residents[actor].name,choice],"story",actor)
 game.record("%s: %s" % [t.residents[actor].name,text])
 game.served+=1
 game.visitor={}
 return {"ok":true,"text":text,"trade":(choice=="help" and action=="trade") or (choice=="decline" and e.id in ["crossbow","sisters"]),"actor":actor,"item":d.item,"seller":d.get("trade_side","")=="seller" or e.id=="sisters","story_link":e.id if choice=="help" and action=="trade" else ""}

static func completed_trade(game,id: String):
 if id.is_empty(): return
 var e=entry_for(game.town,id,false)
 if e.is_empty(): return
 var d=story_definition(e)
 if game.visitor.get("item",{}).get("id","")!=d.item: return
 if not e.has("fulfilled"): e.fulfilled=[]
 if int(e.step) in e.fulfilled: return
 e.fulfilled.append(int(e.step))
 e.helped=true
 for faction in d.rep: game.change_rep(faction,int(d.rep[faction]))
 log_event(game.town,game.day,d.title+": договор исполнен настоящей сделкой.","story",int(game.visitor.person))

static func decide_major(game,e: Dictionary,choice: String) -> Dictionary:
 var t:Dictionary=game.town
 var kind:String=event_definition(e).id
 if not e.choice.is_empty(): return {"ok":false,"text":"Дело уже решено."}
 var aid=choice in ["aid","crown","militia"]
 var definition=event_definition(e)
 var goods:Array=definition.get("aid_items",["bread","stew","soup","cloth","heal","candles","cheese"])
 if choice=="crown": goods=["dagger","crossbow","axe"]
 if choice=="militia": goods=["dagger","crossbow","axe","bread","stew","cloth"]
 if aid and not take_goods(game,goods,int(definition.get("aid_count",2))): return {"ok":false,"text":"Нужных припасов пока не хватает. Я могу зайти позже."}
 if choice=="fund":
  var cost=int(definition.get("aid_cost",35))
  if game.cash_box_coins()<cost: return {"ok":false,"text":"Сейчас не хватает монет. Давай вернёмся к этому позже."}
  game.coins-=cost; game.spending+=cost
  aid=true
 e.choice=choice
 var actor=int(e.actor)
 if aid:
  e.severity=maxf(.10,float(e.severity)-.25)
  game.change_personal_relation(actor,8)
  if definition.has("effects"):
   var r=random(t)
   apply_effects(t,r,game.day,definition.get("fund_effects" if choice=="fund" else "aid_effects",{}),1.0,actor)
   remember_rng(t,r)
   var reputation:Dictionary=definition.get("fund_rep" if choice=="fund" else "aid_rep",{})
   for faction in reputation: game.change_rep(faction,int(reputation[faction]))
  else:
   t.food+=30
   t.residents[actor].wealth+=15
   game.change_rep("town",12)
   game.change_rep("church",6)
 if not t.has("policies"): t.policies={}
 t.policies[kind]={"choice":choice,"day":game.day}
 if kind=="civil_war":
  t.civil_side=choice
  if choice=="crown":
   for f in {"noble":32,"guard":24,"town":-22,"shadow":-28,"guild":-10}: game.change_rep(f,int({"noble":32,"guard":24,"town":-22,"shadow":-28,"guild":-10}[f]))
  elif choice=="militia":
   for f in {"town":30,"guild":20,"shadow":24,"noble":-38,"guard":-24}: game.change_rep(f,int({"town":30,"guild":20,"shadow":24,"noble":-38,"guard":-24}[f]))
  else:
   game.change_rep("noble",-8); game.change_rep("shadow",-8)
  for p in t.residents:
   if not p.alive: continue
   var allied=p.faction in (["noble","guard"] if choice=="crown" else ["town","guild","shadow"])
   if choice in ["crown","militia"]: game.change_personal_relation(int(p.index),8 if allied else -12)
 if kind=="refugees" or kind=="migration" or kind=="housing":
  if aid:
   var r=random(t)
   if kind!="housing": immigrate(t,r,game.day,r.randi_range(4,9))
   remember_rng(t,r)
   t.housing+=8
 if kind=="amnesty" and aid: t.freedom_discount=mini(400,int(t.freedom_discount)+100)
 if kind in ["fire","inferno"] and aid: t.ruin=maxf(0,float(t.ruin)-.15)
 if kind=="tax" and aid: game.change_rep("noble",-18); game.change_rep("guild",14)
 var text="Спасибо. Соседям передам, что лавка помогла. Нам ещё жить рядом." if aid else "Хорошо. Значит, будем рассчитывать на других. Береги лавку."
 log_event(t,game.day,"%s: %s. Сторона города: %s." % [event_definition(e).title,choice,t.civil_side],"decision",actor)
 game.record(text)
 game.served+=1; game.visitor={}
 return {"ok":true,"text":text}

static func trade(t: Dictionary,index: int,item: Dictionary,amount: int,seller: bool,day: int):
 if t.is_empty(): return
 var p:Dictionary=t.residents[index]
 var before=int(p.wealth)
 p.wealth=maxi(0,before+(amount if seller else -amount))
 if seller:
  for old in p.inventory.duplicate():
   if str(old.uid)==str(item.uid): p.inventory.erase(old); break
 else:
  var owned=item.duplicate(true)
  owned.owner=index
  p.inventory.append(owned)
  if item.id in FOODS:
   family(t,index).food+=8 if not item.fake else 3
  elif item.id in ["axe","scales","crossbow"]:
   p.daily_income=mini(25,int(p.daily_income)+(2 if item.condition>=70 else 1))
  elif item.id in ["heal","salve","tonic","antidote"]:
   p.health=mini(100,int(p.health)+(8 if not item.fake else 0))
  elif item.id=="cloth": family(t,index).shelter=minf(100,float(family(t,index).shelter)+6)
 p.wellbeing=clampf(float(p.health)*.45+minf(35,float(p.wealth)*.12)+minf(20,float(family(t,index).food)),0,100)
 p.transactions.append({"day":day,"item":item.id,"uid":item.uid,"amount":amount,"sold":seller,"before":before,"after":p.wealth})
 if p.transactions.size()>30: p.transactions.pop_front()
 t.trade_count+=1
 t.prosperity=minf(100,float(t.prosperity)+(.12 if not seller and item.id in FOODS else .035))
 log_event(t,day,"%s: %s %s за %d; деньги %d → %d, благополучие %.1f." % [p.name,"продал" if seller else "купил",C.definition(item.id).name,amount,before,p.wealth,p.wellbeing],"trade",index)

static func personal_news(t: Dictionary,index: int,day: int) -> String:
 var f=family(t,index)
 for i in range(t.history.size()-1,-1,-1):
  var event:Dictionary=t.history[i]
  if int(event.day)<day-5: break
  if int(event.person)<0 or not int(event.person) in f.members: continue
  if event.kind=="death":
   var dead:Dictionary=t.residents[int(event.person)]
   return "У нас горе. "+dead.name+(" умерла." if dead.gender=="f" else " умер.")+" Дома всё ещё стоит чашка на прежнем месте. "
  if event.kind=="birth":
   var babies:Array=f.members.filter(func(n): return int(t.residents[int(n)].age)==0 and day-int(t.residents[int(n)].birth_day)<=5)
   if not babies.is_empty():
    var baby:Dictionary=t.residents[int(babies.back())]
    return ("У нас родилась " if baby.gender=="f" else "У нас родился ")+baby.first_name+". Ночью никто не спит, зато все улыбаются. "
 if int(t.residents[index].pregnant_until)>day: return "Скоро в семье прибавление. Надо понемногу готовить дом. "
 if float(f.shelter)<45: return "Крыша над нашим двором едва держится. По ночам прислушиваемся, не начался ли дождь. "
 return ""

static func kill(t: Dictionary,index: int,day: int,cause: String):
 var p:Dictionary=t.residents[index]
 if not p.alive: return
 p.alive=false; p.health=0; p.death_day=day; p.death_cause=cause
 t.deaths+=1
 if int(p.spouse)>=0:
  var spouse:Dictionary=t.residents[int(p.spouse)]
  spouse.marital="вдовство"; spouse.spouse=-1
 p.spouse=-1
 var heirs:Array=family(t,index).members.filter(func(i): return t.residents[i].alive and i!=index)
 if not heirs.is_empty():
  var heir:Dictionary=t.residents[int(heirs[0])]
  heir.wealth+=int(p.wealth)
  heir.inventory.append_array(p.inventory)
 p.wealth=0; p.inventory=[]
 log_event(t,day,"%s умер: %s. Семья %s." % [p.name,cause,family(t,index).name],"death",index)

static func birth(t: Dictionary,r: RandomNumberGenerator,day: int,mother_index: int) -> int:
 var mother:Dictionary=t.residents[mother_index]
 var n=t.residents.size()
 var p=make_person(r,n,"f" if r.randf()<.5 else "m",0,day)
 p.family=mother.family; p.parents=[mother_index]
 if int(mother.spouse)>=0: p.parents.append(int(mother.spouse))
 p.wealth=0; p.daily_income=0; p.health=85
 t.residents.append(p)
 family(t,mother_index).members.append(n)
 set_family_name(t,p)
 Portraits.assign_one(t,p)
 for parent in p.parents: t.residents[int(parent)].children.append(n)
 mother.pregnant_until=0
 t.births+=1
 log_event(t,day,"В семье %s родился ребёнок: %s." % [family(t,mother_index).name,p.name],"birth",mother_index)
 return n

static func immigrate(t: Dictionary,r: RandomNumberGenerator,day: int,count: int):
 var f={"id":t.families.size(),"surname":SURNAMES[r.randi_range(0,SURNAMES.size()-1)],"name":"","members":[],"food":float(count*4),"home":"новый двор за рекой %d" % t.families.size(),"shelter":65.0,"pregnancy":0}
 f.name=f.surname+"ы"
 t.families.append(f)
 for i in range(count):
  var n=t.residents.size()
  var p=make_person(r,n,"m" if i%2==0 else "f",r.randi_range(22,45) if i<2 else r.randi_range(2,15),day)
  p.family=f.id
  t.residents.append(p); f.members.append(n); set_family_name(t,p)
  Portraits.assign_one(t,p)
  if i>=2:
   p.parents=f.members.slice(0,2)
   for parent in p.parents: t.residents[parent].children.append(n)
 if count>=2:
  var a:Dictionary=t.residents[int(f.members[0])]; var b:Dictionary=t.residents[int(f.members[1])]
  a.spouse=b.index; b.spouse=a.index; a.marital="в браке"; b.marital="в браке"
 t.immigrants+=count
 log_event(t,day,"Приехала семья %s, %d человек. Жильё и еда понадобятся всем." % [f.name,count],"migration",int(f.members[0]))

static func force_event(t: Dictionary,id: String,day: int,severity: float=.75) -> bool:
 for n in range(Content.EVENTS.size()):
  if Content.EVENTS[n].id!=id: continue
  var r=random(t)
  var actor=cast(t,Content.EVENTS[n].role,r)
  remember_rng(t,r)
  if actor<0: return false
  t.events.append({"id":id+"" if not t.events.any(func(e): return e.id==id) else id+"_debug_%d" % t.sequence,"definition":n,"due":day,"duration":10,"severity":severity,"actor":actor,"state":"waiting","choice":"","until":0,"forced":true})
  return true
 return false

static func upgrade_content(t: Dictionary,day: int):
 if int(t.get("content_version",1))>=3: return
 var r=random(t)
 for n in range(30,Content.STORIES.size()):
  var d:Dictionary=Content.STORIES[n]
  if t.stories.any(func(e): return e.id==d.id) or r.randf()>.25: continue
  var a=cast(t,d.role,r)
  if a<0: break
  var b=cast(t,"common",r,a)
  if b<0: b=a
  var actors=[a,b,a]
  t.stories.append({"id":d.id,"definition":n,"actors":actors,"step":0,"due":day+r.randi_range(3,85),"state":"waiting","helped":false,"choices":[],"outcome":"","last_words":"","trade_uid":""})
  for actor in [a,b]: t.residents[actor].stories.append(d.id)
 for n in range(20,Content.EVENTS.size()):
  var d:Dictionary=Content.EVENTS[n]
  if t.events.any(func(e): return event_definition(e).id==d.id) or r.randf()>float(d.chance): continue
  var actor=cast(t,d.role,r)
  if actor<0: break
  t.events.append({"id":d.id,"definition":n,"due":day+r.randi_range(9,90),"duration":r.randi_range(5,15),"severity":r.randf_range(.35,1.0),"actor":actor,"state":"waiting","choice":"","until":0})
 t.content_version=3
 remember_rng(t,r)
 log_event(t,day,"Городские хроники дополнены: прежние семьи, решения и назначенные события сохранены.","generation")

static func apply_effects(t: Dictionary,r: RandomNumberGenerator,day: int,effects: Dictionary,strength: float,actor: int):
 t.food=maxf(0,float(t.food)+float(effects.get("food",0))*strength)
 t.food_output=maxf(0,float(t.food_output)+float(effects.get("food_output",0))*strength)
 t.housing=maxi(5,int(t.housing)+roundi(float(effects.get("housing",0))*strength))
 t.prosperity=clampf(float(t.prosperity)+float(effects.get("prosperity",0))*strength,0,100)
 t.freedom_discount=mini(500,int(t.freedom_discount)+roundi(float(effects.get("freedom_discount",0))*strength))
 var damage=float(effects.get("damage",0))*strength
 if damage>0: t.ruin=clampf(float(t.ruin)+damage*.3,0,1)
 for f in t.families:
  f.shelter=clampf(float(f.shelter)+float(effects.get("shelter",0))*strength,0,100)
  if damage>0 and r.randf()<damage:
   f.shelter=maxf(0,float(f.shelter)-damage*70)
   f.food=maxf(0,float(f.food)*(1-damage*.6))
   for index in f.members:
    var p:Dictionary=t.residents[int(index)]
    if p.alive and p.present and not p.inventory.is_empty(): p.inventory.pop_back()
   log_event(t,day,"Семья %s потеряла часть припасов и вещей; дом нуждается в ремонте." % f.name,"damage",int(f.members[0]))
 for p in living(t):
  p.wealth=maxi(0,roundi(float(p.wealth)*(1-float(effects.get("wealth_tax",0))*strength)))
  p.education=clampf(float(p.get("education",0))+float(effects.get("education",0))*strength,0,1)
  if effects.has("destroy_kind"):
   for item in p.inventory.duplicate():
    if C.definition(item.id).kind==effects.destroy_kind and r.randf()<strength*.6: p.inventory.erase(item)
  if p.gender=="f" and p.age>=18 and p.age<=42 and int(p.spouse)>=0 and int(p.pregnant_until)==0 and r.randf()<float(effects.get("pregnancies",0))*strength:
   p.pregnant_until=day+r.randi_range(5,14)
   log_event(t,day,"Семья %s ждёт ребёнка." % family(t,int(p.index)).name,"pregnancy",int(p.index))
 var departures=roundi(float(effects.get("departures",0))*strength)
 var adults=eligible(t)
 for n in range(mini(departures,adults.size())):
  var p:Dictionary=adults[r.randi_range(0,adults.size()-1)]
  adults.erase(p); p.present=false; p.absence_reason="городское событие"; t.departures+=1
  log_event(t,day,p.name+" покинул город. Родные ждут вестей.","departure",int(p.index))
 var returnees=roundi(float(effects.get("returnees",0))*strength)
 for p in t.residents:
  if returnees<=0: break
  if p.alive and not p.present:
   p.present=true; p.absence_reason=""; returnees-=1
   log_event(t,day,p.name+" вернулся домой.","return",int(p.index))
 var migrants=roundi(float(effects.get("migrants",0))*strength)
 if migrants>0: immigrate(t,r,day,migrants)
 if actor>=0 and effects.has("family_wealth"):
  t.residents[actor].wealth=maxi(0,int(t.residents[actor].wealth)+roundi(float(effects.family_wealth)*strength))

static func market_multiplier(t: Dictionary,item: Dictionary) -> float:
 var result=1.0
 var kind:String=C.definition(item.id).kind
 for e in t.get("events",[]):
  if e.state!="active": continue
  var market:Dictionary=event_definition(e).get("effects",{}).get("market",{})
  var multiplier=float(market.get(kind,market.get("*",1.0)))
  result*=1+(multiplier-1)*float(e.severity)
 return clampf(result,.5,3.5)

static func adjust_deliveries(t: Dictionary,orders: Array,day: int):
 for order in orders:
  # A new storm cannot send an already arrived, uncollected wagon away.
  if int(order.ready_day)<day: continue
  if not order.has("town_delays"): order.town_delays=[]
  for e in t.get("events",[]):
   if e.state!="active" or str(e.id) in order.town_delays: continue
   var delay=int(event_definition(e).get("effects",{}).get("delivery_delay",0))
   if delay==0: continue
   order.town_delays.append(str(e.id))
   order.ready_day=maxi(day,int(order.ready_day)+delay)

static func tick(t: Dictionary,day: int):
 if t.is_empty() or day<=int(t.last_day): return
 var r=random(t)
 for current in range(int(t.last_day)+1,day+1): tick_one(t,r,current)
 t.last_day=day
 remember_rng(t,r)

static func tick_one(t: Dictionary,r: RandomNumberGenerator,day: int):
 var active:Array=[]
 for e in t.events:
  if e.state=="waiting" and int(e.due)<=day:
   var requirements:Dictionary=event_definition(e).get("requires",{})
   var valid=(int(t.deaths)>=int(requirements.get("deaths",0)) and living(t).size()>=int(requirements.get("population",0)))
   if not valid and not e.get("forced",false):
    e.postponements=int(e.get("postponements",0))+1
    if int(e.postponements)>9: e.state="skipped"
    else: e.due=day+5
    continue
   e.state="active"; e.until=day+int(e.duration)
   var d=event_definition(e)
   apply_effects(t,r,day,d.get("effects",{}),float(e.severity),int(e.actor))
   log_event(t,day,d.title+": "+substitute(t,d.line,[e.actor,e.actor]),"world",int(e.actor))
   t.pending_message=substitute(t,d.line,[e.actor,e.actor])
   if d.id in ["fire","raid","inferno"]:
    t.ruin=minf(1,float(t.ruin)+float(e.severity)*.7)
    t.housing=maxi(5,int(t.housing)-roundi(float(e.severity)*45))
    for f in t.families:
     if r.randf()<float(e.severity)*.55:
      f.shelter=maxf(0,float(f.shelter)-float(e.severity)*75)
      f.food=float(f.food)*.5
      for member in f.members:
       var injured:Dictionary=t.residents[int(member)]
       if injured.alive and injured.present:
        injured.wealth=roundi(float(injured.wealth)*.8)
        if injured.inventory.size()>1: injured.inventory.pop_back()
      log_event(t,day,"Пострадал дом семьи %s: крыша, припасы и часть вещей утрачены." % f.name,"damage",int(f.members[0]))
   if d.id in ["migration","refugees"]: immigrate(t,r,day,r.randi_range(3,10))
   if d.id=="harvest": t.food+=400; t.food_output+=8
   if d.id=="babyboom":
    for p in t.residents:
     if p.gender=="f" and p.alive and p.present and p.age>=18 and p.age<=42 and p.spouse>=0 and r.randf()<.45:
      p.pregnant_until=day+r.randi_range(5,14)
      log_event(t,day,"Семья %s готовится к рождению ребёнка." % family(t,int(p.index)).name,"pregnancy",int(p.index))
   if d.id=="truce": t.food+=160; t.housing+=15; t.ruin=maxf(0,float(t.ruin)-.2)
  if e.state=="active" and day>=int(e.until):
   e.state="resolved"
   log_event(t,day,event_definition(e).title+": острые дни миновали, последствия остались.","world",int(e.actor))
  if e.state=="active": active.append(e)
 t.active=active.map(func(e): return event_definition(e).id)
 var food_multiplier=1.0
 var disease=0.0
 var violence=0.0
 var cold=0.0
 var prosperity=0.0
 var income_multiplier=1.0
 var health_change=0.0
 var education=0.0
 t.weather=""
 t.scene="normal"
 for e in active:
  var d=event_definition(e)
  var strength=float(e.severity)
  t.scene=d.scene
  var effects:Dictionary=d.get("effects",{})
  food_multiplier*=maxf(.1,1+float(effects.get("food_output_mult",0))*strength)
  income_multiplier*=maxf(.1,1+float(effects.get("income_mult",0))*strength)
  disease+=float(effects.get("illness",0))*strength
  violence+=float(effects.get("violence",0))*strength
  cold+=float(effects.get("cold",0))*strength
  prosperity+=float(effects.get("prosperity_daily",0))*strength
  health_change+=(float(effects.get("health_bonus",0))-float(effects.get("health_loss",0)))*strength
  education+=float(effects.get("education",0))*strength
  if effects.has("weather"): t.weather=effects.weather
  if d.id in ["drought","siege","blight","winter"]: food_multiplier*=1-strength*.75
  if d.id=="plague" or d.id=="blight": disease+=strength*(.055 if d.id=="plague" else .02)
  if d.id in ["civil_war","raid"]: violence+=strength*(.018 if d.id=="civil_war" else .06)
  if d.id=="inferno": violence+=strength*.40
  if d.id in ["fire","flood"]: violence+=strength*.008
  if d.id=="winter": cold+=strength
  if d.id in ["festival","harvest","migration"]: prosperity+=.8
 var people=living(t)
 if people.is_empty():
  t.ending="king_ghost"; t.scene="ghost"; return
 t.food+=float(t.food_output)*food_multiplier
 var overcrowded=maxf(0,float(people.size()-int(t.housing))/maxi(1,int(t.housing)))
 for p in people:
  p.age=maxi(0,int((day-int(p.birth_day))/360))
  p.health=clampf(float(p.health)+health_change,0,100)
  p.education=clampf(float(p.get("education",0))+education,0,1)
  var working=float(p.daily_income)*(float(p.health)/100.0)*clampf(income_multiplier,.1,3)
  if "siege" in t.active or "civil_war" in t.active: working*=.6
  p.wealth=mini(4000,int(p.wealth)+roundi(working))
  if p.age>=16 and posmod(day+int(p.index),7)==0 and p.inventory.size()<8:
   p.inventory.append(item_for(r,preferred_item(p),int(p.index),day*10+p.inventory.size()))
  var f=family(t,int(p.index))
  var need=.65 if p.age<12 else 1.0
  if float(f.food)<need and float(t.food)>=3:
   var payer:Dictionary=p
   if int(payer.wealth)<3:
    for relative in f.members:
     var candidate:Dictionary=t.residents[int(relative)]
     if candidate.alive and candidate.present and int(candidate.wealth)>=3: payer=candidate; break
   if int(payer.wealth)>=3:
    payer.wealth-=3; f.food+=3; t.food-=3
  if float(f.food)>=need:
   f.food-=need
   p.hunger_days=0
   p.health=mini(100,int(p.health)+1)
  else:
   p.hunger_days+=1
   p.health=maxi(0,int(p.health)-r.randi_range(2,5)-roundi(overcrowded*2))
  if cold>0 and float(f.shelter)<60: p.health=maxi(0,int(p.health)-2)
  if disease>0 and r.randf()<.35: p.health=maxi(0,int(p.health)-r.randi_range(2,6))
  var death_chance=disease*(1+overcrowded)+violence
  if p.age>65: death_chance+=.001
  if int(p.health)<=0 or r.randf()<death_chance:
   kill(t,int(p.index),day,"голод" if int(p.health)<=0 else ("лихорадка" if disease>violence else "насилие и разорение"))
   continue
  p.wellbeing=clampf(float(p.health)*.45+minf(35,float(p.wealth)*.12)+minf(20,float(f.food))-float(p.hunger_days)*3,0,100)
  if p.gender=="f" and int(p.pregnant_until)>0 and int(p.pregnant_until)<=day:
   birth(t,r,day,int(p.index))
  elif p.gender=="f" and p.age>=18 and p.age<=42 and int(p.spouse)>=0 and int(p.pregnant_until)==0 and p.health>65 and float(f.food)>3 and r.randf()<.0025:
   p.pregnant_until=day+r.randi_range(30,55)
   log_event(t,day,"Семья %s ждёт ребёнка." % f.name,"pregnancy",int(p.index))
 if r.randf()<clampf(.025+maxf(0,float(t.prosperity)-50)*.002+prosperity*.05-overcrowded*.02,0,.20) and disease==0 and violence==0:
  immigrate(t,r,day,r.randi_range(2,6))
 if float(t.prosperity)>65 and r.randf()<.08:
  t.housing+=3
  log_event(t,day,"На окраине поставили новые дома. Работы и жильцов становится больше.","construction")
 if overcrowded>.15 or t.food<5:
  if r.randf()<.10:
   var f:Dictionary=t.families[r.randi_range(0,t.families.size()-1)]
   var gone=0
   for index in f.members:
    var p:Dictionary=t.residents[int(index)]
    if p.alive and p.present: p.present=false; gone+=1
   if gone>0:
    t.departures+=gone
    log_event(t,day,"Семья %s покинула город: здесь не осталось еды или жилья." % f.name,"departure")
 t.prosperity=clampf(float(t.prosperity)+prosperity-overcrowded*.3-disease*4-violence*5,0,100)
 if "civil_war" in t.active or "raid" in t.active or "siege" in t.active: t.scene="war"
 if "plague" in t.active: t.scene="plague"
 if t.food<5: t.scene="famine"
 if float(t.ruin)>.35: t.scene="burned"
 if living(t).is_empty():
  t.ending="king_ghost"; t.scene="ghost"
  log_event(t,day,"В городе больше не осталось живых жителей. Лавочник — король города-призрака.","ending")
 elif living(t).size()>180 and t.food<10:
  t.ending="hungry_metropolis"

static func summary(t: Dictionary) -> String:
 return "Живут: %d · семей: %d · родились: %d · умерли: %d · приехали: %d · уехали: %d\nЕда: %.1f · производство: %.1f/день · жильё: %d · благополучие: %.1f\nУлица: %s · сторона: %s · исход: %s" % [living(t).size(),t.families.size(),int(t.births),int(t.deaths),int(t.immigrants),int(t.departures),float(t.food),float(t.food_output),int(t.housing),float(t.prosperity),t.scene,t.civil_side,t.ending]
