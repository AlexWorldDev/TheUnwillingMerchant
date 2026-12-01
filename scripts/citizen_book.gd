extends Control
const Citizens=preload("res://scripts/citizens.gd")
var host: Control
var game
var list: Control
var search: LineEdit
var cards: Dictionary={}

func _ready():
 name="CitizenBook"
 search=LineEdit.new()
 search.name="CitizenSearch"
 search.placeholder_text="Имя или занятие…"
 search.position=Vector2.ZERO
 search.size=Vector2(size.x,38)
 search.add_theme_font_size_override("font_size",21)
 search.text_changed.connect(populate)
 add_child(search)
 var scroll=ScrollContainer.new()
 scroll.position=Vector2(0,52)
 scroll.size=Vector2(size.x,size.y-52)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 add_child(scroll)
 list=Control.new()
 list.custom_minimum_size=Vector2(1150,1)
 scroll.add_child(list)
 populate("")

func populate(query: String):
 for child in list.get_children():
  list.remove_child(child)
  child.queue_free()
 cards.clear()
 var index=0
 for person_index in range(game.people().size()):
  var person: Dictionary=game.citizen(person_index)
  if person.has("met") and not person.met: continue
  if not query.is_empty() and not (person.name+" "+person.role).to_lower().contains(query.to_lower()):
   continue
  var card=host.paper(list,Rect2((index%3)*386,(index/3)*208,370,198))
  card.name="Citizen_"+person.id
  var portrait=TextureRect.new()
  portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  portrait.texture=Citizens.portrait_for(person)
  portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  portrait.position=Vector2(12,18)
  portrait.size=Vector2(100,130)
  portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
  card.add_child(portrait)
  host.text_at(card,person.name,Rect2(128,12,230,34),19,host.INK,true)
  var status=host.text_at(card,person.role+(" · умер" if not person.get("alive",true) else ""),Rect2(128,50,230,55),20,host.MUTED)
  status.name="Status"
  var value=game.personal_relation(person_index)
  var colour=host.GREEN if value>0 else (host.RED if value<0 else host.MUTED)
  var number=host.text_at(card,"%+.2f" % value,Rect2(128,110,230,39),30,colour,true)
  number.name="PersonalValue"
  host.text_at(card,"Доверяет" if value>=25 else ("Не доверяет" if value<=-25 else "Присматривается"),Rect2(128,151,230,27),20,host.MUTED)
  var record=game.citizen_record(person_index)
  var count=host.text_at(card,"Сделок: %d" % int(record.trades),Rect2(12,151,112,27),20,host.MUTED)
  count.add_theme_font_size_override("font_size",18)
  card.tooltip_text="%s\nВстреч: %d · Сделок: %d\nВсего на %d монет" % [person.name,int(record.visits),int(record.trades),int(record.volume)]
  var bar=ColorRect.new()
  bar.position=Vector2(12,184)
  bar.size=Vector2(346,5)
  bar.color=Color("aa8a56")
  bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  card.add_child(bar)
  if absf(value)>.0001:
   var fill=ColorRect.new()
   fill.position=Vector2(173 if value>0 else 173+value*1.73,0)
   fill.size=Vector2(maxf(1,absf(value)*1.73),5)
   fill.color=colour
   fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
   bar.add_child(fill)
  cards[person.id]=card
  index+=1
 if index==0: host.text_at(list,"Здесь останутся имена тех, с кем доведётся встретиться.",Rect2(22,20,1080,70),23,host.MUTED)
 list.custom_minimum_size=Vector2(1150,maxi(100,ceili(index/3.0)*208))
