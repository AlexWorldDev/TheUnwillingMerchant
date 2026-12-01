extends SceneTree
func _initialize():
 var image=Image.load_from_file("res://tests/overhead-dagger-screen.png")
 var factor=minf(image.get_width()/1600.0,image.get_height()/1000.0)
 var layout=Vector2(image.get_size())/factor
 var surface=Rect2i(Vector2(layout.x-500,112*layout.y/1000.0)*factor,Vector2(500,500)*factor)
 image.get_region(surface).save_png("res://tests/linen-inspection-preview.png")
 quit()
