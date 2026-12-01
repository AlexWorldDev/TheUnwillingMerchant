extends Node2D
const Catalog = preload("res://scripts/catalog.gd")
var item: Dictionary = {}
var texture: Texture2D
func _ready():
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 texture = preload("res://scripts/pixel_sprites.gd").texture_for(item)
func _draw():
 if texture:
  draw_texture_rect(texture,Rect2(0,0,384,384),false)
