extends RefCounted
## Item definitions are deliberately separate from the trading rules and UI.

const ITEMS = [
 {"id":"chalice", "name":"Кубок паломника", "kind":"Серебряная утварь", "value":86, "sprite":0, "material":"Серебро, медь или тонкое серебрение", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Трещина у ножки уменьшает цену на треть."},
 {"id":"dagger", "name":"Кинжал путника", "kind":"Оружие", "value":64, "sprite":1, "material":"Стальной клинок с костяной рукоятью", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Зазубрины и люфт гарды выдают износ."},
 {"id":"bottle", "name":"Настой зверобоя", "kind":"Зелья", "value":38, "sprite":2, "material":"Настоящий настой янтарный, без мутного осадка", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Разбавленный настой почти бесполезен."},
 {"id":"relic", "name":"Реликварий", "kind":"Реликвии", "value":112, "sprite":3, "material":"Латунь с позолотой; золото заметно тяжелее", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Пустое вместилище ценится лишь как работа мастера."},
 {"id":"ring", "name":"Перстень с гранатом", "kind":"Украшения", "value":78, "sprite":4, "material":"Золотой ободок или позолоченная медь", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Вместо граната могут вставить цветное стекло."},
 {"id":"axe", "name":"Топор дровосека", "kind":"Инструменты", "value":42, "sprite":5, "material":"Железная голова на ясеневом древке", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Трещина в древке делает топор опасным."},
 {"id":"book", "name":"Травник лекаря", "kind":"Книги", "value":96, "sprite":6, "material":"Кожа, пергамент и железные застёжки", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Вырванные страницы резко снижают ценность."},
 {"id":"scales", "name":"Весы менялы", "kind":"Инструменты", "value":70, "sprite":7, "material":"Латунное коромысло и медные чаши", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Подпиленное коромысло обманывает покупателя."},
 {"id":"cloth", "name":"Сукно красильщика", "kind":"Ткани", "value":52, "sprite":8, "material":"Шерсть должна быть плотной, без грубого льна", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Моль и выцветшая краска снижают цену."},
 {"id":"lantern", "name":"Дорожный фонарь", "kind":"Утварь", "value":46, "sprite":9, "material":"Кованое железо, роговые окошки", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Треснувший рожок пропускает ветер."},
 {"id":"crossbow", "name":"Арбалет охотника", "kind":"Оружие", "value":104, "sprite":10, "material":"Тисовое ложе, стальной лук, жильная тетива", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Уставшая тетива требует замены."},
 {"id":"coins", "name":"Старинные монеты", "kind":"Редкости", "value":90, "sprite":11, "material":"Серебряный сплав; свинец мягче и тяжелее", "mark":"Ромб — обычная работа для простого люда; корона — заказ для знати и государя, +100 монет.", "flaw":"Обрезанный край уменьшает вес и стоимость."}
]
const PEOPLE = preload("res://scripts/citizens.gd").PEOPLE
const FACTIONS = {"town":"Горожане", "noble":"Знать", "church":"Церковь", "shadow":"Подполье", "guild":"Гильдия", "guard":"Стража"}
const ROYAL_BONUS = 100
const ROYAL_CHANCE = 0.10
const TRADE_REFERENCES = {
 "chalice":"этот кубок","dagger":"этот кинжал","bottle":"этот настой","relic":"этот реликварий",
 "ring":"этот перстень","axe":"этот топор","book":"этот травник","scales":"эти весы",
 "cloth":"это сукно","lantern":"этот фонарь","crossbow":"этот арбалет","coins":"эти монеты",
 "heal":"этот настой","salve":"эту мазь","sleep":"эти капли","perfume":"эту воду",
 "tonic":"этот бальзам","ink":"эти чернила","antidote":"это противоядие","candles":"эти свечи",
 "bread":"этот хлеб","stew":"эту похлёбку","soup":"эту юшку","pie":"эти пироги",
 "pickles":"эти соленья","roast":"эти коренья","cheese":"этот сыр","mead":"этот сбитень"
}
const PRODUCTS = [
 {"id":"heal","name":"Заживляющий настой","kind":"Зелья","value":26,"sprite":0},
 {"id":"salve","name":"Мазь костоправа","kind":"Зелья","value":24,"sprite":1},
 {"id":"sleep","name":"Сонные капли","kind":"Зелья","value":36,"sprite":2},
 {"id":"perfume","name":"Цветочная вода","kind":"Зелья","value":48,"sprite":3},
 {"id":"tonic","name":"Согревающий бальзам","kind":"Зелья","value":34,"sprite":4},
 {"id":"ink","name":"Чернила писаря","kind":"Утварь","value":28,"sprite":5},
 {"id":"antidote","name":"Противоядие","kind":"Зелья","value":46,"sprite":6},
 {"id":"candles","name":"Восковые свечи","kind":"Утварь","value":22,"sprite":7},
 {"id":"bread","name":"Деревенский хлеб","kind":"Еда","value":14,"sprite":8},
 {"id":"stew","name":"Горшочек похлёбки","kind":"Еда","value":16,"sprite":9},
 {"id":"soup","name":"Грибная юшка","kind":"Еда","value":24,"sprite":10},
 {"id":"pie","name":"Медовые пироги","kind":"Еда","value":32,"sprite":11},
 {"id":"pickles","name":"Пряные соленья","kind":"Еда","value":26,"sprite":12},
 {"id":"roast","name":"Печёные коренья","kind":"Еда","value":23,"sprite":13},
 {"id":"cheese","name":"Домашний сыр","kind":"Еда","value":34,"sprite":14},
 {"id":"mead","name":"Пряный медовый сбитень","kind":"Еда","value":38,"sprite":15}
]

static func all_items() -> Array:
 var entries: Array = ITEMS.duplicate(true)
 for entry in PRODUCTS:
  entries.append(definition(entry.id))
 return entries

static func definition(id: String) -> Dictionary:
 for item in ITEMS:
  if item.id == id:
   return item
 for item in PRODUCTS:
  if item.id == id:
   var entry: Dictionary = item.duplicate(true)
   entry.sheet = "products"
   entry.material = "Изготовлено из проверенного сырья. Качество зависит от состава."
   entry.mark = "Метка «Сорочий двор» — товар собственного производства."
   entry.flaw = "Повреждённая тара или плохая сохранность снижают цену."
   return entry
 return ITEMS[0]

static func true_value(item: Dictionary) -> int:
 var base: int = definition(item.id).value
 var authenticity: float = 0.34 if item.fake else 1.0
 var condition: float = float(item.condition)/100.0
 return maxi(5, roundi(base * authenticity * condition))+mark_bonus(item)

static func mark_bonus(item: Dictionary) -> int:
 return ROYAL_BONUS if item.get("royal",false) else 0

static func ensure_mark(item: Dictionary):
 if not item.has("royal"):
  # Preserve hidden provenance; assign visible class independently of it.
  # A stable UID hash keeps every copy of an old item consistent.
  item.royal=posmod((str(item.get("uid",""))+":noble-order").hash(),100)<10

static func price_breakdown(item: Dictionary) -> Dictionary:
 var base: int=definition(item.id).value
 var material_base=base*(0.34 if item.fake else 1.0)
 var losses: Array=[]
 for i in range(3):
  var percent: int=[28,14,20][i]
  losses.append(material_base*percent/100.0 if defect_mask(item)&(1<<i) else 0.0)
 var condition_raw=material_base*float(item.condition)/100.0
 var bonus=mark_bonus(item)
 return {"base":base,"material_base":material_base,"authenticity_loss":base-material_base,"losses":losses,"condition_raw":condition_raw,"royal_bonus":bonus,"raw":condition_raw+bonus,"value":true_value(item),"floor":roundi(condition_raw)<5}

static func guide_variants(id: String, fake: bool=false, royal: bool=false) -> Array:
 var masks: Array=[0,1,2,3,4,5,6,7]
 masks.sort_custom(func(a,b):
  var va=true_value({"id":id,"fake":fake,"royal":royal,"condition":condition_for(a)})
  var vb=true_value({"id":id,"fake":fake,"royal":royal,"condition":condition_for(b)})
  return va>vb if va!=vb else condition_for(a)>condition_for(b))
 return masks

static func create_item(rng: RandomNumberGenerator, forced_id: String = "") -> Dictionary:
 var entry: Dictionary = ITEMS[rng.randi_range(0, ITEMS.size()-1)] if forced_id.is_empty() else definition(forced_id)
 var bits: int = rng.randi_range(0,7)
 return {"id":entry.id, "uid":str(rng.randi()), "condition":condition_for(bits),"defects":bits,"fake":rng.randf()<0.22,"stolen":rng.randf()<0.24,"royal":rng.randf()<ROYAL_CHANCE,"known":[],"paid":0}

static func condition_for(bits: int) -> int:
 return 100-(28 if bits&1 else 0)-(14 if bits&2 else 0)-(20 if bits&4 else 0)

static func defect_mask(item: Dictionary) -> int:
 if item.has("defects"):
  return int(item.defects)
 var condition: int = int(item.get("condition",100))
 return (1 if condition<65 else 0)|(2 if condition<90 else 0)|(4 if condition<45 else 0)

static func visual_profile(id: String) -> Dictionary:
 var entry: Dictionary = definition(id)
 var anchors = {
  "chalice":[0.50,0.42,0.51,0.67],"dagger":[0.45,0.57,0.57,0.41],"bottle":[0.52,0.59,0.53,0.77],
  "relic":[0.52,0.54,0.54,0.79],"ring":[0.48,0.46,0.68,0.69],"axe":[0.58,0.37,0.48,0.57],
  "book":[0.53,0.51,0.55,0.75],"scales":[0.52,0.51,0.52,0.81],"cloth":[0.51,0.52,0.60,0.72],
  "lantern":[0.51,0.56,0.50,0.78],"crossbow":[0.51,0.55,0.63,0.44],"coins":[0.52,0.52,0.49,0.44]}
 var p: Array = anchors.get(id,[0.5,0.56,0.5,0.76])
 var edible: bool = entry.kind=="Еда"
 var cloth: bool = id in ["cloth","book"]
 var potion: bool = entry.kind=="Зелья" or id=="bottle"
 return {"anchor":Vector2(p[0],p[1]),"mark":Vector2(p[2],p[3]),"scale":0.65 if id=="ring" else 1.0,
  "stain":Color(0.26,0.34,0.15,0.78) if edible or cloth else Color(0.35,0.17,0.07,0.72),
  "counterfeit":Color(0.58,0.58,0.37,0.75) if potion else (Color(0.44,0.34,0.18,0.8) if edible or cloth else Color(0.65,0.32,0.13,0.85)),
  "labels":["Трещины / сколы","Царапины / потёртости","Ржавчина / пятна"] if not edible else ["Треснувшая тара / разлом","Засохшая поверхность","Плесень / тёмные пятна"]}
