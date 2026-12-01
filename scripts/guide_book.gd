extends Control
## A predecessor's notebook: general leaves, an illustrated register, then goods.
signal closed
const Catalog=preload("res://scripts/catalog.gd")
const Guide=preload("res://scripts/guide_data.gd")
const ItemView=preload("res://scripts/item_view.gd")
const Turn=preload("res://scripts/guide_page_turn.gd")
const INK=Color("422b23")
const MUTED=Color("63452e")
const RED=Color("793d32")
const GREEN=Color("3f5844")
var host: Control
var animations_enabled: bool = true
var page: int = 0 # 0: common rules; 1: register; 2+: goods.
var mask: int = 0
var fake: bool = false
var royal: bool = false
var busy: bool = false
var motion_name: String = ""
var close_pending: bool = false
var dragging: bool = false
var binding: Control
var reveal: Control
var content: Control
var blocker: Control
var active_motion: Control
var cover_progress: float = 1.0:
 set(value):
  cover_progress=value
  if is_instance_valid(reveal):
   var half=size.x*.5
   var from=half-maxf(0,-cos(value*PI))*half
   var offset=-(1.0-value)*half*.5
   reveal.position=Vector2(from+offset,0)
   reveal.size=Vector2(size.x-from,size.y)
   binding.position=Vector2(-from,0)
   if is_instance_valid(active_motion):
    active_motion.position.x=offset
    active_motion.progress=value

func _ready():
 name="GuideBook"
 mouse_filter=Control.MOUSE_FILTER_STOP
 reveal=Control.new()
 reveal.size=size
 reveal.clip_contents=true
 reveal.mouse_filter=Control.MOUSE_FILTER_PASS
 add_child(reveal)
 binding=preload("res://scripts/book_spread.gd").new()
 binding.size=size
 binding.pivot_offset=size*.5
 reveal.add_child(binding)
 blocker=Control.new()
 blocker.size=size
 blocker.z_index=200
 blocker.mouse_filter=Control.MOUSE_FILTER_STOP
 add_child(blocker)
 blocker.hide()
 var handle=Control.new()
 handle.name="BookDragHandle"
 handle.position=Vector2(27,6)
 handle.size=Vector2(size.x-100,43)
 handle.z_index=250
 handle.mouse_default_cursor_shape=Control.CURSOR_DRAG
 handle.gui_input.connect(drag_book)
 add_child(handle)
 render_page()
 if animations_enabled:
  animate_cover(true)

func ink(words: String,rect: Rect2,font_size: int=20,color: Color=INK,bold: bool=false,parent: Control=null) -> Label:
 return host.text_at(content if parent==null else parent,words,rect,font_size,color,bold)

func action(words: String,rect: Rect2,callback: Callable,parent: Control=null) -> Button:
 return host.button(content if parent==null else parent,words,rect,callback)

func render_page():
 if is_instance_valid(content):
  binding.remove_child(content)
  content.queue_free()
 content=Control.new()
 content.name="BookWriting"
 content.size=size
 content.mouse_filter=Control.MOUSE_FILTER_IGNORE
 binding.add_child(content)
 if page==0:
  introduction()
 elif page==1:
  register()
 else:
  item_page()
 action("×",Rect2(1003,47,30,30),request_close).name="CloseBook"
 footer()

