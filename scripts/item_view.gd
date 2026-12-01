extends Control
## Fixed close-up of a laid-out item; no loupe, inspection rotation or wheel zoom.
const Catalog = preload("res://scripts/catalog.gd")
var large: bool = false
var on_table: bool = false
var pixel_group: String = ""
var sprite: int = 0
var sheet: String = "items"
var grid_rotation: int = 0:
 set(value):
  grid_rotation=posmod(value,4)
  if is_instance_valid(pixel_layer):
   pixel_layer.rotation_steps=grid_rotation
   pixel_layer.sync_pixels()
var pixel_layer: Control
var item: Dictionary = {}
var picture: TextureRect
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 if item.is_empty():
  for d in Catalog.all_items():
   if int(d.sprite)==sprite and d.get("sheet","items")==sheet:
    item = {"id":d.id,"condition":100,"defects":0,"fake":false,"stolen":false}
    break
 if item.is_empty():
  return
 var side: float = minf(350.0,minf(size.x,size.y)) if large else minf(size.x,size.y)
 pixel_layer=preload("res://scripts/pixel_sprite.gd").new()
 pixel_layer.pixel_group=pixel_group if not pixel_group.is_empty() else ("inspection_item" if large else "storage")
 pixel_layer.source_texture=preload("res://scripts/pixel_sprites.gd").texture_for(item,large)
 pixel_layer.rotation_steps=grid_rotation
 # Rectangular footprints can use the whole available area. The axe keeps
 # its established canvas placement inside its five-cell silhouette.
 pixel_layer.size=size if not large and item.id!="axe" else Vector2.ONE*side
 pixel_layer.fit_visible_bounds=large or item.id!="axe"
 pixel_layer.contact_shadow=on_table
 pixel_layer.position=(size-pixel_layer.size)*0.5
 add_child(pixel_layer)
 picture=pixel_layer.art
 mouse_default_cursor_shape=Control.CURSOR_ARROW
