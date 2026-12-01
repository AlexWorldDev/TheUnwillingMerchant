extends Control
const Storage = preload("res://scripts/storage.gd")
const Catalog = preload("res://scripts/catalog.gd")
signal inspect_item(uid: String)
signal changed
var game
var items: Array = []
var cols: int = 12
var rows: int = 8
var visible_rows: int = 8
var cell: int = 48
var editable: bool = true
var cells_by_uid: Dictionary = {}
var hover_cell = Vector2i(-1,-1)
var dragged: bool = false
var drag_icon: Control
var pixel_group: String = "storage"
var pixel_pitch: int = 2
var scroll_remainder: float = 0.0
func _process(delta):
 var settings=get_viewport().get_meta("visual_settings") if get_viewport().has_meta("visual_settings") else null
 var next_pitch=int(get_viewport().get_meta("art_pixel_pitch",2))
 if settings!=null:
  next_pitch=settings.pitch(pixel_group,next_pitch)
  var physical=cell*get_global_transform_with_canvas().get_scale().x
  settings.report(pixel_group,Vector2i.ONE*maxi(1,floori(physical/next_pitch)),physical*physical,true)
 if next_pitch!=pixel_pitch:
  pixel_pitch=next_pitch
  queue_redraw()
 if editable and get_viewport().gui_is_dragging() and get_parent() is ScrollContainer:
  scroll_during_drag(delta)

func scroll_during_drag(delta: float):
 var scroll: ScrollContainer=get_parent()
 var cursor=scroll.get_local_mouse_position()
 var direction=0
 if Rect2(Vector2(0,-24),scroll.size+Vector2(0,48)).has_point(cursor):
  if cursor.y<24:
   direction=-1
  elif cursor.y>scroll.size.y-24:
   direction=1
 if direction==0:
  scroll_remainder=0
  return
 scroll_remainder+=direction*240.0*delta
 var step=int(scroll_remainder)
 scroll.scroll_vertical+=step
 scroll_remainder-=step
func _ready():
 size = Vector2(cols,visible_rows)*cell
 custom_minimum_size = size
 mouse_filter = Control.MOUSE_FILTER_STOP
 focus_mode=Control.FOCUS_ALL if editable else Control.FOCUS_NONE
 clip_contents = true
 rebuild()
func rebuild():
 for child in get_children():
  child.queue_free()
 cells_by_uid.clear()
 for item in items:
  var points = Storage.shape(item.id,int(item.get("rotation",0)))
  var origin = Vector2i(int(item.get("grid_x",0)),int(item.get("grid_y",0)))
  cells_by_uid[item.uid] = points
  var extent = Storage.extent(points)
  var mask = preload("res://scripts/cell_mask.gd").new()
  mask.cells = points
  mask.cell = cell
  mask.position = Vector2(origin)*cell
  mask.size = Vector2(extent)*cell
  add_child(mask)
  var icon = preload("res://scripts/item_view.gd").new()
  icon.pixel_group=pixel_group
  icon.item = item
  icon.grid_rotation = int(item.get("rotation",0))
  icon.position = Vector2(2,2)
  icon.size = Vector2(extent)*cell-Vector2(4,4)
  icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
  mask.add_child(icon)
 queue_redraw()
func _draw():
 draw_rect(Rect2(Vector2.ZERO,Vector2(cols,visible_rows)*cell),Color(0.08,0.055,0.035,0.5))
 for item in items:
  for p in Storage.shape(item.id,int(item.get("rotation",0))):
   p += Vector2i(int(item.get("grid_x",0)),int(item.get("grid_y",0)))
   draw_rect(Rect2(Vector2(p)*cell+Vector2.ONE,Vector2.ONE*(cell-2)),Color(0.53,0.38,0.2,0.24))
 # Draw each shared edge once, one game pixel wide. Repeated rectangle borders
 # overlap at cell corners and can rasterize unevenly on the half-size canvas.
 var line_width=float(pixel_pitch)/get_global_transform_with_canvas().get_scale().x
 for x in range(cols+1):
  draw_line(Vector2(x*cell,0),Vector2(x*cell,visible_rows*cell),Color(0.65,0.49,0.28,0.8),line_width)
 for y in range(visible_rows+1):
  draw_line(Vector2(0,y*cell),Vector2(cols*cell,y*cell),Color(0.65,0.49,0.28,0.8),line_width)
 if get_viewport().gui_is_dragging() and hover_cell.x>=0:
  var data = get_viewport().gui_get_drag_data()
  if data is Dictionary and data.has("uid"):
   for item in items:
    if item.uid==data.uid:
     var valid = Storage.fits(items,item.id,hover_cell.x,hover_cell.y,int(data.rot),cols,rows,item.uid)
     for p in Storage.shape(item.id,int(data.rot)):
      draw_rect(Rect2(Vector2(p+hover_cell)*cell+Vector2.ONE,Vector2.ONE*(cell-2)),Color(0.3,0.7,0.3,0.35) if valid else Color(0.8,0.2,0.15,0.35))
