extends Control
## Release-build debug drawing, sourced from the actual physics shapes.
const WALL=Color(.15,.80,1,.95)
const PLATFORM=Color(1,.68,.12,.95)
const ITEM=Color(.34,1,.51,.90)
static var contours: Dictionary={}
var place: Control

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 visible=place.host.visual_settings.show_physics_bounds

func _process(_delta):
 visible=place.host.visual_settings.show_physics_bounds
 if visible:
  queue_redraw()

func _draw():
 # Inner wall edges stay visible even though the wall mass is outside the tray.
 draw_rect(Rect2(Vector2.ONE,place.size-Vector2.ONE*2),WALL,false,2)
 for wall in place.walls:
  if is_instance_valid(wall):
   var platform=false
   for child in wall.get_children():
    if child is CollisionShape2D and child.one_way_collision: platform=true
   draw_collisions(wall,PLATFORM if platform else WALL)
 if is_instance_valid(place.middle):
  draw_collisions(place.middle,PLATFORM)
  var y=place.size.y*.46
  for x in range(12,int(place.size.x)-12,40):
   draw_polyline(PackedVector2Array([Vector2(x-4,y-7),Vector2(x,y-12),Vector2(x+4,y-7)]),PLATFORM,1)
 for body in place.bodies.values():
  if body.held:
   continue
  draw_collisions(body,ITEM,false)
  var data: Dictionary=body.geometry
  var key=data.texture.get_instance_id()
  if not contours.has(key):
   var bitmap=BitMap.new()
   bitmap.create_from_image_alpha(data.image,.35)
   contours[key]=bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO,data.image.get_size()),.1)
  for contour in contours[key]:
   var points=PackedVector2Array()
   for point in contour:
    points.append(body.transform*((point-Vector2(data.image.get_size())*.5)*data.factor))
   if points.size()>2:
    points.append(points[0])
    draw_polyline(points,ITEM,1)

func draw_collisions(body: Node2D,color: Color,outline: bool=true):
 for child in body.get_children():
  if not child is CollisionShape2D or not child.shape is RectangleShape2D:
   continue
  var half=child.shape.size*.5
  var mapping=body.transform*child.transform
  var corners=PackedVector2Array([mapping*Vector2(-half.x,-half.y),mapping*Vector2(half.x,-half.y),mapping*half,mapping*Vector2(-half.x,half.y)])
  draw_colored_polygon(corners,Color(color,.10 if not outline else .22))
  if outline:
   corners.append(corners[0])
   draw_polyline(corners,color,2)
