extends SceneTree
func _initialize():
 var shop=load("res://scripts/shop.gd")
 var debug=load("res://scripts/town_debug_panel.gd")
 print("PARSED ",shop!=null," ",debug!=null)
 quit()
