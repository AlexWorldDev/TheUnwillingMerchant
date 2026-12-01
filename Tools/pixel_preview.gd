extends SceneTree
func _initialize():
 for name in ["shop-screen","storage-grid-screen","pixel-items-overview"]:
  var image=Image.load_from_file("res://tests/%s.png" % name)
  image.resize(image.get_width()*2,image.get_height()*2,Image.INTERPOLATE_NEAREST)
  image.save_png("res://Tools/Previews/%s-x2.png" % name)
 quit()
