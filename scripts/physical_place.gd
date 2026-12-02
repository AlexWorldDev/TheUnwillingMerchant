extends Control
## An isolated physics world at native display resolution, placed in the shop.
signal inspect_item(uid: String)
signal changed
const Shapes=preload("res://scripts/physical_items.gd")
const Body=preload("res://scripts/physical_item.gd")
var host: Control
var kind: String = "shelf"
var game
var bodies: Dictionary={}
var viewport: SubViewport
var display: TextureRect
var bounds_overlay: Control
var middle: StaticBody2D
var walls: Array=[]
var model_id: int = 0
var candidate: RigidBody2D
var pressed_at=Vector2.ZERO
var grabbed_at=Vector2.ZERO
var dragging: bool = false
var save_timer: float = 0
var dirty: bool = false
var shelf_level: int = -1

func _ready():
 mouse_filter=Control.MOUSE_FILTER_STOP
 focus_mode=Control.FOCUS_ALL
 clip_contents=true
 mouse_exited.connect(clear_highlights)
 viewport=SubViewport.new()
 viewport.world_2d=World2D.new()
 viewport.transparent_bg=true
 viewport.disable_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
 add_child(viewport)
 display=TextureRect.new()
 display.texture=viewport.get_texture()
 display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.mouse_filter=Control.MOUSE_FILTER_IGNORE
 display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var pixels=ShaderMaterial.new()
 pixels.shader=preload("res://scripts/physical_pixels.gdshader")
 display.material=pixels
 add_child(display)
 bounds_overlay=preload("res://scripts/physics_bounds.gd").new()
 bounds_overlay.name="PhysicsBounds"
 bounds_overlay.place=self
 add_child(bounds_overlay)
 resized.connect(update_geometry)
 update_geometry()

func wall(rect: Rect2,one_way: bool=false) -> StaticBody2D:
 var body=StaticBody2D.new()
 body.collision_layer=2
 body.collision_mask=1
 var collision=CollisionShape2D.new()
 var shape=RectangleShape2D.new()
 shape.size=rect.size
 collision.shape=shape
 collision.position=rect.get_center()
 collision.one_way_collision=one_way
 collision.one_way_collision_margin=3
 body.add_child(collision)
 viewport.add_child(body)
 return body

func update_geometry():
 if not is_instance_valid(viewport):
  return
 for body in walls:
  body.queue_free()
 walls.clear()
 walls.append(wall(Rect2(-14,-14,14,size.y+28)))
 walls.append(wall(Rect2(size.x,-14,14,size.y+28)))
 walls.append(wall(Rect2(0,-14,size.x,14)))
 walls.append(wall(Rect2(0,size.y,size.x,14)))
 if is_instance_valid(middle):
  middle.queue_free()
 middle=null
 if kind=="shelf":
  middle=wall(Rect2(0,size.y*.46,size.x,5),true)
 elif kind=="alcove" and game!=null:
  for level in range(1,int(game.furnishings.shelves)+1):
   walls.append(wall(Rect2(0,size.y*(1-.25*level),size.x,6),true))
 for body in bodies.values():
  if body.item.has("physics_x") and not body.held:
   body.position=bounded(Vector2(float(body.item.physics_x)*size.x,float(body.item.physics_y)*size.y),body.geometry,body.rotation)
 display.size=size
 bounds_overlay.size=size
 update_pixels()

func update_pixels():
 var physical=size*get_global_transform_with_canvas().get_scale().abs()
 viewport.size=Vector2i(physical.round()).max(Vector2i.ONE)
 var ratio=Vector2(viewport.size)/size
 viewport.canvas_transform=Transform2D(Vector2(ratio.x,0),Vector2(0,ratio.y),Vector2.ZERO)
 var group="counter" if kind=="counter" else "storage"
 var pitch=host.visual_settings.pitch(group,2)
 display.material.set_shader_parameter("pitch",float(pitch))
 host.visual_settings.report(group,Vector2i(physical/float(pitch)),physical.x*physical.y)

func entries() -> Array:
 var found: Array=[]
 for item in game.stock:
  if item.get("location","shelf")==kind:
   found.append(item)
 if kind=="counter" and game.visitor.get("type","")=="seller" and host.customer_ready():
  for offer in game.visitor.get("offers",[]):
   found.append(offer.item)
 for item in host.debug_goods:
  if item.get("location","counter")==kind:
   found.append(item)
 if kind=="counter":
  for pile in game.cash_piles:
   if pile.get("location","")=="counter" and not pile.get("in_transit",false): found.append(pile)
 return found

