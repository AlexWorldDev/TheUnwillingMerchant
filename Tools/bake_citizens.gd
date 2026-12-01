extends SceneTree
func _initialize():
 for group in ["a","b"]:
  var source=Image.load_from_file("res://Tools/CitizensSource/citizens-"+group+".png")
  source.convert(Image.FORMAT_RGBA8)
  print("CITIZENS_SOURCE_ALPHA: ",group," corner ",source.get_pixel(0,0).a," size ",source.get_size())
  var pixels=source.get_data()
  for i in range(3,pixels.size(),4):
   pixels[i]=255 if pixels[i]>=128 else 0
  var image=Image.create_from_data(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8,pixels)
  var result=image.save_png("res://assets/detail/citizens-"+group+".png")
  if result!=OK:
   quit(1)
   return
 print("CITIZENS_BAKED: twelve new full-resolution individual portraits")
 quit()
