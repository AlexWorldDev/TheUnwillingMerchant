extends RefCounted
## Data for the three trades, workshop furniture, and merchant contracts.
const MATERIALS = {
 "herb":{"name":"Лечебные травы","price":4}, "flower":{"name":"Душистые цветы","price":5},
 "root":{"name":"Коренья","price":3}, "mushroom":{"name":"Грибы","price":4},
 "vegetable":{"name":"Овощи","price":3}, "grain":{"name":"Мука","price":3},
 "honey":{"name":"Мёд","price":5}, "oil":{"name":"Масло","price":4},
 "milk":{"name":"Молоко","price":4}, "wax":{"name":"Воск","price":3},
 "salt":{"name":"Соль","price":2}, "bottle":{"name":"Пустые склянки","price":2},
 "seed_herb":{"name":"Семена трав","price":3}, "seed_flower":{"name":"Семена цветов","price":4},
 "seed_root":{"name":"Семена кореньев","price":2}, "seed_vegetable":{"name":"Семена овощей","price":2},
 "seed_mushroom":{"name":"Грибница","price":4}, "seed_mint":{"name":"Семена мяты","price":3}
}
const STARTER = {"herb":6,"flower":3,"root":5,"mushroom":3,"vegetable":4,"grain":7,"honey":3,"oil":4,"milk":3,"wax":4,"salt":5,"bottle":6,"seed_herb":2,"seed_flower":1,"seed_root":2,"seed_vegetable":2,"seed_mushroom":1,"seed_mint":1}
const RECIPES = [
 {"id":"heal","name":"Заживляющий настой","station":"alchemy","level":0,"inputs":{"herb":2,"bottle":1},"output":"heal","days":1,"qty":2},
 {"id":"salve","name":"Мазь костоправа","station":"alchemy","level":0,"inputs":{"herb":1,"oil":1,"wax":1},"output":"salve","days":1,"qty":2},
 {"id":"sleep","name":"Сонные капли","station":"alchemy","level":1,"inputs":{"flower":2,"mushroom":1,"bottle":1},"output":"sleep","days":1,"qty":2},
 {"id":"perfume","name":"Цветочная вода","station":"alchemy","level":1,"inputs":{"flower":3,"oil":1,"bottle":1},"output":"perfume","days":2,"qty":2},
 {"id":"tonic","name":"Согревающий бальзам","station":"alchemy","level":1,"inputs":{"root":2,"honey":1,"bottle":1},"output":"tonic","days":1,"qty":2},
 {"id":"ink","name":"Чернила писаря","station":"alchemy","level":1,"inputs":{"mushroom":2,"oil":1,"bottle":1},"output":"ink","days":1,"qty":2},
 {"id":"antidote","name":"Противоядие","station":"alchemy","level":2,"inputs":{"herb":2,"root":2,"bottle":1},"output":"antidote","days":2,"qty":3},
 {"id":"candles","name":"Восковые свечи","station":"alchemy","level":2,"inputs":{"wax":3,"oil":1},"output":"candles","days":1,"qty":3},
 {"id":"bread","name":"Деревенский хлеб","station":"kitchen","level":0,"inputs":{"grain":2,"salt":1},"output":"bread","days":1,"qty":3},
 {"id":"stew","name":"Горшочек похлёбки","station":"kitchen","level":0,"inputs":{"vegetable":2,"salt":1},"output":"stew","days":1,"qty":3},
 {"id":"soup","name":"Грибная юшка","station":"kitchen","level":1,"inputs":{"mushroom":2,"milk":1,"salt":1},"output":"soup","days":1,"qty":3},
 {"id":"pie","name":"Медовые пироги","station":"kitchen","level":1,"inputs":{"grain":2,"honey":2,"milk":1},"output":"pie","days":1,"qty":3},
 {"id":"pickles","name":"Пряные соленья","station":"kitchen","level":1,"inputs":{"vegetable":2,"herb":1,"salt":2},"output":"pickles","days":2,"qty":3},
 {"id":"roast","name":"Печёные коренья","station":"kitchen","level":1,"inputs":{"root":3,"oil":1,"salt":1},"output":"roast","days":1,"qty":3},
 {"id":"cheese","name":"Домашний сыр","station":"kitchen","level":2,"inputs":{"milk":3,"salt":1},"output":"cheese","days":2,"qty":3},
 {"id":"mead","name":"Пряный медовый сбитень","station":"kitchen","level":2,"inputs":{"honey":2,"herb":1,"root":1,"bottle":1},"output":"mead","days":2,"qty":3}
]
const CROPS = [
 {"id":"herb","name":"Зверобой","seed":"seed_herb","output":"herb","days":2,"yield":5},
 {"id":"flower","name":"Лаванда","seed":"seed_flower","output":"flower","days":3,"yield":5},
 {"id":"root","name":"Репа","seed":"seed_root","output":"root","days":2,"yield":6},
 {"id":"vegetable","name":"Лук и зелень","seed":"seed_vegetable","output":"vegetable","days":2,"yield":6},
 {"id":"mushroom","name":"Вёшенки","seed":"seed_mushroom","output":"mushroom","days":3,"yield":5},
 {"id":"mint","name":"Мята","seed":"seed_mint","output":"herb","days":1,"yield":3}
]
const UPGRADES = [
 {"id":"shelves","name":"Дубовые полки","cost":70,"max":3,"appeal":2,"description":"Добротные дубовые полки и убранство привлекают покупателей."},
 {"id":"sign","name":"Резная вывеска","cost":65,"max":2,"appeal":4,"description":"Лавку замечают с улицы. Каждый уровень повышает привлекательность на 4."},
 {"id":"rug","name":"Тканый ковёр","cost":85,"max":2,"appeal":3,"description":"Уют и чистота: +3 к привлекательности за уровень."},
 {"id":"lights","name":"Свечи и светильники","cost":55,"max":2,"appeal":3,"description":"Тёплый свет: +3 к привлекательности за уровень."},
 {"id":"alchemy","name":"Стол алхимика","cost":95,"max":2,"appeal":0,"description":"Новые рецепты и дополнительное место для варки. Всего 8 рецептов алхимии."},
 {"id":"kitchen","name":"Кухонный очаг","cost":90,"max":2,"appeal":0,"description":"Новые блюда и дополнительное место у огня. Всего 8 рецептов готовки."},
 {"id":"planters","name":"Стеллаж для горшков","cost":45,"max":3,"appeal":1,"description":"Два дополнительных горшка за уровень и немного зелёного уюта."},
 {"id":"supplies","name":"Торговое место у ворот","cost":100,"max":2,"appeal":0,"description":"Уровень 1: местные поставщики. Уровень 2: купеческий караван и редкости."}
]
## Legacy prepaid bundles: preserve their manifests for existing saves.
## The interactive map's itemised catalog lives in supply_routes.gd.
const SUPPLIERS = [
 {"id":"farmer","name":"Двор крестьянской артели","level":1,"cost":30,"days":1,"stock":[],"materials":{"grain":8,"vegetable":8,"milk":5,"root":6,"salt":4},"description":"Мука, овощи, молоко, коренья и соль. Сырьё для кухни."},
 {"id":"herbalist","name":"Травница с Белого луга","level":1,"cost":32,"days":1,"stock":[],"materials":{"herb":8,"flower":6,"mushroom":5,"bottle":6},"description":"Травы, цветы, грибы и склянки для алхимии."},
 {"id":"smith","name":"Кузница у моста","level":1,"cost":62,"days":2,"stock":["axe","dagger","lantern"],"materials":{},"description":"Три честных товара на перепродажу: топор, кинжал и фонарь."},
 {"id":"weaver","name":"Красильня Греты","level":1,"cost":56,"days":2,"stock":["cloth","cloth","cloth"],"materials":{},"description":"Три отреза добротного сукна для обычного быта."},
 {"id":"caravan","name":"Караван дальнего тракта","level":2,"cost":150,"days":3,"stock":["ring","book","scales","coins"],"materials":{"honey":5,"wax":6,"oil":5},"description":"Украшения, книги, весы, старые монеты и редкое сырьё."}
]

static func lookup(entries: Array, id: String) -> Dictionary:
 for entry in entries:
  if entry.id == id:
   return entry
 return {}

static func input_text(inputs: Dictionary) -> String:
 var parts: PackedStringArray = []
 for id in inputs:
  parts.append("%s ×%d" % [MATERIALS[id].name,int(inputs[id])])
 return ", ".join(parts)
