extends Control
var day: int = 1
var ink_font: Font
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw():
 if ink_font==null:
  return
 var offset=posmod(int((day-1)/30)*30,7)
 var rows=ceili((offset+30)/7.0)
 var cell=Vector2(size.x/7.0,(size.y-46.0)/rows)
 var headings=["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]
 for col in range(7):
  var width=ink_font.get_string_size(headings[col],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
  draw_string(ink_font,Vector2((col+0.5)*cell.x-width*0.5,26),headings[col],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("765136"))
 draw_line(Vector2(8,39),Vector2(size.x-8,39),Color("ac8956"),1)
 var today=preload("res://scripts/shop_calendar.gd").month_day(day)
 for index in range(30):
  var date=index+1
  var slot=index+offset
  var centre=Vector2((slot%7+0.5)*cell.x,46+(int(slot/7)+0.5)*cell.y)
  var number=str(date)
  var width=ink_font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
  draw_string(ink_font,centre+Vector2(-width*0.5,8),number,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("633e2d"))
  if date<today:
   draw_line(centre+Vector2(-17,8),centre+Vector2(16,-13),Color(0.45,0.23,0.15,0.38),2)
  elif date==today:
   draw_arc(centre+Vector2(0,-2),27,0.15,TAU+0.15,40,Color("934a36"),2)
