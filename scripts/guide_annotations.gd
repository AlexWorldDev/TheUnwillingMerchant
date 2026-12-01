extends Control
## Only the handbook reveals these labels; customer inspection stays visual.
var target: Control
var notes: Array=[]

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_delta):
 queue_redraw()

func _draw():
 if not is_instance_valid(target) or not is_instance_valid(target.picture):
  return
 var mapping=get_global_transform_with_canvas().affine_inverse()*target.picture.get_global_transform_with_canvas()
 for note in notes:
  var pin: Vector2=mapping*(target.picture.size*note.point)
  var rect: Rect2=note.rect
  var from_left: bool=rect.get_center().x<size.x*0.5
  var start=Vector2(rect.end.x if from_left else rect.position.x,rect.get_center().y)
  var elbow=Vector2(start.x+(14 if from_left else -14),start.y)
  draw_polyline(PackedVector2Array([start,elbow,pin]),note.color,2.0,false)
  draw_circle(pin,4,note.color)
  draw_circle(pin,1.5,Color("e7d1a0"))
