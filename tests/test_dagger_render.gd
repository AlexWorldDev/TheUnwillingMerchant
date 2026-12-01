extends SceneTree
const Storage=preload("res://scripts/storage.gd")
func _initialize():
 call_deferred("verify")
func verify():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var cases=0
 var lost_total=0
 for cell in [32,64]:
  for row in range(4):
   for bits in range(8):
    for rotation in range(4):
     var viewport=SubViewport.new()
     viewport.size=Vector2i(256,256)
     viewport.transparent_bg=true
     viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
     viewport.set_meta("art_pixel_pitch",2)
     root.add_child(viewport)
     var canvas=Node2D.new()
     canvas.scale=Vector2.ONE*1.08
     viewport.add_child(canvas)
     var mask=preload("res://scripts/cell_mask.gd").new()
     mask.cell=cell
     mask.cells=Storage.shape("dagger",rotation)
     var extent=Storage.extent(mask.cells)
     mask.position=Vector2(8,8)
     mask.size=Vector2(extent)*cell
     canvas.add_child(mask)
     var icon=preload("res://scripts/item_view.gd").new()
     icon.item={"id":"dagger","defects":bits,"fake":row>=2,"royal":row%2==1,"stolen":false}
     icon.grid_rotation=rotation
     icon.position=Vector2(2,2)
     icon.size=Vector2(extent)*cell-Vector2(4,4)
     mask.add_child(icon)
     await process_frame
     await process_frame
     var raster=icon.pixel_layer.raster_size
     var long_side=maxi(raster.x,raster.y)
     var short_side=mini(raster.x,raster.y)
     assert(long_side>=25 if cell==32 else long_side>=50,"Dagger must fill the height of both cells, not a one-cell square")
     assert(long_side>=short_side*1.7,"Preserve the slender blade silhouette")
     assert((raster.y>raster.x)==(rotation%2==0),"Artwork orientation must follow its two-cell footprint")
     var clipped=viewport.get_texture().get_image()
     mask.clip_children=CanvasItem.CLIP_CHILDREN_DISABLED
     mask.cells.clear()
     mask.queue_redraw()
     await process_frame
     await process_frame
     var full=viewport.get_texture().get_image()
     var visible=0
     var visible_bounds=full.get_used_rect()
     for y in range(visible_bounds.position.y,visible_bounds.end.y):
      for x in range(visible_bounds.position.x,visible_bounds.end.x):
       if full.get_pixel(x,y).a>0.5:
        visible+=1
        if clipped.get_pixel(x,y).a<0.5:
         lost_total+=1
     assert(visible>30,"Dagger sprite must actually render: cell=%d row=%d bits=%d rotation=%d" % [cell,row,bits,rotation])
     cases+=1
     viewport.queue_free()
 assert(lost_total==0,"Dagger must not be clipped by either occupied cell")
 print("DAGGER_RENDER_OK: %d states/sizes/rotations, %d clipped pixels, full two-cell silhouette" % [cases,lost_total])
 quit(0 if lost_total==0 else 1)
