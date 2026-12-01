extends RefCounted
## The same alpha mask draws, picks and collides. Transparent holes stay empty.
const Sprites=preload("res://scripts/pixel_sprites.gd")
const Framing=preload("res://scripts/inspection_table.gd")
const Sizes=preload("res://scripts/item_sizes.gd")
static var cache: Dictionary={}

static func geometry(item: Dictionary) -> Dictionary:
 var longest=Sizes.length_for(item.id)
 if item.get("currency",false): longest=2.0*(17.0 if int(item.amount)==1 else (26.0 if int(item.amount)<10 else 35.0))
 var key="%s:%d:%s:%s:%.4f" % [item.id,preload("res://scripts/catalog.gd").defect_mask(item),item.get("fake",false),item.get("royal",false),longest]
 if item.get("currency",false): key="currency:"+str(longest)
 if cache.has(key):
  return cache[key]
 var atlas=Sprites.texture_for(item) if not item.get("currency",false) else null
 var image: Image=atlas.atlas.get_image() if atlas!=null else load("res://assets/detail/cash-coins.png").get_image()
 if image.is_compressed():
  image.decompress()
 if atlas!=null:
  image=image.get_region(Rect2i(atlas.region))
 else:
  var frame=0 if int(item.amount)==1 else (1 if int(item.amount)<10 else 2)
  var width=int(image.get_width()/3)
  image=image.get_region(Rect2i(frame*width,0,width,image.get_height()))
 image=image.get_region(image.get_used_rect())
 if item.get("currency",false):
  var ratio=64.0/maxi(image.get_width(),image.get_height())
  image.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
 var factor=longest/maxf(image.get_width(),image.get_height())
 var spans: Array[Rect2i]=[]
 var active: Dictionary={}
 var pixels=0
 var mass_sum=Vector2.ZERO
 var second_moment=0.0
 var image_centre=Vector2(image.get_size())*.5
 for y in range(image.get_height()):
  var next: Dictionary={}
  var x=0
  while x<image.get_width():
   if image.get_pixel(x,y).a<.35:
    x+=1
    continue
   var start=x
   while x<image.get_width() and image.get_pixel(x,y).a>=.35:
    var point=Vector2(x+.5,y+.5)-image_centre
    mass_sum+=point
    second_moment+=point.length_squared()
    pixels+=1
    x+=1
   var run="%d:%d" % [start,x-start]
   var rect: Rect2i=active.get(run,Rect2i(start,y,x-start,0))
   rect.size.y+=1
   next[run]=rect
  for run in active:
   if not next.has(run):
    spans.append(active[run])
  active=next
 for run in active:
  spans.append(active[run])
 var centroid=mass_sum/maxi(1,pixels)
 var gyration=maxf(.1,(second_moment/maxi(1,pixels)-centroid.length_squared())*factor*factor)
 var result={"image":image,"texture":ImageTexture.create_from_image(image),"spans":spans,"factor":factor,"size":Vector2(image.get_size())*factor,"area":pixels*factor*factor,"centre_of_mass":centroid*factor,"gyration_squared":gyration}
 cache[key]=result
 return result

static func invalidate_size(id: String):
 for key in cache.keys():
  if key.begins_with(id+":"):
   cache.erase(key)
