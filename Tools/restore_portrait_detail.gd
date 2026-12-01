extends SceneTree
## Restore the six full-resolution portraits; keep source artwork untouched.
func _initialize():
 DirAccess.make_dir_recursive_absolute("res://assets/detail")
 var image=Image.load_from_file("res://assets/art/portraits.png")
 image.convert(Image.FORMAT_RGBA8)
 var pixels=image.get_data()
 # Match the existing cutouts: the source's faint painted backdrop is not
 # part of the people. Do this at source resolution, before any resizing.
 for offset in range(3,pixels.size(),4):
  pixels[offset]=255 if pixels[offset]>=128 else 0
 image=Image.create_from_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels)
 var result=image.save_png("res://assets/detail/portraits.png")
 if result!=OK:
  push_error("Could not restore detailed portraits")
  quit(1)
  return
 print("PORTRAIT_DETAIL_RESTORED: ",image.get_size(),"; six 512×512 portraits, no downsampling")
 quit()
