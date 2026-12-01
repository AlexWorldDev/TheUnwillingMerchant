extends SceneTree
func _initialize():
 var image=Image.load_from_file("res://Tools/PixelSource/linen-table.png")
 image.resize(256,256,Image.INTERPOLATE_NEAREST)
 image.save_png("res://assets/pixel/inspection-table.png")
 quit()
