extends SceneTree
func _initialize():
 var image = Image.load_from_file("res://assets/art/world-props.png")
 var cell = Vector2i(image.get_size()/Vector2i(4,3))
 var rows: Array = []
 for i in range(12):
  var lo = cell
  var hi = Vector2i.ZERO
  var origin = Vector2i(i%4,i/4)*cell
  for y in range(cell.y):
   for x in range(cell.x):
    if image.get_pixelv(origin+Vector2i(x,y)).a>0.25:
     lo.x=mini(lo.x,x)
     lo.y=mini(lo.y,y)
     hi.x=maxi(hi.x,x)
     hi.y=maxi(hi.y,y)
  var rect = Rect2i(lo,hi-lo+Vector2i.ONE).grow(7).intersection(Rect2i(Vector2i.ZERO,cell))
  rows.append([rect.position.x,rect.position.y,rect.size.x,rect.size.y])
 var file=FileAccess.open("res://assets/art/world-props-bounds.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(rows))
 print(rows)
 quit()
