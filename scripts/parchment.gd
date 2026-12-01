extends Control
## A physical sheet of parchment rather than a contemporary UI panel.
var dark: bool = false
var salt: int = 13

func _ready():
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 resized.connect(queue_redraw)

func _draw():
 var w = size.x
 var h = size.y
 var points = PackedVector2Array([Vector2(8,3),Vector2(w*.23,6),Vector2(w*.45,2),Vector2(w*.7,5),Vector2(w-7,1),Vector2(w-2,h*.2),Vector2(w-6,h*.53),Vector2(w-1,h-10),Vector2(w*.8,h-4),Vector2(w*.55,h-7),Vector2(w*.3,h-3),Vector2(3,h-8),Vector2(6,h*.71),Vector2(2,h*.4)])
 var shadow = PackedVector2Array()
 for point in points:
  shadow.append(point+Vector2(5,8))
 draw_colored_polygon(shadow,Color(0.04,0.025,0.015,0.65))
 draw_colored_polygon(points,Color("37291e") if dark else Color("d6bd87"))
 var rng = RandomNumberGenerator.new()
 rng.seed = salt
 for i in range(int(w*h/700)):
  var p = Vector2(rng.randf_range(12,w-12),rng.randf_range(12,h-12))
  draw_line(p,p+Vector2(rng.randf_range(2,13),0),Color(0.25,0.12,0.05,0.045),2)
 draw_polyline(points+PackedVector2Array([points[0]]),Color("9a7447"),2)
 draw_rect(Rect2(14,14,w-28,h-28),Color(0.48,0.28,0.13,0.28),false,2)
 for p in [Vector2(19,19),Vector2(w-19,19),Vector2(19,h-19),Vector2(w-19,h-19)]:
  draw_circle(p,2,Color("87603b"))