func synchronize():
 if game==null or not is_instance_valid(viewport):
  return
 if shelf_level!=int(game.furnishings.shelves):
  shelf_level=int(game.furnishings.shelves)
  update_geometry()
 if model_id!=game.get_instance_id():
  clear_bodies()
  model_id=game.get_instance_id()
 var wanted: Dictionary={}
 for item in entries():
  wanted[str(item.uid)]=item
 for uid in bodies.keys():
  if not wanted.has(uid):
   remove_body(uid)
 for uid in wanted:
  var item: Dictionary=wanted[uid]
  var data=Shapes.geometry(item)
  if bodies.has(uid) and bodies[uid].geometry.texture!=data.texture:
   bodies[uid].keep_pose(size)
   remove_body(uid)
  if bodies.has(uid):
   bodies[uid].item=item
   bodies[uid].owned=is_owned(uid)
   continue
  var body=Body.new()
  body.name="Item_"+uid
  body.item=item
  body.geometry=data
  body.owned=is_owned(uid)
  var number=wanted.keys().find(uid)
  var position_hint=Vector2(size.x*(.09+float(posmod(number*3,11))*.075),size.y*(.18 if number%2==0 or kind=="counter" else .68))
  if item.has("physics_x"):
   position_hint=Vector2(float(item.physics_x)*size.x,float(item.get("physics_y",.2))*size.y)
  var angle=float(item.get("physics_angle",0))
  if not item.has("physics_x") or item.get("physics_migrated",false):
   position_hint=free_start(data,position_hint,angle)
   item.erase("physics_migrated")
  body.position=bounded(position_hint,data,angle)
  body.rotation=float(item.get("physics_angle",0))
  body.linear_velocity=Vector2(float(item.get("physics_vx",0))*size.x,float(item.get("physics_vy",0))*size.y)
  body.angular_velocity=float(item.get("physics_spin",.15 if number%2==0 else -.15))
  viewport.add_child(body)
  bodies[uid]=body
  body.keep_pose(size)

func is_owned(uid: String) -> bool:
 if not game.cash_pile(uid).is_empty(): return true
 if host.debug_item(uid)!=null:
  return true
 for item in game.stock:
  if str(item.uid)==uid:
   return true
 return false

func free_start(data: Dictionary,hint: Vector2,angle: float) -> Vector2:
 var occupied: Array[Rect2]=[]
 for body in bodies.values():
  if not body.held:
   occupied.append((Transform2D(body.rotation,body.position)*Rect2(-body.geometry.size*.5,body.geometry.size)).grow(1))
 var bounds=Transform2D(angle,Vector2.ZERO)*Rect2(-data.size*.5,data.size)
 var half=bounds.size*.5
 var candidate=bounded(hint,data,angle)
 var free=true
 for rect in occupied:
  if rect.intersects(Rect2(candidate-half,half*2)):
   free=false
   break
 if kind=="shelf" and candidate.y-half.y<size.y*.46+5 and candidate.y+half.y>size.y*.46:
  free=false
 if free:
  return candidate
 for bay in range(2 if kind=="shelf" else 1):
  var top=0.0 if bay==0 else size.y*.46+6
  var bottom=size.y*.46 if kind=="shelf" and bay==0 else size.y
  for y in range(ceili(top+half.y+2),floori(bottom-half.y),8):
   for x in range(ceili(half.x+2),floori(size.x-half.x),10):
    var rect=Rect2(Vector2(x,y)-half,half*2).grow(1)
    var blocked=false
    for prior in occupied:
     if prior.intersects(rect):
      blocked=true
      break
    if not blocked:
     return Vector2(x,y)
 # A legacy overfull cupboard keeps every possession; the solver settles it.
 return candidate

func remove_body(uid: String):
 if bodies.has(uid):
  var body=bodies[uid]
  bodies.erase(uid)
  if candidate==body:
   candidate=null
  viewport.remove_child(body)
  body.queue_free()

func clear_bodies():
 for uid in bodies.keys():
  remove_body(uid)

func bounded(point: Vector2,data: Dictionary,angle: float=0) -> Vector2:
 var half: Vector2=data.size*.5
 var reach=Vector2(absf(cos(angle))*half.x+absf(sin(angle))*half.y,absf(sin(angle))*half.x+absf(cos(angle))*half.y)+Vector2.ONE
 return point.clamp(reach,(size-reach).max(reach))

