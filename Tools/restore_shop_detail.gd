extends SceneTree
## Keep the original background and native prop detail; pixelation is runtime-only.
func _initialize():
 DirAccess.make_dir_recursive_absolute("res://assets/detail")
 var background=Image.load_from_file("res://assets/art/shop-clean.png")
 background.save_png("res://assets/detail/shop.png")
 var original=Image.load_from_file("res://assets/art/world-props.png")
 var cell=Vector2i(original.get_size()/Vector2i(4,3))
 var bounds=JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/world-props-bounds.json"))
 var output=Image.create(1536,1152,false,Image.FORMAT_RGBA8)
 for i in range(12):
  var b=bounds[i]
  var sprite=original.get_region(Rect2i(Vector2i(i%4,i/4)*cell+Vector2i(b[0],b[1]),Vector2i(b[2],b[3])))
  # The source has faint background alpha. Remove it at native resolution,
  # matching the existing prop cutouts without throwing away their detail.
  var pixels=sprite.get_data()
  for p in range(3,pixels.size(),4):
   pixels[p]=255 if pixels[p]>=128 else 0
  sprite=Image.create_from_data(sprite.get_width(),sprite.get_height(),false,Image.FORMAT_RGBA8,pixels)
  var origin=Vector2i(i%4,i/4)*384+(Vector2i(384,384)-sprite.get_size())/2
  output.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),origin)
 output.save_png("res://assets/detail/world-props.png")
 print("SHOP_DETAIL_RESTORED: background ",background.get_size(),", props 384px cells, no source downsampling")
 quit()
