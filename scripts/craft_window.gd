extends Control
const Model=preload("res://scripts/manual_crafting.gd")
const P=preload("res://scripts/production.gd")
const SHORT={"heal":"Настой","salve":"Мазь","sleep":"Сонные капли","perfume":"Цветочная вода","tonic":"Бальзам","ink":"Чернила","antidote":"Противоядие","candles":"Свечи","bread":"Хлеб","stew":"Похлёбка","soup":"Юшка","pie":"Пироги","pickles":"Соленья","roast":"Коренья","cheese":"Сыр","mead":"Сбитень"}
var host:Control
var station:String="kitchen"
var bench:Control
var book:Control
var notes:Label
var ingredient_labels:Dictionary={}
var legacy:Button
var title:Label

func _ready():
 name="CraftWindow"
 size=Vector2(1540,930);mouse_filter=Control.MOUSE_FILTER_IGNORE
 book=host.paper(self,Rect2(18,112,308,738))
 bench=preload("res://scripts/craft_table.gd").new()
 bench.host=host;bench.station=station;bench.position=Vector2(346,112);bench.size=Vector2(1166,738)
 bench.changed.connect(update_book)
 bench.feedback.connect(func(text): notes.text=text)
 add_child(bench)
 notes=host.text_at(self,"",Rect2(346,864,1160,47),20,host.INK)
 notes.name="CraftFeedback"
 legacy=host.button(self,"",Rect2(28,863,287,38),claim_legacy)
 legacy.name="LegacyCraftBatch"
 build_book()

func build_book():
 for child in book.get_children():
  book.remove_child(child);child.queue_free()
 ingredient_labels.clear()
 host.text_at(book,"У травника" if station=="alchemy" else "У очага",Rect2(20,18,269,37),26,host.INK,true)
 var d=Model.recipe(host.game,station)
 title=host.text_at(book,d.name,Rect2(20,67,269,60),22,host.INK,true)
 var row=0
 for entry in P.RECIPES:
  if entry.station!=station: continue
  var locked=int(host.game.furnishings[station])<int(entry.level)
  var button=host.button(book,SHORT[entry.id],Rect2(20,140+row*34,269,31),func(): select_recipe(str(entry.id)),entry.id==d.id,locked)
  for state in ["normal","hover","pressed","focus","disabled"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  button.add_theme_color_override("font_color",host.RED if entry.id==d.id else host.INK)
  button.add_theme_color_override("font_hover_color",host.RED)
  button.text=("• " if entry.id==d.id else "  ")+SHORT[entry.id]
  button.name="RecipeLeaf_"+str(entry.id)
  button.tooltip_text=entry.name+(" · требуется обустроить мастерскую" if locked else "")
  row+=1
 var n=0
 for id in d.inputs:
  var label=host.text_at(book,"",Rect2(22,431+n*31,265,31),20,host.INK)
  ingredient_labels[id]=label;n+=1
 var instruction="Сложить по записи.\nРазмешать ложкой.\nПрогреть и переложить\nк блюду."
 if d.id=="pickles": instruction="Сложить по записи.\nРазмешать ложкой.\nОставить у блюда\nнастояться."
 if d.id=="mead": instruction="Размешать и прогреть.\nПодставить склянки\nк блюду и принести\nк ним готовый настой."
 if station=="alchemy": instruction="Растереть пестиком.\nПрогреть на жаровне.\nПодставить склянки\nпод медный отвод."
 if d.id=="candles": instruction="Растереть и смешать.\nРастопить на жаровне.\nПодставить форму\nпод медный отвод."
 host.text_at(book,instruction,Rect2(22,576,265,136),19,host.MUTED)
 update_book()

func update_book():
 var s=Model.state(host.game,station)
 var d=Model.recipe(host.game,station)
 var contents=Model.contents(host.game,station)
 for id in ingredient_labels:
  var have=int(contents.get(id,0))+int(s.committed.get(id,0))
  if id=="bottle": have=s.pieces.filter(func(p): return p.id=="bottle").size()
  var label:Label=ingredient_labels[id]
  var label_name:String="Склянки" if id=="bottle" else P.MATERIALS[id].name
  label.text="%s · %d/%d" % [label_name,have,int(d.inputs[id])]
  label.add_theme_color_override("font_color",host.GREEN if have==int(d.inputs[id]) else host.INK)
 var jobs=host.game.jobs.filter(func(job): return job.station==station)
 legacy.visible=not jobs.is_empty()
 if not jobs.is_empty():
  var ready=int(jobs[0].ready_day)<=host.game.day
  legacy.text="Снять готовую партию" if ready else "Отстаивается до дня %d" % int(jobs[0].ready_day)
  legacy.disabled=not ready

func select_recipe(id:String):
 var result=Model.select_recipe(host.game,station,id)
 notes.text=result.get("text","")
 if result.ok:
  bench.synchronize();build_book();host.persist()

func claim_legacy():
 var result=Model.claim_legacy(host.game,station)
 notes.text=result.get("text","")
 bench.synchronize();update_book();host.persist()
