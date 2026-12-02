extends Control
const R=preload("res://scripts/shop_renovation.gd")
const P=preload("res://scripts/production.gd")
const Art=preload("res://scripts/craft_art.gd")
const NAMES={"shelves":"Дубовые полки","sign":"Резная вывеска","rug":"Тканый ковёр","lights":"Светильники","alchemy":"Стол алхимика","kitchen":"Кухонный очаг","planters":"Стеллаж горшков","supplies":"Место у ворот"}
var host:Control
var catalog:Control
var note:Label
var dragging=false
var hammer_held=false
var hammer_down=false
var hammer_preview:Node2D
var pointer=Vector2.ZERO
var strike_cooldown=0.0
var swing=0.0
var particles:Array=[]

func _ready():
 name="RenovationView";size=host.layout_size;mouse_filter=Control.MOUSE_FILTER_STOP
 catalog=host.paper(self,Rect2(14,165,335,745))
 catalog.clip_contents=true
 build_catalog()
 var slip=host.paper(self,Rect2(Vector2(host.layout_size.x*.37,932),Vector2(540,56)))
 note=host.text_at(slip,"",Rect2(15,10,510,36),20,host.INK)
 host.button(self,"Убрать инструменты",Rect2(host.layout_size.x-252,935,235,42),func(): host.close_modal())
 host.button(self,"Отменить работу",Rect2(18,932,304,42),func(): R.cancel(host.game);dragging=false;restore_hammer();catalog.show();note.text="Материалы убраны.";host.persist())
 hammer_preview=Node2D.new();hammer_preview.name="HeldHammer";hammer_preview.z_index=20
 hammer_preview.visible=false;hammer_preview.draw.connect(draw_hammer);add_child(hammer_preview)
 tree_exiting.connect(restore_hammer)
 if not host.game.renovation.is_empty():
  catalog.hide()
  dragging=host.game.renovation.phase=="held"
  pointer=get_local_mouse_position()
 draw.connect(paint)

func build_catalog():
 for child in catalog.get_children(): catalog.remove_child(child);child.queue_free()
 host.text_at(catalog,"Работа по дереву",Rect2(20,18,295,42),26,host.INK,true)
 for i in range(P.UPGRADES.size()):
  var d:Dictionary=P.UPGRADES[i]
  var level=int(host.game.furnishings[d.id])
  var row=Button.new();row.name="FurniturePick_"+str(d.id)
  row.position=Vector2(16,80+i*78);row.size=Vector2(303,72)
  row.clip_contents=true
  for state in ["normal","hover","pressed","focus"]: row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  row.disabled=level>=int(d.max) or not host.game.can_work()
  row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
  row.tooltip_text=d.name+"\n"+d.description
  row.gui_input.connect(func(event):
   if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
    var result=R.begin(host.game,str(d.id))
    if result.ok:
     catalog.hide();dragging=true;pointer=get_local_mouse_position();note.text="Поставим на место."
    else: note.text=result.get("text","")
    row.accept_event())
  catalog.add_child(row)
  var image=TextureRect.new();image.name="FurnitureIcon";image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  image.texture=Art.texture("furniture",str(d.id) if d.id!="shelves" else "board")
  image.position=Vector2(2,4);image.size=Vector2(67,61);image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  image.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(image)
  host.text_at(row,NAMES[d.id],Rect2(77,3,222,31),20,host.INK,true)
  host.text_at(row,"Обустроено" if level>=int(d.max) else "%d монет" % (int(d.cost)*(level+1)),Rect2(77,37,222,28),20,host.MUTED)

func restore_hammer():
 hammer_held=false;hammer_down=false
 if is_instance_valid(hammer_preview): hammer_preview.hide()
 if is_instance_valid(host.stage):
  var tool=host.stage.get_node_or_null("WorldObject7")
  if tool!=null: tool.show()

func at_hammer_home(point:Vector2) -> bool:
 var tool=host.stage.get_node_or_null("WorldObject7")
 if tool==null: return false
 var screen=get_global_transform_with_canvas()*point
 return Rect2(Vector2.ZERO,tool.size).has_point(tool.get_global_transform_with_canvas().affine_inverse()*screen)

