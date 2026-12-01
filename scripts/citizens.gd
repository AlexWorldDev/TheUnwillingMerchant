extends RefCounted
## Stable identities: the first six indices also preserve existing saves.
const PEOPLE=[
 {"id":"marfa","name":"Марфа","role":"вдова красильщика","faction":"town","portrait":0,"line":"От мужа кое-что осталось. Мне бы до зимы дотянуть."},
 {"id":"oswald","name":"Освальд","role":"оруженосец","faction":"noble","portrait":1,"line":"Мой господин ценит хорошие вещи. И молчание."},
 {"id":"severin","name":"Брат Северин","role":"монастырский келарь","faction":"church","portrait":2,"line":"Мир этому дому. Поглядим, что пошлёт нам провидение."},
 {"id":"fox","name":"Лис","role":"ночной посредник","faction":"shadow","portrait":3,"line":"Не спрашивай, откуда. Лучше спроси, почём."},
 {"id":"greta","name":"Грета","role":"мастер гильдии","faction":"guild","portrait":4,"line":"Работу узнаю по шву. А торговца — по слову."},
 {"id":"ratmir","name":"Ратмир","role":"сержант стражи","faction":"guard","portrait":5,"line":"Порядок начинается с честных весов, лавочник."},
 {"id":"agata","name":"Агата","role":"городская пекарка","faction":"town","portrait":0,"atlas":"res://assets/detail/citizens-a.png","line":"С рассвета у печи. Только сейчас до рынка добралась."},
 {"id":"teodor","name":"Теодор","role":"дворянский управляющий","faction":"noble","portrait":1,"atlas":"res://assets/detail/citizens-a.png","line":"Хозяин поручил мне закупки. Любит, чтобы всё было добротное."},
 {"id":"matvey","name":"Брат Матвей","role":"монастырский лекарь","faction":"church","portrait":2,"atlas":"res://assets/detail/citizens-a.png","line":"Немало нуждающихся у наших ворот. Каждый медяк на счету."},
 {"id":"boris","name":"Борис","role":"скупщик с задних рядов","faction":"shadow","portrait":3,"atlas":"res://assets/detail/citizens-a.png","line":"Я торгую тихо. И сговорчивых людей запоминаю."},
 {"id":"sava","name":"Сава","role":"цеховой кузнец","faction":"guild","portrait":4,"atlas":"res://assets/detail/citizens-a.png","line":"Свою работу я знаю. Погляжу и на твою честность."},
 {"id":"miroslava","name":"Мирослава","role":"стражница у ворот","faction":"guard","portrait":5,"atlas":"res://assets/detail/citizens-a.png","line":"До смены есть немного времени. Обойдёмся без хитростей."},
 {"id":"yakov","name":"Яков","role":"мельник","faction":"town","portrait":0,"atlas":"res://assets/detail/citizens-b.png","line":"Мельница без меня постоит. А дело ждать не любит."},
 {"id":"eleonora","name":"Элеонора","role":"вдова дворянина","faction":"noble","portrait":1,"atlas":"res://assets/detail/citizens-b.png","line":"Мне рекомендовали вашу лавку. Надеюсь, не напрасно."},
 {"id":"agniya","name":"Сестра Агния","role":"настоятельница приюта","faction":"church","portrait":2,"atlas":"res://assets/detail/citizens-b.png","line":"Для себя мне немного нужно. Но за приют я в ответе."},
 {"id":"demyan","name":"Демьян","role":"речной перевозчик","faction":"shadow","portrait":3,"atlas":"res://assets/detail/citizens-b.png","line":"С реки многое приходит. Хорошему торговцу найдётся дело."},
 {"id":"ulyana","name":"Ульяна","role":"ткачиха","faction":"guild","portrait":4,"atlas":"res://assets/detail/citizens-b.png","line":"Нить за нитью, монета за монетой. Так и живём."},
 {"id":"konrad","name":"Конрад","role":"ветеран городской стражи","faction":"guard","portrait":5,"atlas":"res://assets/detail/citizens-b.png","line":"Я давно в этом городе. Знаю цену и вещам, и обещаниям."}
]

static func portrait(index: int) -> Texture2D:
 return portrait_for(PEOPLE[index])

static func portrait_for(person: Dictionary) -> Texture2D:
 var painted=preload("res://scripts/portrait_library.gd").texture_for(person)
 if painted!=null: return painted
 var texture=AtlasTexture.new()
 texture.atlas=load(person.get("atlas","res://assets/detail/portraits.png"))
 var cell=texture.atlas.get_size()/Vector2(3,2)
 texture.region=Rect2(Vector2(int(person.portrait)%3,int(person.portrait)/3)*cell,cell)
 return texture

static func guards() -> Array[int]:
 var found: Array[int]=[]
 for index in range(PEOPLE.size()):
  if PEOPLE[index].faction=="guard":
   found.append(index)
 return found
