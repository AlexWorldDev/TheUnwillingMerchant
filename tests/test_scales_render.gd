extends SceneTree
const Storage=preload("res://scripts/storage.gd")
func _initialize():
 call_deferred("verify")
func verify():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var cases=0
 var lost_total=0
 var smallest_width=999
 var smallest_height=999
 for cell in [32,48]:
  for row in range(4):
   for bits in range(8):
    for rotation in range(4):
     var viewport=SubViewport.new()
     viewport.size=Vector2i(192,192)
     viewport.transparent_bg=true
     viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
     viewport.set_meta("art_pixel_pitch",2)
     root.add_child(viewport)
     var canvas=Node2D.new()
     canvas.scale=Vector2.ONE*1.08
     viewport.add_child(canvas)
     var mask=preload("res://scripts/cell_mask.gd").new()
     mask.cell=cell
     mask.cells=Storage.shape("scales",rotation)
     var extent=Storage.extent(mask.cells)
     mask.position=Vector2(8,8)
     mask.size=Vector2(extent)*cell
     canvas.add_child(mask)
     var icon=preload("res://scripts/item_view.gd").new()
     icon.item={"id":"scales","defects":bits,"fake":row>=2,"royal":row%2==1,"stolen":false}
     icon.grid_rotation=rotation
     icon.position=Vector2(2,2)
     icon.size=Vector2(extent)*cell-Vector2(4,4)
     mask.add_child(icon)
     await process_frame
     await process_frame
     var clipped=viewport.get_texture().get_image()
     mask.clip_children=CanvasItem.CLIP_CHILDREN_DISABLED
     mask.cells.clear()
     mask.queue_redraw()
     await process_frame
     await process_frame
     var full=viewport.get_texture().get_image()
     var bounds=full.get_used_rect()
     smallest_width=mini(smallest_width,bounds.size.x)
     smallest_height=mini(smallest_height,bounds.size.y)
     var lost=0
     for y in range(full.get_used_rect().position.y,full.get_used_rect().end.y):
      for x in range(full.get_used_rect().position.x,full.get_used_rect().end.x):
       if full.get_pixel(x,y).a>0.5 and clipped.get_pixel(x,y).a<0.5:
        lost+=1
     lost_total+=lost
     cases+=1
     viewport.queue_free()
 if lost_total>0 or smallest_width<44 or smallest_height<44:
  push_error("Scales render failed: clipped=%d minimum=%dx%d" % [lost_total,smallest_width,smallest_height])
  quit(1)
  return
 print("SCALES_RENDER_OK: %d states/sizes/rotations, %d clipped pixels, minimum silhouette %dx%d" % [cases,lost_total,smallest_width,smallest_height])
 quit()
