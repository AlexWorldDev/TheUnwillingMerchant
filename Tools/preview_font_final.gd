extends SceneTree
func _initialize():
 var image=Image.load_from_file("res://tests/uniform-final-screen.png")
 var factor=minf(image.get_width()/1600.0,image.get_height()/1000.0)
 var offset=(Vector2(image.get_size())-Vector2(1600,1000)*factor)*0.5
 var title=Rect2i(offset+Vector2(27,23)*factor,Vector2(435,101)*factor)
 image.get_region(title).save_png("res://tests/font-final-title.png")
 var dialogue=Rect2i(offset+Vector2(465,624)*factor,Vector2(638,116)*factor)
 image.get_region(dialogue).save_png("res://tests/font-final-dialogue.png")
 quit()
