extends SceneTree
const Catalog = preload("res://scripts/catalog.gd")
const Sprites = preload("res://scripts/pixel_sprites.gd")
var failed: int = 0
var cells_checked: int = 0
func check(ok: bool, message: String):
 if not ok:
  failed+=1
  push_error(message)
func _initialize():
 check(ProjectSettings.get_setting("display/window/stretch/mode")=="disabled","Render directly at the physical window resolution")
 check(ProjectSettings.get_setting("display/window/size/mode")==Window.MODE_EXCLUSIVE_FULLSCREEN,"Start fullscreen at the monitor resolution")
 check(ProjectSettings.get_setting("display/window/dpi/allow_hidpi"),"Native DPI awareness")
 for spec in [["shop",Vector2i(800,500)],["portraits",Vector2i(384,256)],["world-props",Vector2i(256,192)]]:
  var image=load("res://assets/pixel/%s.png" % spec[0]).get_image()
  check(image.get_size()==spec[1],"Unexpected pixel dimensions: "+spec[0])
 var overview=Image.create(7*64,4*64,false,Image.FORMAT_RGBA8)
 var index=0
 for entry in Catalog.all_items():
  var texture=load("res://assets/pixel/variants/%s.png" % entry.id)
  check(texture!=null,"Missing complete item atlas: "+entry.id)
  if texture==null:
   continue
  var image: Image=texture.get_image()
  if image.is_compressed():
   image.decompress()
  check(image.get_size()==Vector2i(512,256),"8x4 exact64px cells: "+entry.id)
  var hashes={}
  for row in range(4):
   for bits in range(8):
    var cell=image.get_region(Rect2i(bits*64,row*64,64,64))
    var area=cell.get_used_rect()
    check(area.has_area(),"Empty variant: %s/%d/%d" % [entry.id,row,bits])
    check(area.size.x<64 and area.size.y<64,"Sprite clipped at atlas boundary: "+entry.id)
    var transparent=0
    var opaque=0
    var partial=0
    for y in range(64):
     for x in range(64):
      var a=cell.get_pixel(x,y).a
      if a==0.0:
       transparent+=1
      elif a==1.0:
       opaque+=1
      else:
       partial+=1
    check(transparent>128 and opaque>60 and partial==0,"Solid pixel clusters with real transparent margins: "+entry.id)
    hashes[cell.get_data().hex_encode().sha256_text()]=true
    var item={"id":entry.id,"defects":bits,"fake":row>=2,"royal":row%2==1,"stolen":false}
    var mapped=Sprites.texture_for(item)
    check(mapped.region==Rect2(bits*64,row*64,64,64),"State must choose its own fully painted variant")
    cells_checked+=1
  check(hashes.size()==32,"Each state needs a distinct complete redraw: "+entry.id)
  overview.blit_rect(image,Rect2i(0,0,64,64),Vector2i(index%7,index/7)*64)
  index+=1
 overview.save_png("res://tests/pixel-items-overview.png")
 print("PIXEL_STYLE_TESTS: %d complete64px variants, %d failures" % [cells_checked,failed])
 quit(0 if failed==0 else 1)
