extends RefCounted
## Independent physical pixel pitches; never changes object or cell dimensions.
const PATH = "user://graphics_debug.cfg"
const GROUPS = ["shop","table","inspection_item","visitors","storage","counter"]
const PROFILE_VERSION = 2
const DEFAULTS = {"shop":1,"table":1,"inspection_item":1,"visitors":1,"storage":1,"counter":1}
const LABELS = ["Лавка и предметы интерьера","Столик и ткань","Предмет при осмотре","Покупатели","Полки и товары","Стойка и товары"]
var overrides: Dictionary = {}
var metrics: Dictionary = {}
var persistent: bool = true
var show_physics_bounds: bool = false
var show_trade_log: bool = false

func pitch(group: String, fallback: int) -> int:
 return clampi(int(overrides.get(group,DEFAULTS.get(group,fallback))),1,8)

func set_pitch(group: String, value: int):
 overrides[group]=clampi(value,1,8)
 metrics.erase(group)

func report(group: String, raster: Vector2i, area: float, cell: bool=false):
 if group.is_empty():
  return
 if not metrics.has(group) or area>=float(metrics[group].area):
  metrics[group]={"raster":raster,"area":area,"cell":cell}

func load_settings():
 if not persistent:
  return
 var config=ConfigFile.new()
 if config.load(PATH)==OK:
  show_physics_bounds=bool(config.get_value("debug","physics_bounds",false))
  show_trade_log=bool(config.get_value("debug","trade_log",false))
  # Adopt the new full-detail style once for profiles made by older builds.
  # Subsequent manual slider choices continue to persist normally.
  if int(config.get_value("pixels","profile_version",1))<PROFILE_VERSION:
   overrides.clear()
   save_settings()
   return
  for group in GROUPS:
   if config.has_section_key("pixels",group):
    set_pitch(group,int(config.get_value("pixels",group)))

func save_settings() -> Error:
 if not persistent:
  return OK
 var config=ConfigFile.new()
 config.set_value("debug","physics_bounds",show_physics_bounds)
 config.set_value("debug","trade_log",show_trade_log)
 config.set_value("pixels","profile_version",PROFILE_VERSION)
 for group in overrides:
  config.set_value("pixels",group,overrides[group])
 return config.save(PATH)

func reset():
 overrides.clear()
 metrics.clear()
 show_physics_bounds=false
 show_trade_log=false
