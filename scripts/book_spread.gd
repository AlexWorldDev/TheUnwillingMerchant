extends Control
## An opened, hand-bound ledger: leather boards, layered leaves and a sewn fold.
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 resized.connect(queue_redraw)

func _draw():
 var w=size.x
 var h=size.y
 var mid=w*0.5
 draw_rect(Rect2(9,16,w-7,h-7),Color(0.02,0.012,0.008,0.65))
 draw_rect(Rect2(0,7,w,h-14),Color("382219"))
 draw_rect(Rect2(7,12,w-14,h-25),Color("673d28"))
 draw_rect(Rect2(14,18,w-28,h-37),Color("98663b"),false,3)
 for inset in range(4):
  var bottom=h-15-inset*4
  draw_line(Vector2(34,bottom),Vector2(mid-15,bottom-6),Color("ad8b53"),2)
  draw_line(Vector2(mid+15,bottom-6),Vector2(w-34,bottom),Color("ad8b53"),2)
 var left=PackedVector2Array([Vector2(35,28),Vector2(mid-32,22),Vector2(mid-7,42),Vector2(mid-7,h-31),Vector2(mid-32,h-39),Vector2(34,h-28)])
 var right=PackedVector2Array([Vector2(mid+7,42),Vector2(mid+32,22),Vector2(w-35,28),Vector2(w-34,h-28),Vector2(mid+32,h-39),Vector2(mid+7,h-31)])
 draw_colored_polygon(left,Color("dfc997"))
 draw_colored_polygon(right,Color("d8c08b"))
 for offset in [0,4,8]:
  draw_line(Vector2(27+offset,35),Vector2(26+offset,h-34),Color("b39663"),1)
  draw_line(Vector2(w-27-offset,35),Vector2(w-26-offset,h-34),Color("b39663"),1)
 var rng=RandomNumberGenerator.new()
 rng.seed=9042
 for i in range(470):
  var x=rng.randf_range(45,w-45)
  if absf(x-mid)<30:
   continue
  var y=rng.randf_range(42,h-45)
  draw_line(Vector2(x,y),Vector2(x+rng.randf_range(3,16),y),Color(0.32,0.19,0.08,0.045),1)
 # Parallel shades make a recessed gutter without laying ink across either leaf.
 for x in range(28):
  var opacity=(1.0-float(x)/28.0)*0.25
  draw_line(Vector2(mid-x,42),Vector2(mid-x,h-34),Color(0.23,0.13,0.06,opacity),2)
  draw_line(Vector2(mid+x,42),Vector2(mid+x,h-34),Color(0.23,0.13,0.06,opacity),2)
 draw_line(Vector2(mid,44),Vector2(mid,h-34),Color("624328"),2)
 for y in range(137,int(h)-60,148):
  for x in [11.0,w-27.0]:
   draw_rect(Rect2(x,y,16,48),Color("43291d"))
   draw_line(Vector2(x+2,y+5),Vector2(x+14,y+41),Color("ba8b54"),2)
   draw_line(Vector2(x+14,y+5),Vector2(x+2,y+41),Color("ba8b54"),2)
  draw_line(Vector2(mid-4,y+15),Vector2(mid+4,y+25),Color("b99c67"),2)
 # Faint worn corners and pen rests, kept out of the writing area.
 for p in [Vector2(55,47),Vector2(w-55,47),Vector2(58,h-45),Vector2(w-58,h-45)]:
  draw_circle(p,15,Color(0.35,0.20,0.08,0.055))
 draw_line(Vector2(80,123),Vector2(170,125),Color(0.25,0.12,0.06,0.14),1)
