extends SceneTree
const Catalog=preload("res://scripts/catalog.gd")
const Sprites=preload("res://scripts/pixel_sprites.gd")
var failures=0
func check(ok: bool,message: String):
 if not ok:
  failures+=1
  push_error(message)
func _initialize():
 var count=0
 var overview=Image.create(7*192,4*192,false,Image.FORMAT_RGBA8)
 var background=load("res://assets/pixel/inspection-table.png").get_image()
 if background.is_compressed():
  background.decompress()
 background.resize(192,192,Image.INTERPOLATE_NEAREST)
 background.convert(Image.FORMAT_RGBA8)
 var index=0
 for definition in Catalog.all_items():
  var texture=load("res://assets/pixel/inspection/%s.png" % definition.id)
  check(texture!=null,"Missing overhead inspection atlas: "+definition.id)
  if texture==null:
   continue
  var atlas: Image=texture.get_image()
  if atlas.is_compressed():
   atlas.decompress()
  check(atlas.get_size()==Vector2i(1536,768),"Expected32 detailed192px cells: "+definition.id)
  var unique={}
  for row in range(4):
   for bits in range(8):
    var region=Rect2i(bits*192,row*192,192,192)
    var cell=atlas.get_region(region)
    var used=cell.get_used_rect()
    check(used.has_area(),"Empty inspection state: "+definition.id)
    check(used.size.x<192 and used.size.y<192,"Inspection sprite touches both edges: %s/%d/%d" % [definition.id,row,bits])
    unique[hash(cell.get_data())]=true
    var item={"id":definition.id,"defects":bits,"fake":row>=2,"royal":row%2==1,"stolen":false}
    check(Sprites.texture_for(item,true).region==Rect2(region),"Inspection must match the saved defect/material state")
    check(Sprites.texture_for(item).region==Rect2(bits*64,row*64,64,64),"Inventory must retain its64px sprite")
    count+=1
  check(unique.size()==32,"Inspection states must be distinct: "+definition.id)
  var origin=Vector2i(index%7,index/7)*192
  overview.blit_rect(background,Rect2i(0,0,192,192),origin)
  var normal=atlas.get_region(Rect2i(0,0,192,192))
  normal.resize(148,148,Image.INTERPOLATE_NEAREST)
  overview.blend_rect(normal,Rect2i(0,0,148,148),origin+Vector2i(22,22))
  index+=1
 check(load("res://assets/pixel/inspection-table.png").get_size()==Vector2(256,256),"Common pixel linen surface")
 print("INSPECTION_ART: %d states, %d failures" % [count,failures])
 overview.save_png("res://tests/overhead-items-overview.png")
 quit(0 if failures==0 else 1)
