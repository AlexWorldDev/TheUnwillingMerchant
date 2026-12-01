extends Control
const Catalog=preload("res://scripts/catalog.gd")
const Sizes=preload("res://scripts/item_sizes.gd")
const Shapes=preload("res://scripts/physical_items.gd")
const Sprites=preload("res://scripts/pixel_sprites.gd")
signal closed(back_to_graphics: bool)
var host: Control
var selected_uid: String=""
var dragging: bool=false
var search: LineEdit
var list: Control
var selected_name: Label
var variant: OptionButton
var fake: CheckBox
var royal: CheckBox
var slider: HSlider
var number: SpinBox
var readout: Label
var identifier: Label
var notice: Label
var choices: Dictionary={}
var save_result: Error=OK

func _ready():
 name="ItemSizeDebug"
 size=Vector2(560,890)
 z_index=300
 mouse_filter=Control.MOUSE_FILTER_STOP
 var sheet=host.paper(self,Rect2(Vector2.ZERO,size))
 var handle=host.box(sheet,Rect2(12,8,482,60))
 handle.mouse_default_cursor_shape=Control.CURSOR_DRAG
 handle.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   dragging=event.pressed
  elif event is InputEventMouseMotion and dragging:
   position+=event.relative/host.scale
   position=position.clamp(Vector2.ZERO,(host.layout_size-size).max(Vector2.ZERO)))
 host.text_at(handle,"Предметы · размеры",Rect2(12,14,450,36),26,host.INK,true)
 host.button(sheet,"×",Rect2(500,20,36,36),func(): closed.emit(false))
 host.button(sheet,"← Графика",Rect2(26,78,158,34),func(): closed.emit(true))
 host.text_at(sheet,"Выбор → проба на стойке",Rect2(198,80,337,30),18,host.MUTED)
 search=LineEdit.new()
 search.name="ItemSearch"
 search.position=Vector2(26,125)
 search.size=Vector2(508,36)
 search.placeholder_text="Найти предмет…"
 search.add_theme_font_size_override("font_size",20)
 search.text_changed.connect(populate)
 sheet.add_child(search)
 var scroll=ScrollContainer.new()
 scroll.name="AllItems"
 scroll.position=Vector2(26,173)
 scroll.size=Vector2(508,288)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sheet.add_child(scroll)
 list=Control.new()
 list.custom_minimum_size=Vector2(484,1)
 scroll.add_child(list)
 selected_name=host.text_at(sheet,"Выберите предмет из списка",Rect2(26,475,508,33),23,host.INK,true)
 variant=OptionButton.new()
 variant.name="DebugItemVariant"
 variant.position=Vector2(26,518)
 variant.size=Vector2(508,36)
 variant.add_theme_font_size_override("font_size",19)
 for mask in [0,2,4,1,6,3,5,7]:
  var words: Array[String]=[]
  if mask&2: words.append("лёгкий")
  if mask&4: words.append("средний")
  if mask&1: words.append("тяжёлый")
  variant.add_item("Без дефектов" if mask==0 else "Изъяны: "+" + ".join(words),mask)
 variant.disabled=true
 variant.item_selected.connect(func(_index): apply_variant())
 sheet.add_child(variant)
 fake=flag(sheet,"Подделка",Vector2(26,562),"DebugItemFake")
 royal=flag(sheet,"Корона",Vector2(285,562),"DebugItemRoyal")
 host.text_at(sheet,"Размер на полках и стойке",Rect2(26,605,508,29),20,host.INK,true)
 slider=HSlider.new()
 slider.name="DebugItemSizeSlider"
 slider.position=Vector2(30,645)
 slider.size=Vector2(304,28)
 slider.min_value=8
 slider.max_value=260
 slider.step=.1
 slider.editable=false
 slider.tooltip_text="Наибольшая сторона предмета в единицах лавки. Размер общий для всех экземпляров и вариантов этого товара."
 slider.value_changed.connect(change_size)
 sheet.add_child(slider)
 number=SpinBox.new()
 number.name="DebugItemSizeNumber"
 number.position=Vector2(354,638)
 number.size=Vector2(180,40)
 number.min_value=8
 number.max_value=260
 number.step=.1
 number.suffix="ед."
 number.editable=false
 number.tooltip_text=slider.tooltip_text
 number.add_theme_font_size_override("font_size",21)
 number.value_changed.connect(change_size)
 sheet.add_child(number)
 readout=host.text_at(sheet,"",Rect2(26,688,508,49),18,host.MUTED)
 readout.add_theme_font_size_override("font_size",18)
 readout.add_theme_constant_override("line_spacing",2)
 identifier=host.text_at(sheet,"",Rect2(26,737,508,26),18,host.RED,true)
 host.button(sheet,"Сбросить размер",Rect2(26,774,242,36),reset_item_size).name="ResetItemSize"
 host.button(sheet,"Очистить пробы",Rect2(285,774,249,36),clear_samples).name="ClearDebugGoods"
 host.button(sheet,"Скопировать все размеры",Rect2(26,820,508,36),copy_sizes).name="CopyItemSizes"
 notice=host.text_at(sheet,"Размеры запоминаются автоматически.",Rect2(26,862,508,21),15,host.MUTED)
 notice.position.y=860
 notice.add_theme_font_size_override("font_size",16)
 populate("")
 update_selection()

