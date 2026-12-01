extends RefCounted
## Complete painted states:64px inventory icons and192px overhead close-ups.
const Catalog = preload("res://scripts/catalog.gd")
static var cache: Dictionary = {}
static func texture_for(item: Dictionary,inspection: bool = false) -> Texture2D:
 var id: String = item.get("id","chalice")
 var bits: int = Catalog.defect_mask(item)
 var row: int = (2 if item.get("fake",false) else 0)+(1 if item.get("royal",false) else 0)
 var key: String = "%s:%d:%d:%s" % [id,bits,row,inspection]
 if cache.has(key):
  return cache[key]
 var path: String = "res://assets/pixel/%s/%s.png" % ["inspection" if inspection else "variants",id]
 var cell: int=192 if inspection else 64
 var atlas = AtlasTexture.new()
 atlas.atlas = load(path)
 atlas.region = Rect2(bits*cell,row*cell,cell,cell)
 cache[key] = atlas
 return atlas