func introduction():
 ink("Тому, кто сядет на моё место",Rect2(50,54,446,56),24,INK,true)
 ink("Хозяин дал мне лавку, но вольной не дал. Оставляю тебе то, что выучил за этим прилавком.",Rect2(50,121,446,100),20)
 ink("Три беды у каждой вещи",Rect2(50,238,446,33),23,INK,true)
 var rows=[
  ["Лёгкие изъяны",14,"Потёртости, царапины, стёртая отделка."],
  ["Средние изъяны",20,"Потемнения, трещины, сырость и плесень."],
  ["Тяжёлые изъяны",28,"Сколы, разломы и сломанные части."]]
 for i in range(3):
  var y=292+i*111
  ink(rows[i][0],Rect2(59,y,305,31),22,INK,true)
  ink("−%d%%" % rows[i][1],Rect2(379,y,110,33),24,RED,true)
  ink(rows[i][2],Rect2(59,y+37,430,64),20,MUTED)
 ink("Изъяны складываю: лёгкий и средний вместе отнимают 34% цены, все три — 62%.",Rect2(50,639,446,90),20)
 ink("Обманная работа",Rect2(566,54,442,35),25,INK,true)
 ink("Под серебром бывает медь, вместо настоя — вода. За подделку снимаю 66% цены. Изъяны считаю от оставшихся 34%.",Rect2(566,111,442,130),20)
 ink("Знаки мастерских",Rect2(566,270,442,34),24,INK,true)
 var signs=preload("res://scripts/guide_signs.gd").new()
 signs.position=Vector2(562,326)
 signs.size=Vector2(66,220)
 content.add_child(signs)
 ink("Ромб — для простого люда",Rect2(638,328,370,55),21,INK,true)
 ink("Обычная работа. За сам знак не прибавляю.",Rect2(638,390,370,64),20,MUTED)
 ink("Корона — знатный заказ",Rect2(638,463,370,55),21,INK,true)
 ink("Встречается редко. Прибавляю 100 монет после всех вычетов.",Rect2(638,521,370,85),20,MUTED)
 ink("Метка не выдаёт краденого.",Rect2(566,623,442,31),20)
 ink("Округляю в конце. Меньше пяти монет за вещь не даю.",Rect2(566,661,442,54),20,MUTED)

func register():
 ink("Реестр вещей",Rect2(50,54,446,34),25,INK,true)
 ink("Припасы и изделия",Rect2(566,54,442,34),25,INK,true)
 var entries=Catalog.all_items()
 var names=["Кубок","Кинжал","Зверобой","Реликварий","Перстень","Топор","Травник","Весы","Сукно","Фонарь","Арбалет","Монеты","Настой","Мазь","Сонные капли","Цветочная вода","Бальзам","Чернила","Противоядие","Свечи","Хлеб","Похлёбка","Юшка","Пироги","Соленья","Коренья","Сыр","Сбитень"]
 for i in range(entries.size()):
  var local=i%14
  var left=50.0 if i<14 else 566.0
  var x=left+(local%2)*227
  var y=112+(local/2)*84
  var entry: Dictionary=entries[i]
  var tile=action("",Rect2(x,y,214,76),func(): go_to(i+2))
  tile.name="Register_"+str(entry.id)
  tile.tooltip_text=entry.name
  var normal=StyleBoxFlat.new()
  normal.bg_color=Color(.30,.17,.07,.035)
  normal.border_color=Color(.36,.23,.10,.20)
  normal.set_border_width_all(1)
  var hover=normal.duplicate()
  hover.bg_color=Color(.59,.38,.12,.15)
  hover.border_color=Color("a37636")
  for state in ["normal","hover","pressed","focus"]:
   tile.add_theme_stylebox_override(state,normal if state=="normal" else hover)
  var icon=ItemView.new()
  icon.position=Vector2(8,8)
  icon.size=Vector2(55,60)
  icon.item=example(entry.id,0)
  tile.add_child(icon)
  ink(names[i],Rect2(73,13,134,57),20,INK,false,tile)

func example(id: String,bits: int) -> Dictionary:
 return {"id":id,"defects":bits,"condition":Catalog.condition_for(bits),"fake":fake,"royal":royal,"stolen":false}

