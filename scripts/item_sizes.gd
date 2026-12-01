extends RefCounted
## Physical dimensions in the shop's 1600×1000 layout, independent of pixels.
const PATH="user://item_sizes.cfg"
const Catalog=preload("res://scripts/catalog.gd")
const DEFAULTS={
 "chalice":73.8,"dagger":83.3,"bottle":62.9,"relic":125.9,
 "ring":19.3,"axe":105.2,"book":86.0,"scales":125.5,
 "cloth":95.9,"lantern":92.2,"crossbow":140.1,"coins":36.3,
 "heal":59.0,"salve":53.2,"sleep":63.9,"perfume":73.5,
 "tonic":63.0,"ink":55.1,"antidote":57.4,"candles":76.9,
 "bread":73.6,"stew":102.3,"soup":76.9,"pie":100.4,
 "pickles":48.9,"roast":75.7,"cheese":73.1,"mead":75.4
}
static var overrides: Dictionary={}
static var persistent: bool=true

static func default_length(id: String) -> float:
 return float(DEFAULTS.get(id,70.0))

static func length_for(id: String) -> float:
 return float(overrides.get(id,default_length(id)))

static func set_length(id: String,value: float):
 overrides[id]=snappedf(clampf(value,8,260),.1)

static func load_settings(allow_persistence: bool=true,path: String=PATH):
 persistent=allow_persistence
 overrides.clear()
 if not persistent:
  return
 var config=ConfigFile.new()
 if config.load(path)!=OK:
  return
 for entry in Catalog.all_items():
  if config.has_section_key("sizes",entry.id):
   set_length(entry.id,float(config.get_value("sizes",entry.id)))

static func save_settings(path: String=PATH) -> Error:
 if not persistent:
  return OK
 var config=ConfigFile.new()
 for id in overrides:
  config.set_value("sizes",id,overrides[id])
 return config.save(path)

static func report() -> String:
 var sizes: Array=[]
 for entry in Catalog.all_items():
  sizes.append({"id":entry.id,"name":entry.name,"longest_side":snappedf(length_for(entry.id),.1)})
 return JSON.stringify({"units":"shop layout, height 1000","items":sizes},"  ")
