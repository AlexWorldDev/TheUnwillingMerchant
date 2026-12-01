extends Button
## A small parchment calendar on a wooden shelf stand, rather than a HUD plaque.
const MONTHS = ["Листопад","Стужень","Зимовей","Снежень","Капель","Цветень","Травень","Светень","Жарень","Жатвень","Вересень","Туманник"]
var day: int = 1
var ink_font: Font

static func month_name(total_day: int) -> String:
 return MONTHS[posmod(int((total_day-1)/30),MONTHS.size())]

static func month_day(total_day: int) -> int:
 return posmod(total_day-1,30)+1

func silhouette() -> PackedVector2Array:
 var w=size.x
 var h=size.y
 return PackedVector2Array([Vector2(8,4),Vector2(w-18,4),Vector2(w-8,h-14),Vector2(w-2,h-8),Vector2(w-2,h-2),Vector2(2,h-2),Vector2(2,h-8),Vector2(8,h-14)])

func _ready():
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 tooltip_text="%s, %d" % [month_name(day),month_day(day)]
 for state in ["normal","hover","pressed","focus","disabled"]:
  add_theme_stylebox_override(state,StyleBoxEmpty.new())
 mouse_entered.connect(queue_redraw)
 mouse_exited.connect(queue_redraw)
 focus_entered.connect(queue_redraw)
 focus_exited.connect(queue_redraw)
 resized.connect(queue_redraw)

func _has_point(point: Vector2) -> bool:
 return Geometry2D.is_point_in_polygon(point,silhouette())

func _draw():
 if ink_font==null:
  return
 var w=size.x
 var h=size.y
 var outline=silhouette()
 var shadow=PackedVector2Array()
 for point in outline:
  shadow.append(point+Vector2(3,3))
 draw_colored_polygon(shadow,Color(0.05,0.025,0.01,0.55))
 draw_colored_polygon(outline,Color("69472c"))
 var page=PackedVector2Array([Vector2(8,4),Vector2(w-18,4),Vector2(w-13,h-13),Vector2(8,h-13)])
 draw_colored_polygon(page,Color("dfcc9c"))
 draw_polyline(page+PackedVector2Array([page[0]]),Color("9c794b"),1)
 for offset in [3,6]:
  draw_line(Vector2(9,h-13-offset),Vector2(w-15,h-13-offset),Color("c2a878"),1)
 draw_line(Vector2(12,30),Vector2(w-19,30),Color("af895a"),1)
 for x in [w*0.28,w*0.64]:
  draw_circle(Vector2(x,10),3,Color("68492e"))
  draw_line(Vector2(x,7),Vector2(x,15),Color("ba9360"),2)
 var month=month_name(day).to_upper()
 var month_width=ink_font.get_string_size(month,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
 draw_string(ink_font,Vector2((w-10-month_width)*0.5,26),month,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("765136"))
 var number=str(month_day(day))
 var number_size=46
 var number_width=ink_font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,number_size).x
 var baseline=(31+h-15)*0.5+(ink_font.get_ascent(number_size)-ink_font.get_descent(number_size))*0.5
 draw_string(ink_font,Vector2((w-10-number_width)*0.5,baseline),number,HORIZONTAL_ALIGNMENT_LEFT,-1,number_size,Color("65382b"))
 draw_line(Vector2(4,h-6),Vector2(w-4,h-6),Color("a87d43"),2)
 if is_hovered() or has_focus():
  draw_polyline(outline+PackedVector2Array([outline[0]]),Color(1.0,0.79,0.34,0.72),2)