func item_page():
 var entry: Dictionary=Catalog.all_items()[page-2]
 var variants=Catalog.guide_variants(entry.id,fake,royal)
 var variant_index=variants.find(mask)
 var romans=["I","II","III","IV","V","VI","VII","VIII"]
 ink(entry.name,Rect2(50,54,446,38),25,INK,true)
 if not entry.has("sheet"):
  ink(entry.material,Rect2(50,105,446,80),20,MUTED)
 ink("Рис. %s • %s" % [romans[variant_index],"без изъяна" if mask==0 else "следы носки"],Rect2(50,185,446,28),20)
 var diagram=Control.new()
 diagram.position=Vector2(48,221)
 diagram.size=Vector2(448,410)
 diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
 content.add_child(diagram)
 var icon=ItemView.new()
 icon.name="GuideItem"
 icon.position=Vector2(190,105)
 icon.size=Vector2(240,240)
 icon.item=example(entry.id,mask)
 icon.large=true
 diagram.add_child(icon)
 var annotation=preload("res://scripts/guide_annotations.gd").new()
 annotation.name="DefectAnnotations"
 annotation.size=diagram.size
 annotation.target=icon
 diagram.add_child(annotation)
 var breakdown=Catalog.price_breakdown(icon.item)
 var defects=Guide.defects(entry.id)
 var note_rects=[Rect2(0,0,170,125),Rect2(0,135,170,125),Rect2(0,270,170,140)]
 var summary: Array[String]=["Целая вещь: %d мон." % entry.value]
 if fake:
  summary.append("Подделка: −%s мон." % Guide.money(breakdown.authenticity_loss))
  var fake_rect=Rect2(240,0,208,100)
  ink(Guide.DATA[entry.id][4],fake_rect,20,RED,true,diagram)
  annotation.notes.append({"rect":fake_rect,"point":Vector2(.55,.60),"color":RED})
 for i in range(3):
  if not mask&(1<<i):
   continue
  var defect: Array=defects[i]
  var loss=Guide.money(breakdown.losses[i])
  var rect: Rect2=note_rects[i]
  ink("%s\n−%s мон." % [defect[0],loss],rect,20,RED,true,diagram)
  annotation.notes.append({"rect":rect,"point":Vector2(defect[1],defect[2]),"color":RED})

 if mask==0:
  ink("Без изъяна",Rect2(0,0,123,60),20,GREEN,true,diagram)
 else:
  summary.append("Изъяны: −%s мон." % Guide.money(breakdown.losses[0]+breakdown.losses[1]+breakdown.losses[2]))
 if royal:
  summary.append("Знатный заказ: +100 мон.")
 var value_label=ink("%d монет" % breakdown.value,Rect2(190,660,200,38),26,RED,true)
 value_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 ink("Зарисовки",Rect2(566,54,442,35),25,INK,true)
 for i in range(8):
  var bits: int=variants[i]
  var sample=example(entry.id,bits)
  var tile=action("",Rect2(566+(i%4)*112,105+(i/4)*118,103,108),func(): choose_variant(bits))
  tile.name="Variant_%d" % bits
  var normal=StyleBoxFlat.new()
  normal.bg_color=Color(.48,.28,.09,.12 if bits==mask else .025)
  normal.border_color=Color("96652e") if bits==mask else Color(.36,.23,.10,.22)
  normal.set_border_width_all(2 if bits==mask else 1)
  tile.add_theme_stylebox_override("normal",normal)
  var hover=normal.duplicate()
  hover.bg_color=Color(.59,.38,.12,.18)
  tile.add_theme_stylebox_override("hover",hover)
  var small=ItemView.new()
  small.position=Vector2(25,6)
  small.size=Vector2(70,70)
  small.large=true
  small.item=sample
  tile.add_child(small)
  ink(romans[i],Rect2(4,4,48,25),20,MUTED,false,tile)
  var caption=ink("%d мон." % Catalog.true_value(sample),Rect2(2,79,99,26),20,INK,true,tile)
  caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 action("Подделка" if fake else "Подлинник",Rect2(566,347,212,35),func(): choose_work(not fake,royal)).name="ToggleAuthenticity"
 action("Корона" if royal else "Ромб",Rect2(793,347,212,35),func(): choose_work(fake,not royal)).name="ToggleMark"
 ink("Запись о цене",Rect2(566,406,442,31),23,INK,true)
 ink("\n".join(summary),Rect2(566,449,442,105),20)
 ink("Выходит: %d мон." % breakdown.value,Rect2(566,550,442,34),24,RED,true)
 ink(Guide.NOTES[entry.id],Rect2(566,590,442,120),20,MUTED)

