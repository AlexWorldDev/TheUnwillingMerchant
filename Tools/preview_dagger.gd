extends SceneTree
func _initialize():
 var image=Image.load_from_file("res://tests/dagger-counter-screen.png")
 var factor=minf(image.get_width()/1600.0,image.get_height()/1000.0)
 var offset=(Vector2(image.get_size())-Vector2(1600,1000)*factor)*0.5
 var counter=Rect2i(offset+Vector2(465,480)*factor,Vector2(425,150)*factor)
 image.get_region(counter).save_png("res://tests/dagger-two-cells-preview.png")
 quit()
