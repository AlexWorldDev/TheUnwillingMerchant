extends SceneTree
const Storage=preload("res://scripts/storage.gd")
func _initialize():
 call_deferred("verify")
func verify():
 var lost_total=0
 for rotation in range(4):
  var viewport=SubViewport.new()
  viewport.size=Vector2i(128,128)
  viewport.transparent_bg=true
  viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(viewport)
  var canvas=Node2D.new()
  canvas.scale=Vector2.ONE*0.5
  viewport.add_child(canvas)
  var mask=preload("res://scripts/cell_mask.gd").new()
  mask.cell=64
  mask.cells=Storage.shape("axe",rotation)
  var extent=Storage.extent(mask.cells)
  mask.size=Vector2(extent)*64
  canvas.add_child(mask)
  var icon=preload("res://scripts/item_view.gd").new()
  icon.item={"id":"axe","defects":0,"fake":false,"stolen":false}
  icon.grid_rotation=rotation
  icon.position=Vector2(2,2)
  icon.size=Vector2(extent)*64-Vector2(4,4)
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
  var lost=0
  var visible=0
  for y in range(128):
   for x in range(128):
    if full.get_pixel(x,y).a>0.5:
     visible+=1
     if clipped.get_pixel(x,y).a<0.5:
      lost+=1
  assert(visible>100,"Axe render must not be empty")
  lost_total+=lost
  print("AXE_ROTATION_%d: %d clipped pixels" % [rotation,lost])
  viewport.queue_free()
 print("AXE_RENDER_TEST: %d clipped pixels across four rotations" % lost_total)
 quit(0 if lost_total==0 else 1)
