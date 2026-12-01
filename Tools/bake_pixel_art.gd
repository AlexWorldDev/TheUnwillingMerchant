extends SceneTree
## Deterministic export onto the game's pixel grid; sources stay untouched.
func hard_alpha(image: Image):
 for y in range(image.get_height()):
  for x in range(image.get_width()):
   var c = image.get_pixel(x,y)
   c.a = 1.0 if c.a>=0.5 else 0.0
   image.set_pixel(x,y,c)

func atlas(source_path: String,target: String,cols: int,rows: int,pixels: int = 64):
 var source = Image.load_from_file(source_path)
 var output = Image.create(cols*pixels,rows*pixels,false,Image.FORMAT_RGBA8)
 var original_cell = Vector2i(source.get_size()/Vector2i(cols,rows))
 for i in range(cols*rows):
  var cell = source.get_region(Rect2i(Vector2i(i%cols,i/cols)*original_cell,original_cell))
  cell.resize(pixels,pixels,Image.INTERPOLATE_NEAREST)
  hard_alpha(cell)
  output.blit_rect(cell,Rect2i(0,0,pixels,pixels),Vector2i(i%cols,i/cols)*pixels)
 output.save_png(target)

func _initialize():
 atlas("res://assets/art/items.png","res://assets/pixel/items.png",4,3)
 atlas("res://assets/art/products.png","res://assets/pixel/products.png",4,4)
 atlas("res://assets/art/portraits.png","res://assets/pixel/portraits.png",3,2,128)
 # UI props use their alpha bounding box, centered within an actual64x64 tile.
 var props = Image.load_from_file("res://assets/art/world-props.png")
 var prop_size = Vector2i(props.get_size()/Vector2i(4,3))
 var bounds = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/world-props-bounds.json"))
 var prop_atlas = Image.create(256,192,false,Image.FORMAT_RGBA8)
 for i in range(12):
  var p = bounds[i]
  var sprite = props.get_region(Rect2i(Vector2i(i%4,i/4)*prop_size+Vector2i(p[0],p[1]),Vector2i(p[2],p[3])))
  var k: float = 58.0/maxi(sprite.get_width(),sprite.get_height())
  sprite.resize(maxi(1,roundi(sprite.get_width()*k)),maxi(1,roundi(sprite.get_height()*k)),Image.INTERPOLATE_NEAREST)
  hard_alpha(sprite)
  prop_atlas.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),Vector2i(i%4,i/4)*64+(Vector2i(64,64)-sprite.get_size())/2)
 prop_atlas.save_png("res://assets/pixel/world-props.png")
 var background = Image.load_from_file("res://assets/art/shop-clean.png")
 background.resize(800,500,Image.INTERPOLATE_NEAREST)
 background.save_png("res://assets/pixel/shop.png")
 # A manifest is supplied as the first user argument when new redraws finish.
 var args = OS.get_cmdline_user_args()
 if not args.is_empty():
  var jobs = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
  for job in jobs:
   atlas(job.path,"res://assets/pixel/variants/%s.png" % job.id,8,4)
   print("BAKED_64: ",job.id)
 print("PIXEL_BASE_EXPORTED")
 quit()
