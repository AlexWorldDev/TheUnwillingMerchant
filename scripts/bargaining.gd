extends RefCounted
## Percentages are concessions from the client's immutable first quote.
const CLASSES={
 "poor":{"name":"Нуждающийся","sell":[.25,.55],"buy":[.00,.08],"purse":[25,75]},
 "common":{"name":"Обычный горожанин","sell":[.12,.30],"buy":[.05,.18],"purse":[50,180]},
 "artisan":{"name":"Ремесленник","sell":[.05,.15],"buy":[.05,.15],"purse":[75,240]},
 "guard":{"name":"Солдат или стражник","sell":[.10,.25],"buy":[.08,.22],"purse":[65,220]},
 "wealthy":{"name":"Зажиточный клиент","sell":[.02,.10],"buy":[.03,.12],"purse":[200,700]},
 "broker":{"name":"Опытный посредник","sell":[.03,.15],"buy":[.02,.10],"purse":[100,400]}
}
# Temperament is fixed per citizen; neither church membership nor wealth alone
# implies expertise in every kind of goods.
const PROFILES={
 "marfa":{"class":"poor","temper":.82,"expert":["Ткани"]},
 "oswald":{"class":"guard","temper":.42,"expert":["Оружие"]},
 "severin":{"class":"wealthy","temper":.45,"expert":["Реликвии","Серебряная утварь"]},
 "fox":{"class":"broker","temper":.18,"expert":["Редкости","Украшения"]},
 "greta":{"class":"artisan","temper":.12,"expert":["Инструменты","Ткани"]},
 "ratmir":{"class":"guard","temper":.32,"expert":["Оружие"]},
 "agata":{"class":"common","temper":.65,"expert":["Еда"]},
 "teodor":{"class":"wealthy","temper":.12,"expert":["Украшения","Серебряная утварь"]},
 "matvey":{"class":"poor","temper":.65,"expert":["Зелья","Книги"]},
 "boris":{"class":"broker","temper":.25,"expert":["Инструменты","Редкости"]},
 "sava":{"class":"artisan","temper":.25,"expert":["Оружие","Инструменты"]},
 "miroslava":{"class":"guard","temper":.65,"expert":["Оружие"]},
 "yakov":{"class":"common","temper":.40,"expert":["Еда"]},
 "eleonora":{"class":"wealthy","temper":.65,"expert":["Украшения","Ткани"]},
 "agniya":{"class":"common","temper":.80,"expert":["Еда","Утварь"]},
 "demyan":{"class":"broker","temper":.70,"expert":["Утварь"]},
 "ulyana":{"class":"artisan","temper":.70,"expert":["Ткани"]},
 "konrad":{"class":"guard","temper":.18,"expert":["Оружие","Инструменты"]}
}
const RELATION_POINTS=.08
const EXPERT_POINTS=.04

static func profile(id: String) -> Dictionary:
 return PROFILES.get(id,{"class":"common","temper":.5,"expert":[]})

static func visit(rng: RandomNumberGenerator,id: String,seller: bool) -> Dictionary:
 var person=profile(id)
 var group: Dictionary=CLASSES[person["class"]]
 var urgent=rng.randf()<(.35 if person["class"]=="poor" else .16)
 return {"class":person["class"],"urgent":urgent,"urgency_points":rng.randf_range(.05,.15) if urgent else 0.0,
  "budget":rng.randi_range(group.purse[0],group.purse[1]) if not seller else -1,"spent":0}

static func roll(rng: RandomNumberGenerator,id: String,kind: String,seller: bool,context: Dictionary) -> Dictionary:
 var person=profile(id)
 var group: Dictionary=CLASSES[person["class"]]
 var bounds: Array=group.sell if seller else group.buy
 var position=clampf(float(person.temper)+rng.randf_range(-.30,.30),0,1)
 var base=lerpf(bounds[0],bounds[1],position)
 var expert=EXPERT_POINTS if kind in person.expert else 0.0
 return {"class":person["class"],"class_name":group.name,"range_min":bounds[0],"range_max":bounds[1],
  "temperament":person.temper,"roll_position":position,"base":base,"expert_points":expert,
  "urgency_points":float(context.get("urgency_points",0)),"urgent":bool(context.get("urgent",false)),"kind":kind}

static func concession(quote: Dictionary,relation: float,seller: bool) -> float:
 return clampf(float(quote.base)+float(quote.urgency_points)-float(quote.expert_points)-float(quote.get("distrust_points",0))+clampf(relation,-100,100)*RELATION_POINTS/100.0,0,.85 if seller else .65)

static func limit(initial: int,quote: Dictionary,relation: float,seller: bool,budget: int=-1) -> int:
 var fraction=concession(quote,relation,seller)
 # Round towards the first quote: whole coins must not exceed willingness.
 var result=maxi(1,ceili(initial*(1-fraction)) if seller else floori(initial*(1+fraction)))
 return mini(result,maxi(0,budget)) if not seller and budget>=0 else result

static func restore_numbers(quote: Dictionary):
 for key in ["range_min","range_max","temperament","roll_position","base","expert_points","urgency_points","random_rate","faction_factor","effective_rate","distrust_points"]:
  if quote.has(key):
   quote[key]=float(quote[key])
