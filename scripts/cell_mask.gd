extends Control
var cells: Array[Vector2i] = []
var cell: int = 48
func _ready():
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 clip_children = CanvasItem.CLIP_CHILDREN_ONLY
func _draw():
 for p in cells:
  draw_rect(Rect2(Vector2(p)*cell,Vector2.ONE*cell),Color.WHITE)
