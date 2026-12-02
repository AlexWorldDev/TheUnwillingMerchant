extends SceneTree
const GROUPS={"tools":["bowl","mortar","spoon","pestle","flask","hammer","bellows","mold","plate"],"ingredients":["herb","flower","root","mushroom","vegetable","grain","honey","oil","milk","wax","salt","bottle"],"furniture":["sign","rug","rack","lights","alchemy","kitchen","planters","supplies","board"]}
func _initialize():
 var failures=0
 for group in GROUPS:
  var image=Image.new()
  if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/detail/craft-%s-v1.png" % group))!=OK:
   failures+=1;push_error("Missing crafting source: "+group);continue
  image.convert(Image.FORMAT_RGBA8)
  var grid=Vector2i(4,3) if group=="ingredients" else Vector2i(3,3)
  var cell=Vector2i(image.get_width()/grid.x,image.get_height()/grid.y)
  var folder="res://assets/detail/crafting/"+group
  DirAccess.make_dir_recursive_absolute(folder)
  for i in range(GROUPS[group].size()):
   var part=image.get_region(Rect2i(Vector2i(i%grid.x,int(i/grid.x))*cell,cell))
   var pixels=part.get_data()
   var empty=0
   for n in range(3,pixels.size(),4):
    if pixels[n]<32: pixels[n]=0;empty+=1
   if empty<cell.x*cell.y*.04:
    print("CRAFT_ART_OPAQUE: ",group," ",GROUPS[group][i]);failures+=1;continue
   part=Image.create_from_data(cell.x,cell.y,false,Image.FORMAT_RGBA8,pixels)
   var bounds=part.get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO,cell))
   part=part.get_region(bounds)
   if maxi(part.get_width(),part.get_height())>512:
    var factor=512.0/maxi(part.get_width(),part.get_height())
    part.resize(roundi(part.get_width()*factor),roundi(part.get_height()*factor),Image.INTERPOLATE_LANCZOS)
   part.save_png(folder+"/"+GROUPS[group][i]+".png")
 print("CRAFT_ART_BAKE: failures=",failures)
 quit(1 if failures>0 else 0)
