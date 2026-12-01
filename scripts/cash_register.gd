extends Control
var host: Control
var quantity: int=1
var hovered: bool=false
var art: TextureRect
var amount: Label
var preview: TextureRect
var held: Dictionary={}
var deliveries: Dictionary={}
var model_id: int=0
var pointer_screen=Vector2.ZERO

func _ready():
 pointer_screen=get_viewport().get_mouse_position()
 name="CashRegister"
 z_index=5
 mouse_filter=Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 tooltip_text="Касса. Правой кнопкой — записи сделок."
 var texture: Texture2D=load("res://assets/detail/cash-register.png")
 var source=texture.get_image()
 if source.is_compressed(): source.decompress()
 var crop=AtlasTexture.new()
 crop.atlas=texture
 crop.region=Rect2(source.get_used_rect())
 art=TextureRect.new()
 art.texture=crop
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var outline=ShaderMaterial.new()
 outline.shader=preload("res://scripts/alpha_outline.gdshader")
 art.material=outline
 add_child(art)
 amount=Label.new()
 amount.name="CashCursorAmount"
 amount.z_index=460
 amount.mouse_filter=Control.MOUSE_FILTER_IGNORE
 amount.add_theme_font_size_override("font_size",24)
 amount.add_theme_color_override("font_color",Color("f0d291"))
 amount.add_theme_color_override("font_outline_color",Color("28180e"))
 amount.add_theme_constant_override("outline_size",4)
 host.add_child(amount)
 mouse_entered.connect(func(): hovered=true; quantity=1; art.material.set_shader_parameter("highlighted",true))
 mouse_exited.connect(func(): hovered=false; art.material.set_shader_parameter("highlighted",false))

func _exit_tree():
 if is_instance_valid(amount): amount.queue_free()
 if is_instance_valid(preview): preview.queue_free()

func _has_point(point: Vector2) -> bool:
 return Rect2(Vector2.ZERO,size).has_point(point) and not host.physical_point_obscured(get_global_transform_with_canvas()*point)

func contains_screen(point: Vector2) -> bool:
 return (get_global_transform_with_canvas()*Rect2(Vector2.ZERO,size)).has_point(point) and not host.physical_point_obscured(point)

func _gui_input(event: InputEvent):
 if event is InputEventMouseButton and event.pressed:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var step=10 if event.shift_pressed else 1
   quantity=clampi(quantity+step*(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),1,maxi(1,host.game.cash_box_coins()))
   accept_event()
  elif event.button_index==MOUSE_BUTTON_LEFT and held.is_empty() and host.carried.is_empty():
   var pile=host.game.withdraw_cash(mini(quantity,host.game.cash_box_coins()))
   if not pile.is_empty():
    begin(pile,get_global_transform_with_canvas()*(size*.5),null)
    host.refresh()
    host.persist()
   accept_event()
  elif event.button_index==MOUSE_BUTTON_RIGHT and held.is_empty():
   host.open_ledger()
   accept_event()

func begin(pile: Dictionary,point: Vector2,source: Control):
 var data=preload("res://scripts/physical_items.gd").geometry(pile)
 held={"uid":str(pile.uid),"source":source,"origin":point,"point":pointer_screen,"phase":"draw" if source==null else "hold","time":0.0,"old_x":pile.get("physics_x",.65),"old_y":pile.get("physics_y",.35)}
 pile.location="hand"
 preview=TextureRect.new()
 preview.name="HeldCashPile"
 preview.texture=data.texture
 preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 preview.size=data.size
 preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 preview.z_index=450
 host.add_child(preview)
 if source!=null: source.remove_body(str(pile.uid))

func take_from_counter(source: Control,body: RigidBody2D):
 if not held.is_empty(): return
 begin(body.item,source.get_global_transform_with_canvas()*body.position,source)

func _input(event: InputEvent):
 if event is InputEventMouseMotion or event is InputEventMouseButton: pointer_screen=event.position
 if held.is_empty(): return
 if event is InputEventMouseMotion:
  held.point=event.position
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
  if held.phase in ["draw","hold"]: release(event.position)
  # Release native GUI capture too; rebuilding the shop on a drop must not
  # leave the next click attached to the cashbox's original press.
  hide()
  show()
 elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  if held.phase in ["draw","hold"]: return_held()
  get_viewport().set_input_as_handled()