func flag(parent: Control,title: String,where: Vector2,node_name: String) -> CheckBox:
 var node=CheckBox.new()
 node.name=node_name
 node.text=title
 node.position=where
 node.size=Vector2(240,30)
 node.add_theme_font_size_override("font_size",19)
 for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
  node.add_theme_color_override(key,host.INK)
 node.disabled=true
 node.toggled.connect(func(_value): apply_variant())
 parent.add_child(node)
 return node

func populate(query: String):
 for child in list.get_children():
  list.remove_child(child)
  child.queue_free()
 choices.clear()
 var index=0
 for entry in Catalog.all_items():
  if not query.is_empty() and not (entry.name.to_lower().contains(query.to_lower()) or entry.id.contains(query.to_lower())):
   continue
  var id: String=entry.id
  var tile=host.button(list,"",Rect2((index%2)*242,(index/2)*76,234,68),func(): choose(id))
  tile.name="DebugSpawn_"+id
  tile.tooltip_text=entry.name+" · добавить пробу на стойку"
  var icon=TextureRect.new()
  icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  icon.texture=Sprites.texture_for({"id":id,"defects":0,"fake":false,"royal":false},true)
  icon.position=Vector2(8,8)
  icon.size=Vector2(50,50)
  icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
  tile.add_child(icon)
  var label=host.text_at(tile,entry.name,Rect2(65,5,163,58),16,host.INK)
  label.add_theme_font_size_override("font_size",18)
  label.add_theme_constant_override("line_spacing",2)
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  choices[id]=tile
  index+=1
 list.custom_minimum_size=Vector2(484,ceili(index/2.0)*76)

func choose(id: String):
 selected_uid=host.spawn_debug_item(id)
 host.debug_selected_uid=selected_uid
 update_selection()

func item():
 return host.debug_item(selected_uid)

func select_existing(uid: String):
 selected_uid=uid
 host.debug_selected_uid=uid
 update_selection()

func update_selection():
 var current=item()
 var active=current!=null
 variant.disabled=not active
 fake.disabled=not active
 royal.disabled=not active
 slider.editable=active
 number.editable=active
 if not active:
  selected_name.text="Выберите предмет из списка"
  readout.text=""
  identifier.text=""
  return
 selected_name.text=Catalog.definition(current.id).name
 variant.select(variant.get_item_index(Catalog.defect_mask(current)))
 fake.set_pressed_no_signal(current.fake)
 royal.set_pressed_no_signal(current.royal)
 var length=Sizes.length_for(current.id)
 slider.set_value_no_signal(length)
 number.set_value_no_signal(length)
 update_readout()

func update_readout():
 var current=item()
 if current==null:
  return
 var length=Sizes.length_for(current.id)
 var data=Shapes.geometry(current)
 var pixels=Vector2i((Vector2(data.size)*host.scale).round())
 readout.text="%.1f ед. · %.0f%% от исходного\nНа экране: %d × %d px" % [length,length/Sizes.default_length(current.id)*100,pixels.x,pixels.y]
 identifier.text="%s = %.1f · вариант %d" % [current.id,length,Catalog.defect_mask(current)]

func change_size(value: float):
 var current=item()
 if current==null:
  return
 Sizes.set_length(current.id,value)
 save_result=Sizes.save_settings()
 host.refresh_item_size(current.id)
 slider.set_value_no_signal(Sizes.length_for(current.id))
 number.set_value_no_signal(Sizes.length_for(current.id))
 update_readout()
 notice.text="Размер сохранён." if save_result==OK else "Не удалось сохранить размер."

func apply_variant():
 var current=item()
 if current==null:
  return
 current.defects=variant.get_selected_id()
 current.condition=Catalog.condition_for(current.defects)
 current.fake=fake.button_pressed
 current.royal=royal.button_pressed
 host.synchronize_debug_goods()
 update_readout()

func reset_item_size():
 var current=item()
 if current!=null:
  Sizes.overrides.erase(current.id)
  save_result=Sizes.save_settings()
  host.refresh_item_size(current.id)
  update_selection()
  notice.text="Исходный размер восстановлен."

func clear_samples():
 host.clear_debug_goods()
 selected_uid=""
 host.debug_selected_uid=""
 update_selection()

func copy_sizes():
 DisplayServer.clipboard_set(Sizes.report())
 notice.text="Таблица всех 28 размеров скопирована."

func _process(_delta: float):
 update_readout()
