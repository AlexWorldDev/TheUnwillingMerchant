extends Control
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw():
 var gold=Color("ddb267")
 draw_line(Vector2(-110,0),Vector2(-16,0),Color(gold,.57),1)
 draw_line(Vector2(16,0),Vector2(110,0),Color(gold,.57),1)
 draw_colored_polygon(PackedVector2Array([Vector2(0,-4),Vector2(4,0),Vector2(0,4),Vector2(-4,0)]),gold)
