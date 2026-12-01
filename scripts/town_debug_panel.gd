extends Control
const T=preload("res://scripts/town_simulation.gd")
const Content=preload("res://scripts/town_content.gd")
var host:Control
var output:RichTextLabel
var query:LineEdit
var tab="people"
var dragged=false
var signature=""
var gallery:ScrollContainer
var gallery_grid:GridContainer
func _ready():
 name="TownDebugWindow"
 size=Vector2(1090,820)
 z_index=295
 mouse_filter=Control.MOUSE_FILTER_STOP
 var sheet=host.paper(self,Rect2(Vector2.ZERO,size))
 var handle=host.box(sheet,Rect2(12,8,990,52))
 host.text_at(handle,"Город · полная отладка",Rect2(12,10,950,38),25,host.INK,true)
 handle.gui_input.connect(func(e):
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT: dragged=e.pressed
  elif e is InputEventMouseMotion and dragged: position=(position+e.relative).clamp(Vector2.ZERO,(host.layout_size-size).max(Vector2.ZERO)))
 host.button(sheet,"×",Rect2(1030,18,38,38),func(): host.set_town_debug_visible(false))
 var labels=["Жители","Семьи","Истории","Будущее","Хроника","Банк","Портреты"]
 var keys=["people","families","stories","schedule","history","catalog","portraits"]
 for i in range(labels.size()):
  host.button(sheet,labels[i],Rect2(22+i*149,68,143,34),func(): tab=keys[i]; update_text(true)).name="TownTab_"+keys[i]
 query=LineEdit.new()
 query.name="TownDebugSearch"
 query.placeholder_text="Поиск по имени, фамилии, профессии, семье, событию…"
 query.position=Vector2(22,115); query.size=Vector2(1044,37)
 query.text_changed.connect(func(_v): update_text(true))
 sheet.add_child(query)
 output=RichTextLabel.new()
 output.name="TownDebugText"
 output.position=Vector2(24,165); output.size=Vector2(1040,568)
 output.selection_enabled=true; output.bbcode_enabled=false
 output.add_theme_font_size_override("normal_font_size",17)
 output.add_theme_color_override("default_color",host.INK)
 sheet.add_child(output)
 gallery=ScrollContainer.new()
 gallery.name="TownPortraitGallery"
 gallery.position=output.position; gallery.size=output.size
 gallery_grid=GridContainer.new()
 gallery_grid.columns=8
 gallery_grid.add_theme_constant_override("h_separation",8)
 gallery_grid.add_theme_constant_override("v_separation",12)
 gallery.add_child(gallery_grid); sheet.add_child(gallery)
 host.button(sheet,"Копировать сведения",Rect2(22,758,250,36),func(): DisplayServer.clipboard_set(output.text))
 var select=OptionButton.new()
 select.name="TownDebugEvent"
 select.position=Vector2(290,758); select.size=Vector2(470,36)
 for e in Content.EVENTS: select.add_item(e.title)
 sheet.add_child(select)
 host.button(sheet,"Запустить для проверки",Rect2(776,758,292,36),func():
  if T.force_event(host.game.town,Content.EVENTS[select.selected].id,host.game.day+1):
   T.log_event(host.game.town,host.game.day,"Отладка: событие назначено на следующее утро.","debug")
   host.persist(); update_text(true)).name="TownDebugForce"
 update_text(true)