func at_point(point: Vector2) -> RigidBody2D:
 var ordered=bodies.values()
 ordered.reverse()
 for body in ordered:
  if not body.held and body.opaque_at(point):
   return body
 return null

func _has_point(point: Vector2) -> bool:
 # Empty air in a tall physics tray must not swallow clicks on the shop.
 # Drops are routed by the held source, independently of GUI hit testing.
 return dragging or (Rect2(Vector2.ZERO,size).has_point(point) and not host.physical_point_obscured(get_global_transform_with_canvas()*point) and at_point(point)!=null)

func clear_highlights():
 for body in bodies.values():
  body.highlight(false)
 tooltip_text=""

func _gui_input(event: InputEvent):
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    candidate=at_point(event.position)
    pressed_at=event.position
    dragging=false
    if candidate!=null:
     grabbed_at=candidate.to_local(event.position)
     grab_focus()
     if candidate.item.get("currency",false):
      dragging=true
      host.start_physical_drag(self,candidate,grabbed_at)
   else:
    if dragging:
     host.finish_physical_drag(self,get_global_transform_with_canvas()*event.position)
    elif is_instance_valid(candidate):
     inspect_item.emit(str(candidate.item.uid))
    candidate=null
    dragging=false
   accept_event()
  elif dragging and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   host.rotate_physical_drag(PI/12.0*(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
   accept_event()
 elif event is InputEventMouseMotion:
  if is_instance_valid(candidate) and not dragging and event.position.distance_to(pressed_at)>5:
   dragging=true
   host.start_physical_drag(self,candidate,grabbed_at)
  if dragging:
   host.move_physical_drag(get_global_transform_with_canvas()*event.position)
  else:
   var hover=at_point(event.position)
   for body in bodies.values():
    body.highlight(body==hover)
   tooltip_text=(str(hover.item.amount)+" монет" if hover.item.get("currency",false) else preload("res://scripts/catalog.gd").definition(hover.item.id).name) if hover!=null else ""
   mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!=null else Control.CURSOR_ARROW

func _input(event: InputEvent):
 if dragging and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
  host.rotate_physical_drag(PI*.5)
  get_viewport().set_input_as_handled()

func _physics_process(delta: float):
 for body in bodies.values():
  if body.held:
   continue
  if not body.sleeping:
   dirty=true
  body.keep_pose(size)
 save_timer+=delta
 if dirty and save_timer>1:
  save_timer=0
  dirty=false
  changed.emit()

func _process(_delta):
 update_pixels()

func plan_spots(batch: Array) -> Array:
 var reserved: Array[Rect2]=[]
 var poses: Array=[]
 var edges:Array=[0.0,size.y]
 if kind=="shelf": edges=[0.0,size.y*.46,size.y]
 elif kind=="alcove" and game!=null:
  for level in range(1,int(game.furnishings.shelves)+1): edges.append(size.y*(1-.25*level))
  edges.sort()
 for item in batch:
  var data=Shapes.geometry(item)
  var placed=false
  for bay in range(edges.size()-1):
   var top=float(edges[bay])+(6 if bay>0 else 0)
   var bottom=float(edges[bay+1])
   for y in range(ceili(top+data.size.y*.5+2),floori(bottom-data.size.y*.5-1),10):
    for x in range(ceili(data.size.x*.5+2),floori(size.x-data.size.x*.5-1),12):
     var centre=Vector2(x,y)
     var rect=Rect2(centre-data.size*.5,data.size).grow(1)
     var blocked=false
     for prior in reserved:
      if prior.intersects(rect):
       blocked=true
       break
     if blocked:
      continue
     var query=PhysicsShapeQueryParameters2D.new()
     var shape=RectangleShape2D.new()
     shape.size=rect.size
     query.shape=shape
     query.transform=Transform2D(0,centre)
     query.collision_mask=1
     if viewport.world_2d.direct_space_state.intersect_shape(query,1).is_empty():
      reserved.append(rect)
      poses.append(centre)
      placed=true
      break
    if placed:
     break
   if placed:
    break
  if not placed:
   return []
 return poses

func commit_spots(batch: Array,poses: Array):
 for i in range(batch.size()):
  batch[i].location=kind
  batch[i].physics_x=poses[i].x/size.x
  batch[i].physics_y=poses[i].y/size.y
  batch[i].physics_angle=0.0

func reserve_spots(batch: Array) -> bool:
 var poses=plan_spots(batch)
 if poses.size()!=batch.size():
  return false
 commit_spots(batch,poses)
 return true
