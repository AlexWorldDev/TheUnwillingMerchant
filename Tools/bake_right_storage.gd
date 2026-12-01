extends SceneTree
## Composite only the generated cabinet interior; keep the rest pixel-identical.
const PATCH=Rect2i(1078,654,407,343)
func _initialize():
 var background=Image.load_from_file("res://assets/detail/shop.png")
 var generated=Image.load_from_file("res://Tools/RightStorageSource/right-storage-generated.png")
 if generated.get_size()!=background.get_size():
  push_error("The cabinet edit must match the original background size")
  quit(1)
  return
 background.blit_rect(generated,PATCH,PATCH.position)
 var result=background.save_png("res://assets/detail/shop-right-storage.png")
 print("RIGHT_STORAGE_BAKED: ",background.get_size(),"; changed rectangle ",PATCH)
 quit(0 if result==OK else 1)