func _process(_delta): update_text()
func update_text(force:bool=false):
 if not is_instance_valid(output): return
 var t:Dictionary=host.game.town
 var key="%d:%d:%s:%s" % [host.game.get_instance_id(),int(t.get("sequence",0)),tab,query.text]
 if key==signature and not force: return
 signature=key
 var lines:PackedStringArray=[]
 lines.append(T.summary(t))
 lines.append("Зерно мира: %s · состояние генератора: %s\nОтношения сословий: %s" % [t.seed,t.rng_state,JSON.stringify(host.game.reputation)])
 lines.append("Скрытые сведения. В игре доступны только личные знакомства.\n")
 var needle=query.text.to_lower()
 output.visible=tab!="portraits"
 gallery.visible=tab=="portraits"
 if tab=="portraits":
  for child in gallery_grid.get_children(): child.free()
  for p in t.residents:
   if not needle.is_empty() and not (p.name+" "+p.profession).to_lower().contains(needle): continue
   var card=VBoxContainer.new()
   card.custom_minimum_size=Vector2(120,162)
   var art=TextureRect.new()
   art.texture=preload("res://scripts/citizens.gd").portrait_for(p)
   art.custom_minimum_size=Vector2(120,120)
   art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   card.add_child(art)
   var caption=Label.new()
   caption.text="#%d · %d лет\n%s\n%s" % [int(p.index),int(p.age),p.first_name,p.surname]
   caption.add_theme_font_size_override("font_size",13)
   caption.add_theme_color_override("font_color",host.INK)
   caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   card.tooltip_text=p.name+" · "+p.profession+"\n"+str(p.get("portrait_id",-1))
   card.add_child(caption); gallery_grid.add_child(card)
  return
 if tab=="people":
  for p in t.residents:
   var f=T.family(t,int(p.index))
   var names:PackedStringArray=[]
   for relative in p.parents: names.append(t.residents[int(relative)].name)
   var kids:PackedStringArray=[]
   for child in p.children: kids.append(t.residents[int(child)].name)
   var inventory:PackedStringArray=[]
   for item in p.inventory: inventory.append("%s [%s], %d%%, %s" % [host.Catalog.definition(item.id).name,item.uid,int(item.condition),"подделка" if item.fake else "подлинник"])
   var text="#%d %s · %d лет · %s · %s\nСословие: %s · семья %s · %s\nСупруг: %s · родители: %s · дети: %s\nЗдоровье %d · благополучие %.1f · деньги %d · доход %d · голод %d дн. · еда семьи %.1f\nВстречен: %s · отношение %+.2f · имущество: %s\nРождение: день %d · смерть: %d, %s · беременность до дня %d\nОблик: %s\nСвязанные истории: %s\nСделки: %s\n" % [int(p.index),p.name,int(p.age),p.profession,"живёт" if p.alive and p.present else ("умер" if not p.alive else "уехал"),host.Catalog.FACTIONS[p.faction],f.name,p.marital,t.residents[int(p.spouse)].name if int(p.spouse)>=0 else "нет",", ".join(names),", ".join(kids),int(p.health),float(p.wellbeing),int(p.wealth),int(p.daily_income),int(p.hunger_days),float(f.food),p.met,host.game.personal_relation(int(p.index)),"; ".join(inventory),int(p.birth_day),int(p.death_day),p.death_cause,int(p.pregnant_until),JSON.stringify(p.appearance),", ".join(p.stories),JSON.stringify(p.transactions)]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 elif tab=="families":
  for f in t.families:
   var names:PackedStringArray=[]
   for index in f.members: names.append(t.residents[int(index)].name)
   var text="Семья #%d %s · %s\nДом %.1f%% · еда %.1f · родные: %s\n" % [int(f.id),f.name,f.home,float(f.shelter),float(f.food),", ".join(names)]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 elif tab=="stories":
  for e in t.stories:
   var text="%s · стадия %d · день %d · %s\nУчастники: %s\nВыборы: %s\nИтог: %s\n" % [T.story_definition(e).title,int(e.step)+1,int(e.due),e.state,", ".join(e.actors.map(func(i): return t.residents[int(i)].name)),JSON.stringify(e.choices),e.outcome]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 elif tab=="schedule":
  for e in t.events:
   var text="День %d–%d · %s · тяжесть %.2f · %s · решение: %s\nПредставитель: %s\n" % [int(e.due),int(e.due)+int(e.duration),T.event_definition(e).title,float(e.severity),e.state,e.choice,t.residents[int(e.actor)].name]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 elif tab=="catalog":
  lines.append("Банк: %d семейных историй · %d городских событий. В забег выбирается своя часть." % [Content.STORIES.size(),Content.EVENTS.size()])
  for d in Content.STORIES:
   var text="%s [%s] · %s · %s\n%s\n%s\n%s\n%s\nПоследствия: %s · %s\n" % [d.title,d.id,d.role,d.get("action","donate"),d.lines[0],d.lines[1],d.lines[2],d.lines[3],JSON.stringify(d.rep),JSON.stringify(d.get("effects",{}))]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
  for d in Content.EVENTS:
   var text="%s [%s] · шанс в забеге %.0f%%\n%s\nПомощь: %s · %s\nСредства: %s · %s\nИзменения города: %s\n" % [d.title,d.id,float(d.chance)*100,d.line,JSON.stringify(d.get("aid_effects",{})),JSON.stringify(d.get("aid_rep",{})),JSON.stringify(d.get("fund_effects",{})),JSON.stringify(d.get("fund_rep",{})),JSON.stringify(d.get("effects",{}))]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 else:
  for e in t.history:
   var text="День %d [%s] %s" % [int(e.day),e.kind,e.text]
   if needle.is_empty() or text.to_lower().contains(needle): lines.append(text)
 var previous=output.get_v_scroll_bar().value
 output.text="\n────────────────────────\n".join(lines)
 output.get_v_scroll_bar().set_value.call_deferred(previous)
