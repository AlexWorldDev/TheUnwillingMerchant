extends Control
## Pen drawings on the common leaves, rather than repeated on every good.
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw():
 var ink=Color("79512c")
 var diamond=PackedVector2Array([Vector2(33,5),Vector2(55,29),Vector2(33,53),Vector2(11,29),Vector2(33,5)])
 draw_polyline(diamond,ink,3)
 draw_polyline(PackedVector2Array([Vector2(9,153),Vector2(14,180),Vector2(53,180),Vector2(58,153),Vector2(43,164),Vector2(33,143),Vector2(23,164),Vector2(9,153)]),ink,3)
 draw_line(Vector2(15,186),Vector2(53,186),ink,3)
