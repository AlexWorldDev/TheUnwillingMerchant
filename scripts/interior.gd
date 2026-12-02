extends Node2D
## Installed furnishings occupy the same places used by the carpenter.
const R=preload("res://scripts/shop_renovation.gd")
const Art=preload("res://scripts/craft_art.gd")
var furnishings:Dictionary={}
var time=0.0
func _process(delta:float): time+=delta;queue_redraw()
func _draw():
 for id in R.SLOTS:
  var level=int(furnishings.get(id,0))
  if level==0: continue
  var area:Rect2=R.slot(id,level)
  var texture=Art.texture("furniture",id)
  var factor=minf(area.size.x/texture.get_width(),area.size.y/texture.get_height())
  var dimensions=texture.get_size()*factor
  var rect=Rect2(area.get_center()-dimensions*.5,dimensions)
  draw_texture_rect(texture,rect,false)
  if id=="lights":
   draw_circle(area.get_center(),72,Color(1,.58,.14,.035+sin(time*7)*.008))
   if level>1: draw_circle(area.get_center(),100,Color(1,.63,.18,.022))
  if id=="planters":
   for n in range(1,level): draw_texture_rect(texture,Rect2(rect.position+Vector2(0,n*91),rect.size),false)
  if level>1 and id in ["alchemy","kitchen"]:
   var flask=Art.texture("tools","flask")
   draw_texture_rect(flask,Rect2(area.position+Vector2(area.size.x*.65,-12),Vector2(23,35)),false)
 for level in range(1,int(furnishings.get("shelves",0))+1):
  var area=R.slot("shelves",level)
  draw_rect(Rect2(area.position+Vector2(0,5),area.size),Color("542e1b"))
  draw_line(area.position+Vector2(0,7),area.position+Vector2(area.size.x,7),Color("a6733c"),3)
  draw_texture_rect(Art.texture("furniture","board"),area,false)
