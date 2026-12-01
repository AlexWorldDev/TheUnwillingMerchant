extends SceneTree
const T=preload("res://scripts/town_simulation.gd")
func _initialize():
 var t=T.create(123)
 print(T.summary(t))
 T.tick(t,20)
 print(T.summary(t))
 quit()
