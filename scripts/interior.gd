extends Node2D
## Visible, cumulative furniture changes layered into the fixed shop scene.
var furnishings: Dictionary = {}

func _draw():
 var rug_level: int = int(furnishings.get("rug",0))
 if rug_level>0:
  var rug = PackedVector2Array([Vector2(382,907),Vector2(1019,907),Vector2(1092,994),Vector2(307,994)])
  draw_colored_polygon(rug,Color("662d2c") if rug_level==1 else Color("3d4b45"))
  draw_polyline(rug+PackedVector2Array([rug[0]]),Color("ba9053"),4)
  for x in range(383,1030,50):
   var diamond = PackedVector2Array([Vector2(x,943),Vector2(x+20,925),Vector2(x+40,943),Vector2(x+20,968)])
   draw_polyline(diamond+PackedVector2Array([diamond[0]]),Color("b78a51"),2)
  for x in range(330,1070,12):
   draw_line(Vector2(x,991),Vector2(x-4,999),Color("b78a51"),2)
 var shelf_level: int = int(furnishings.get("shelves",0))
 if shelf_level>0:
  for y in [844,951]:
   draw_rect(Rect2(510,y,565,7),Color("8b5733"))
   draw_line(Vector2(510,y+2),Vector2(1075,y+2),Color("bb8852"),2)
  for x in [506,1075]:
   draw_rect(Rect2(x,754,5,204),Color("75472d"))
  for i in range(shelf_level):
   draw_circle(Vector2(514+i*13,752),3,Color("cfa96b"))
 if int(furnishings.get("sign",0))>0:
  draw_rect(Rect2(20,16,451,115),Color("5c3925"),false,5)
  for x in [23,466]:
   draw_circle(Vector2(x,21),5,Color("c7a06a"))
   draw_circle(Vector2(x,126),5,Color("c7a06a"))