func footer():
 if page>0:
  action("←",Rect2(49,718,39,31),func(): go_to(page-1)).name="PreviousLeaf"
 if page!=0:
  action("Первые записи",Rect2(101,718,211,31),func(): go_to(0)).name="CommonLeaves"
 if page>1:
  action("Реестр",Rect2(803,718,154,31),func(): go_to(1)).name="RegisterBookmark"
 if page>0 and page<Catalog.all_items().size()+1:
  action("→",Rect2(977,718,37,31),func(): go_to(page+1)).name="NextLeaf"
 if page==0:
  action("Реестр вещей →",Rect2(787,718,227,31),func(): go_to(1)).name="OpenRegister"
 for side in range(2):
  var number=ink(str(page*2+side+1),Rect2(345+side*300,721,55,25),20,MUTED)
  number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func drag_book(event: InputEvent):
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  dragging=event.pressed and not busy
  if not dragging:
   host.guide_window_position=position
  accept_event()
 elif event is InputEventMouseMotion and dragging:
  position+=event.relative
  position=position.clamp(Vector2.ZERO,(host.layout_size-size).max(Vector2.ZERO))
  host.guide_window_position=position
  accept_event()

func choose_variant(bits: int):
 if busy:
  return
 mask=bits
 render_page()

func choose_work(counterfeit: bool,noble: bool):
 if busy:
  return
 fake=counterfeit
 royal=noble
 render_page()

func go_to(next_page: int):
 if busy or next_page==page:
  return
 turn_to(clampi(next_page,0,Catalog.all_items().size()+1))

func turn_to(next_page: int):
 if not animations_enabled:
  page=next_page
  mask=0
  fake=false
  royal=false
  render_page()
  return
 busy=true
 motion_name="turn"
 blocker.show()
 await RenderingServer.frame_post_draw
 if not is_inside_tree():
  return
 var area=get_global_transform_with_canvas()*Rect2(Vector2.ZERO,size)
 var image=get_viewport().get_texture().get_image()
 var region=Rect2i(Vector2i(area.position),Vector2i(area.size)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
 var leaf=Turn.new()
 leaf.size=size
 leaf.old_texture=ImageTexture.create_from_image(image.get_region(region))
 leaf.forward=next_page>page
 page=next_page
 mask=0
 fake=false
 royal=false
 render_page()
 active_motion=leaf
 leaf.z_index=100
 binding.add_child(leaf)
 var tween=create_tween()
 tween.tween_property(leaf,"progress",1.0,.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await tween.finished
 leaf.queue_free()
 active_motion=null
 finish_motion()

func animate_cover(opening: bool):
 busy=true
 motion_name="open" if opening else "close"
 blocker.show()
 var flap=Turn.new()
 flap.size=size
 flap.cover=true
 flap.progress=0.0 if opening else 1.0
 flap.z_index=100
 add_child(flap)
 active_motion=flap
 cover_progress=0.0 if opening else 1.0
 var tween=create_tween()
 var duration=.56 if opening else .40
 tween.tween_property(self,"cover_progress",1.0 if opening else 0.0,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await tween.finished
 flap.queue_free()
 active_motion=null
 if opening:
  finish_motion()
 else:
  closed.emit()

func finish_motion():
 busy=false
 motion_name=""
 blocker.hide()
 if close_pending:
  request_close()

func request_close():
 if busy:
  close_pending=true
  return
 if animations_enabled:
  animate_cover(false)
 else:
  closed.emit()
