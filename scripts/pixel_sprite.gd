extends Control
## Each visible art pixel occupies the same integer screen square. Small icons
## are rasterized smaller BEFORE display, rather than shrinking64px pixels.
var source_texture: Texture2D
var rotation_steps: int = 0
var fit_visible_bounds: bool = false
var contact_shadow: bool = false
var pixel_group: String = ""
var cover_bounds: bool = false
var resample_filter: Image.Interpolation = Image.INTERPOLATE_NEAREST
var shadow_art: TextureRect
var art: TextureRect
var raster_size = Vector2i.ZERO
var screen_pitch: int = 1
var previous: Array = []
static var cache: Dictionary = {}
static var cropped_cache: Dictionary = {}
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 if contact_shadow:
  shadow_art=TextureRect.new()
  shadow_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  shadow_art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  shadow_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
  shadow_art.modulate=Color(0.10,0.07,0.04,0.30)
  add_child(shadow_art)
 art=TextureRect.new()
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 art.use_parent_material=true
 add_child(art)
 sync_pixels()
func _process(_delta):
 sync_pixels()
func sync_pixels():
 if not is_instance_valid(art) or source_texture==null or size.x<=0 or size.y<=0:
  return
 var transform=get_global_transform_with_canvas()
 screen_pitch=int(get_viewport().get_meta("art_pixel_pitch",1))
 var settings=get_viewport().get_meta("visual_settings") if get_viewport().has_meta("visual_settings") else null
 if settings!=null:
  screen_pitch=settings.pitch(pixel_group,screen_pitch)
 var state=[size,transform,screen_pitch,rotation_steps,source_texture,fit_visible_bounds,cover_bounds,resample_filter]
 if state==previous:
  if settings!=null and pixel_group not in ["storage","counter"]:
   var physical=size*transform.get_scale().abs()
   settings.report(pixel_group,raster_size,physical.x*physical.y)
  return
 previous=state
 var physical_scale=transform.get_scale().abs()
 raster_size=Vector2i(maxi(1,floori(size.x*physical_scale.x/screen_pitch)),maxi(1,floori(size.y*physical_scale.y/screen_pitch)))
 if not cover_bounds and (fit_visible_bounds or pixel_group in ["storage","counter"]):
  # Leave a whole screen-pixel block of slack before centring on the shared
  # pixel grid. At coarse settings, rounding must not push art into a cell edge.
  raster_size=(raster_size-Vector2i.ONE).max(Vector2i.ONE)
 if cover_bounds:
  raster_size=Vector2i(ceili(size.x*physical_scale.x/screen_pitch)+2,ceili(size.y*physical_scale.y/screen_pitch)+2)
 var identity=source_texture.resource_path
 if source_texture is AtlasTexture:
  identity=source_texture.atlas.resource_path+str(source_texture.region)
 elif identity.is_empty():
  identity=str(source_texture.get_instance_id())
 var cropped: Image
 if fit_visible_bounds:
  var crop_key="%s:%d" % [identity,posmod(rotation_steps,4)]
  if not cropped_cache.has(crop_key):
   var original=source_image()
   var bounds=original.get_used_rect()
   cropped_cache[crop_key]=original.get_region(bounds) if bounds.has_area() else original
  cropped=cropped_cache[crop_key]
  var fit=minf(float(raster_size.x)/cropped.get_width(),float(raster_size.y)/cropped.get_height())
  raster_size=Vector2i(maxi(1,floori(cropped.get_width()*fit)),maxi(1,floori(cropped.get_height()*fit)))
 # Coarser settings must create crisp blocks, not an averaged blurry image.
 var active_filter=resample_filter if screen_pitch==1 else Image.INTERPOLATE_NEAREST
 var key="%s:%s:%d:%s:%d" % [identity,raster_size,posmod(rotation_steps,4),fit_visible_bounds,active_filter]
 if not cache.has(key):
  var image: Image
  image=cropped.duplicate() if fit_visible_bounds else source_image()
  image.resize(raster_size.x,raster_size.y,active_filter)
  if not image.get_used_rect().has_area():
   # A one/two-pixel preview can otherwise sample only transparent corners.
   # Retain a real central art pixel instead of making the object disappear.
   var original=cropped if fit_visible_bounds else source_image()
   var bounds=original.get_used_rect()
   var centre=Vector2(bounds.get_center())
   var nearest=INF
   var colour=Color.TRANSPARENT
   for y in range(bounds.position.y,bounds.end.y):
    for x in range(bounds.position.x,bounds.end.x):
     var sample=original.get_pixel(x,y)
     var distance=Vector2(x,y).distance_squared_to(centre)
     if sample.a>0.5 and distance<nearest:
      nearest=distance
      colour=sample
   image.set_pixel(int(raster_size.x/2),int(raster_size.y/2),colour)
  if cache.size()>512:
   cache.clear()
  cache[key]=ImageTexture.create_from_image(image)
 art.texture=cache[key]
 # TextureRect draws in its own integer local rectangle. Keep that rectangle
 # in physical pixels and cancel only the parent's scale; fractional local
 # sizes otherwise lose a row/column inside TextureRect before rasterization.
 art.size=Vector2(raster_size)*screen_pitch
 art.scale=Vector2.ONE/physical_scale
 var desired=(size-art.size*art.scale)*0.5
 var snapped=(transform*desired/float(screen_pitch)).round()*screen_pitch
 art.position=transform.affine_inverse()*snapped
 if settings!=null and pixel_group not in ["storage","counter"]:
  settings.report(pixel_group,raster_size,(size*physical_scale).x*(size*physical_scale).y)
 if is_instance_valid(shadow_art):
  shadow_art.texture=art.texture
  shadow_art.size=art.size
  shadow_art.scale=art.scale
  shadow_art.position=art.position+Vector2(screen_pitch*2,screen_pitch*2)/physical_scale

func source_image() -> Image:
 var image: Image
 if source_texture is AtlasTexture:
  image=source_texture.atlas.get_image()
  if image.is_compressed():
   image.decompress()
  image=image.get_region(Rect2i(source_texture.region))
 else:
  image=source_texture.get_image()
  if image.is_compressed():
   image.decompress()
 for i in range(posmod(rotation_steps,4)):
  image.rotate_90(CLOCKWISE)
 return image