func release(point: Vector2):
 var pile=host.game.cash_pile(str(held.uid))
 if pile.is_empty(): clear_hand(); return
 if contains_screen(point):
  held.origin=preview.get_global_transform_with_canvas()*preview.size*.5
  held.target=get_global_transform_with_canvas()*(size*.5)
  held.phase="deposit"
  held.time=0.0
  pile.in_transit=true
  host.persist()
  return
 var place=host.counter_place
 if (place.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,place.size)).has_point(point) and not host.physical_point_obscured(point):
  var data=preload("res://scripts/physical_items.gd").geometry(pile)
  var local=place.bounded(place.get_global_transform_with_canvas().affine_inverse()*point,data,0)
  pile.location="counter"
  pile.physics_x=local.x/place.size.x
  pile.physics_y=local.y/place.size.y
  pile.physics_vx=0.0
  pile.physics_vy=.1
  if pile.owner=="player" and not host.game.pending_trade.is_empty() and host.game.pending_trade.seller:
   pile.payment_for=host.game.pending_trade.uid
  clear_hand()
  host.refresh()
  host.persist()
 else: return_held()

func return_held():
 var pile=host.game.cash_pile(str(held.uid))
 if pile.is_empty(): clear_hand(); return
 if held.source==null:
  held.phase="deposit"
  held.origin=preview.get_global_transform_with_canvas()*preview.size*.5
  held.target=get_global_transform_with_canvas()*(size*.5)
  held.time=0.0
 else:
  pile.location="counter"
  pile.physics_x=held.old_x
  pile.physics_y=held.old_y
  clear_hand()
  host.refresh()
  host.persist()

func clear_hand():
 if not held.is_empty() and is_instance_valid(held.source):
  held.source.dragging=false
  held.source.candidate=null
 held={}
 if is_instance_valid(preview): preview.queue_free()
 preview=null
 quantity=1

func apply_result(result: Dictionary):
 if not str(result.get("text","")).is_empty(): host.dialogue=result.text
 if result.get("settled",false): host.play_coin()
 host.refresh()
 host.persist()

func _process(delta: float):
 if host.game.get_instance_id()!=model_id:
  clear_hand()
  deliveries.clear()
  model_id=host.game.get_instance_id()
 var pointer=pointer_screen
 amount.visible=(hovered and contains_screen(pointer) and held.is_empty()) or not held.is_empty()
 amount.position=host.get_global_transform_with_canvas().affine_inverse()*pointer+Vector2(22,-28)
 amount.text=str(mini(quantity,host.game.cash_box_coins()))
 if not held.is_empty():
  var pile=host.game.cash_pile(str(held.uid))
  if pile.is_empty(): clear_hand(); return
  amount.text=str(pile.amount)
  held.time=float(held.time)+delta
  var point: Vector2=held.point
  if held.phase=="draw":
   var t=clampf(float(held.time)/.18,0,1)
   point=Vector2(held.origin).lerp(point,smoothstep(0,1,t))+Vector2(0,-18*sin(t*PI))
   if t>=1: held.phase="hold"
  elif held.phase=="deposit":
   var t=clampf(float(held.time)/.25,0,1)
   point=Vector2(held.origin).lerp(held.target,smoothstep(0,1,t))+Vector2(0,-24*sin(t*PI))
   preview.modulate.a=1-t*.65
   if t>=1:
    var uid=str(held.uid)
    clear_hand()
    apply_result(host.game.deposit_cash(uid))
    return
  preview.position=host.get_global_transform_with_canvas().affine_inverse()*point-preview.size*.5
 for pile in host.game.cash_piles.duplicate():
  if pile.owner=="player" and pile.get("location","")=="counter" and not host.game.pending_trade.is_empty() and host.game.pending_trade.seller and str(pile.get("payment_for",""))==str(host.game.pending_trade.uid):
   var uid=str(pile.uid)
   deliveries[uid]=float(deliveries.get(uid,.38))-delta
   var body=host.counter_place.bodies.get(uid)
   var resting=not is_instance_valid(body) or body.sleeping or body.linear_velocity.length()<25 or float(deliveries[uid])< -1.2
   if float(deliveries[uid])<=0 and resting:
    deliveries.erase(uid)
    apply_result(host.game.pay_cash_pile(uid))
    break
