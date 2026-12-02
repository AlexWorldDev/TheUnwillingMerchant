extends RefCounted
static var textures:Dictionary={}
static var geometry_cache:Dictionary={}

static func texture(group:String,id:String) -> Texture2D:
 var key=group+"/"+id
 if not textures.has(key): textures[key]=load("res://assets/detail/crafting/"+key+".png")
 return textures[key]

static func geometry(source:Texture2D,longest:float,key:String) -> Dictionary:
 key=key+":"+str(longest)
 if geometry_cache.has(key): return geometry_cache[key]
 var image=source.get_image()
 if image.is_compressed(): image.decompress()
 if source is AtlasTexture: image=source.get_image()
 var factor=longest/maxi(image.get_width(),image.get_height())
 var small=image.duplicate()
 var ratio=72.0/maxi(image.get_width(),image.get_height())
 small.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_NEAREST)
 var bitmap=BitMap.new()
 bitmap.create_from_image_alpha(small,.35)
 var polygons=bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO,small.get_size()),1.3)
 var scale=Vector2(image.get_size())*factor/Vector2(small.get_size())
 var shapes:Array=[]
 var centre=Vector2(image.get_size())*factor*.5
 for polygon in polygons:
  var points=PackedVector2Array()
  for point in polygon: points.append(point*scale-centre)
  if points.size()>=3: shapes.append(points)
 var bounds=Vector2(image.get_size())*factor
 var result={"texture":source,"image":image,"factor":factor,"size":bounds,"polygons":shapes,"centre_of_mass":Vector2.ZERO,"gyration_squared":maxf(1,bounds.length_squared()/12.0)}
 geometry_cache[key]=result
 return result
