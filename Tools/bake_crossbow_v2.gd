extends SceneTree
func _initialize():
 var source=Image.load_from_file("res://Tools/InspectionSource/crossbow-v2.png")
 var tile=Vector2i(source.get_size()/Vector2i(8,4))
 var frames: Array[Image]=[]
 for i in range(32):
  var image=source.get_region(Rect2i(Vector2i(i%8,i/8)*tile,tile))
  image.convert(Image.FORMAT_RGBA8)
  var bytes=image.get_data()
  for offset in range(3,bytes.size(),4):
   bytes[offset]=255 if bytes[offset]>=128 else 0
  image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,bytes)
  frames.append(image)
 for pixels in [192,64]:
  var output=Image.create(pixels*8,pixels*4,false,Image.FORMAT_RGBA8)
  for i in range(32):
   var image=frames[i].duplicate()
   image.resize(pixels,pixels,Image.INTERPOLATE_NEAREST)
   output.blit_rect(image,Rect2i(Vector2i.ZERO,Vector2i.ONE*pixels),Vector2i(i%8,i/8)*pixels)
  output.save_png("res://Tools/InspectionSource/crossbow-v2-%d.png" % pixels)
 var board=Image.create(192*4,192*2,false,Image.FORMAT_RGBA8)
 board.fill(Color("d8c08b"))
 for i in range(8):
  var image=frames[i].duplicate()
  image.resize(192,192,Image.INTERPOLATE_NEAREST)
  board.blend_rect(image,Rect2i(0,0,192,192),Vector2i(i%4,i/4)*192)
 board.save_png("res://tests/crossbow-v2-preview.png")
 print("CROSSBOW_V2_STAGED: 32 complete states at192 and64")
 quit()