func equip_hammer():
 hammer_held=true;hammer_down=true;hammer_preview.show()
 var source=host.stage.get_node_or_null("WorldObject7")
 if source!=null: source.hide()

func strike():
 if strike_cooldown>0: return
 var coins=host.game.coins
 var result=R.hit(host.game,pointer/host.world_stretch)
 if result.ok:
  strike_cooldown=.22;swing=1
  for n in range(10): particles.append({"point":pointer,"velocity":Vector2(randf_range(-110,110),randf_range(-160,-40)),"life":1.0})
  if result.get("installed",false):
   restore_hammer();host.refresh();catalog.show();build_catalog()
   if is_instance_valid(host.trade_feedback): host.trade_feedback.emit_amount(host.game.coins-coins,true)
  host.persist()
 if not str(result.get("text","")).is_empty(): note.text=result.text

func _input(event:InputEvent):
 if event is InputEventMouseMotion:
  pointer=get_global_transform_with_canvas().affine_inverse()*event.position
  if hammer_held:
   var movement=event.relative/get_global_transform_with_canvas().get_scale()
   if hammer_down and movement.y>3: strike()
   get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  pointer=get_global_transform_with_canvas().affine_inverse()*event.position
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and hammer_held:
   restore_hammer();get_viewport().set_input_as_handled();return
  if event.button_index!=MOUSE_BUTTON_LEFT: return
  if dragging and not event.pressed:
   dragging=false
   var result=R.place(host.game,pointer/host.world_stretch)
   note.text="Закрепим гвозди молотком." if result.ok else result.get("text","")
   if not result.ok: R.cancel(host.game);catalog.show()
   host.persist();get_viewport().set_input_as_handled()
  elif event.pressed and not host.game.renovation.is_empty() and host.game.renovation.phase=="placed":
   if at_hammer_home(pointer):
    if hammer_held: restore_hammer()
    else: equip_hammer()
    get_viewport().set_input_as_handled()
   elif hammer_held:
    hammer_down=true;strike();get_viewport().set_input_as_handled()
  elif hammer_held and not event.pressed:
   hammer_down=false;get_viewport().set_input_as_handled()

func _process(delta:float):
 strike_cooldown=maxf(0,strike_cooldown-delta);swing=maxf(0,swing-delta*5)
 for p in particles:
  p.velocity.y+=500*delta;p.point+=p.velocity*delta;p.life-=delta
 particles=particles.filter(func(p): return p.life>0)
 queue_redraw()
 hammer_preview.queue_redraw()

func paint():
 var project:Dictionary=host.game.renovation
 if not project.is_empty():
  var area=R.slot(str(project.id),int(project.level))
  area=Rect2(area.position*host.world_stretch,area.size*host.world_stretch)
  draw_rect(area.grow(6),Color(.79,.63,.28,.13),true)
  draw_rect(area.grow(6),Color(.89,.72,.34,.8),false,2)
  var texture=Art.texture("furniture",str(project.id) if project.id!="shelves" else "board")
  var rect=area
  if dragging: rect.position=pointer-area.size*.5
  draw_texture_rect(texture,rect,false,Color(1,1,1,.65 if dragging else .88))
  if project.phase=="placed":
   var points=R.nails(host.game)
   for i in range(points.size()):
    var at=points[i]*host.world_stretch
    draw_circle(at,4,Color("8d6b3e") if project.nails[i] else Color("e6c888"))
    draw_line(at-Vector2(2,0),at+Vector2(2,0),Color("60462f"),1)
 for p in particles: draw_line(p.point,p.point+Vector2(3,2),Color(.68,.43,.19,p.life),2)

func draw_hammer():
 if not hammer_held: return
 var texture=Art.texture("tools","hammer")
 hammer_preview.draw_set_transform(pointer,swing*.8-.35,Vector2.ONE)
 hammer_preview.draw_texture_rect(texture,Rect2(-42,-25,78,125),false)
