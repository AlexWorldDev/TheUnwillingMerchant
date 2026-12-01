extends SceneTree
const PixelSprite=preload("res://scripts/pixel_sprite.gd")
func _initialize():
 call_deferred("verify")
func verify():
 var viewport=SubViewport.new()
 viewport.size=Vector2i(512,256)
 viewport.transparent_bg=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 viewport.set_meta("art_pixel_pitch",2)
 root.add_child(viewport)
 var canvas=Node2D.new()
 canvas.scale=Vector2.ONE*1.08
 viewport.add_child(canvas)
 var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in range(64):
  for x in range(64):
   image.set_pixel(x,y,Color8((x*73+y*31)%256,(x*11+y*79)%256,(x*47+y*19)%256,255))
 var source=ImageTexture.create_from_image(image)
 var sprites=[]
 for i in range(4):
  var sprite=PixelSprite.new()
  sprite.source_texture=source
  sprite.rotation_steps=i
  sprite.size=Vector2.ONE*[42.3,60.5,100.1,128.0][i]
  sprite.position=Vector2(12.7+i*105,24.3)
  canvas.add_child(sprite)
  sprites.append(sprite)
 await process_frame
 await process_frame
 var frame=viewport.get_texture().get_image()
 var mismatches=0
 var visible=0
 for sprite in sprites:
  var transform=sprite.art.get_global_transform_with_canvas()
  var physical_size=sprite.art.size*transform.get_scale()
  assert(physical_size.is_equal_approx(Vector2(sprite.raster_size)*2),"Every source texel must fill exactly2x2 screen pixels")
  var search=Rect2i(Vector2i(transform.origin.round()),Vector2i(sprite.raster_size)*2).grow(2)
  var bounds=frame.get_region(search).get_used_rect()
  bounds.position+=search.position
  assert(bounds.size==sprite.raster_size*2,"Rendered pixel size must match the texture, including its actual raster edges")
  for y in range(bounds.position.y,bounds.end.y,2):
   for x in range(bounds.position.x,bounds.end.x,2):
    visible+=1
    for dy in range(2):
     for dx in range(2):
      if frame.get_pixel(x+dx,y+dy)!=frame.get_pixel(x,y):
       mismatches+=1
 assert(mismatches==0,"Different icon sizes must share the exact same physical pixel grid: %d mismatches" % mismatches)
 assert(visible>1000,"The density check must measure rendered sprites, not a blank viewport")
 frame.save_png("res://tests/pixel-density-proof.png")
 print("PIXEL_DENSITY_OK: four different sizes and rotations, uniform2x2 screen pixels, %d mismatches" % mismatches)
 quit(0 if mismatches==0 else 1)