func at_cell(p: Vector2i) -> Dictionary:
 for item in items:
  if p-Vector2i(int(item.get("grid_x",0)),int(item.get("grid_y",0))) in Storage.shape(item.id,int(item.get("rotation",0))):
   return item
 return {}

func cell_at(point: Vector2) -> Vector2i:
 return Vector2i(floori(point.x/cell),floori(point.y/cell))

func drop_origin(point: Vector2, data: Dictionary) -> Vector2i:
 return cell_at(point)-Vector2i(data.get("grab",Vector2i.ZERO))
func _gui_input(event: InputEvent):
 if event is InputEventMouseMotion:
  var entry = at_cell(cell_at(event.position))
  tooltip_text = Catalog.definition(entry.id).name if not entry.is_empty() else "Пустая ячейка"
  if not get_viewport().gui_is_dragging():
   hover_cell=cell_at(event.position)
  queue_redraw()
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and not dragged and not get_viewport().gui_is_dragging():
  var entry = at_cell(cell_at(event.position))
  if not entry.is_empty():
   inspect_item.emit(entry.uid)
func _get_drag_data(at_position: Vector2):
 if not editable:
  return null
 var entry = at_cell(cell_at(at_position))
 if entry.is_empty():
  return null
 var data={"uid":entry.uid,"id":entry.id,"rot":int(entry.get("rotation",0)),"source":get_instance_id(),"grab":cell_at(at_position)-Vector2i(entry.grid_x,entry.grid_y)}
 drag_icon=Control.new()
 drag_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 update_drag_preview(data)
 set_drag_preview(drag_icon)
 return data

func update_drag_preview(data: Dictionary):
 if not is_instance_valid(drag_icon):
  return
 var entry: Dictionary={}
 for item in items:
  if item.uid==data.uid:
   entry=item
   break
 if entry.is_empty():
  return
 for child in drag_icon.get_children():
  drag_icon.remove_child(child)
  child.queue_free()
 var physical_scale=get_global_transform_with_canvas().get_scale().abs()
 var extent=Storage.extent(Storage.shape(entry.id,int(data.rot)))
 drag_icon.size=Vector2(extent)*cell*physical_scale
 # Godot owns the preview root position. Offset its child so the grabbed cell
 # stays under the cursor, including after rotating an irregular footprint.
 var offset=-(Vector2(data.grab)+Vector2.ONE*0.5)*cell*physical_scale
 var preview=preload("res://scripts/item_view.gd").new()
 preview.pixel_group=pixel_group
 preview.item=entry
 preview.grid_rotation=int(data.rot)
 preview.position=offset+Vector2(2,2)*physical_scale
 preview.size=drag_icon.size-Vector2(4,4)*physical_scale
 drag_icon.add_child(preview)
func _can_drop_data(at_position: Vector2,data) -> bool:
 if not editable or not data is Dictionary or not data.has("uid") or data.get("source",0)!=get_instance_id():
  return false
 hover_cell = drop_origin(at_position,data)
 queue_redraw()
 for item in items:
  if item.uid==data.uid:
   return Storage.fits(items,item.id,hover_cell.x,hover_cell.y,int(data.rot),cols,rows,item.uid)
 return false
func _drop_data(at_position: Vector2,data):
 if not _can_drop_data(at_position,data):
  return
 var p = drop_origin(at_position,data)
 if game.move_stock(data.uid,p.x,p.y,int(data.rot)):
  rebuild()
  changed.emit()
func _input(event: InputEvent):
 if editable and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R and get_viewport().gui_is_dragging():
  var data = get_viewport().gui_get_drag_data()
  if data is Dictionary and data.has("uid") and data.get("source",0)==get_instance_id():
   var extent=Storage.extent(Storage.shape(data.id,int(data.rot)))
   data.grab=Vector2i(extent.y-1-data.grab.y,data.grab.x)
   data.rot = (int(data.rot)+1)%4
   update_drag_preview(data)
   queue_redraw()
   get_viewport().set_input_as_handled()
func _notification(what: int):
 if what==NOTIFICATION_DRAG_BEGIN:
  dragged = true
 elif what==NOTIFICATION_DRAG_END:
  clear_drag.call_deferred()
func clear_drag():
 dragged = false
 drag_icon=null
 hover_cell=Vector2i(-1,-1)
 scroll_remainder=0
 queue_redraw()
