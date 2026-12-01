extends Control
## A fixed overhead camera: small goods are examined closer with the cloth.
const LENGTHS = {
 "axe":1.0,"crossbow":1.0,"scales":.75,"lantern":.75,"cloth":.82,"book":.64,
 "dagger":.60,"chalice":.46,"relic":.48,"ring":.09,"coins":.18,
 "bottle":.32,"heal":.28,"salve":.22,"sleep":.24,"perfume":.24,
 "tonic":.32,"ink":.24,"antidote":.26,"candles":.50,"bread":.45,
 "stew":.50,"soup":.50,"pie":.48,"pickles":.45,"roast":.48,"cheese":.45,"mead":.48
}
var item: Dictionary = {}
var camera_zoom: float = 1.0
var relative_length: float = 1.0
var surface_region: Rect2

static func framing(id: String) -> Dictionary:
 var length: float=LENGTHS.get(id,1.0)
 return {"length":length,"zoom":clampf(pow(1.0/length,.72),1.0,6.0)}

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 clip_contents=true
 var frame=framing(str(item.get("id","axe")))
 relative_length=frame.length
 camera_zoom=frame.zoom
 var cloth=preload("res://scripts/pixel_sprite.gd").new()
 cloth.name="InspectionCloth"
 cloth.pixel_group="table"
 if camera_zoom>1.01:
  var source=load("res://assets/detail/inspection-table.png")
  var crop=AtlasTexture.new()
  crop.atlas=source
  var extent=source.get_size()/camera_zoom
  surface_region=Rect2((source.get_size()-extent)*.5,extent)
  crop.region=surface_region
  cloth.source_texture=crop
 else:
  cloth.source_texture=load("res://assets/pixel/inspection-table.png")
  surface_region=Rect2(Vector2.ZERO,cloth.source_texture.get_size())
 cloth.size=size
 add_child(cloth)
 var view=preload("res://scripts/item_view.gd").new()
 view.name="InspectionItem"
 view.item=item
 view.large=true
 view.on_table=true
 view.size=size*(0.70*relative_length*camera_zoom)
 view.position=(size-view.size)*.5
 add_child(view)
