extends SceneTree
const Catalog=preload("res://scripts/catalog.gd")
const Storage=preload("res://scripts/storage.gd")
const TILE=256
const WIDTH=1792
const HEIGHT=1024
var lost_by_id: Dictionary={}
var checked=0
var batches=0
var samples: Dictionary={}

func _initialize():
 call_deferred("verify")

func verify():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var clipped_view=make_viewport()
 var full_view=make_viewport()
 var entries=Catalog.all_items()
 for physical_scale in [1.08,0.768]:
  for cell in [32,48]:
   for pitch in [2,1,4,8]:
    var states=range(32) if pitch==2 else range(1)
    for state in states:
     for rotation in range(4):
      clipped_view.set_meta("art_pixel_pitch",pitch)
      full_view.set_meta("art_pixel_pitch",pitch)
      var clipped_canvas=Node2D.new()
      var full_canvas=Node2D.new()
      clipped_canvas.scale=Vector2.ONE*physical_scale
      full_canvas.scale=Vector2.ONE*physical_scale
      clipped_view.add_child(clipped_canvas)
      full_view.add_child(full_canvas)
      var pictures: Array=[]
      for index in range(entries.size()):
       var item={"id":entries[index].id,"defects":state%8,"fake":state>=16,"royal":int(state/8)%2==1,"stolen":false}
       var position=Vector2(index%7,int(index/7))*TILE/physical_scale+Vector2(8,8)
       add_icon(clipped_canvas,item,rotation,cell,position,true)
       pictures.append(add_icon(full_canvas,item,rotation,cell,position,false))
      await process_frame
      await process_frame
      var full_image=full_view.get_texture().get_image()
      var clipped_image=clipped_view.get_texture().get_image()
      var full=full_image.get_data()
      var clipped=clipped_image.get_data()
      for index in range(entries.size()):
       var picture=pictures[index].picture
       var rect=Rect2i((picture.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,picture.size)).grow(2)).intersection(Rect2i(0,0,WIDTH,HEIGHT))
       var lost=0
       var visible=0
       for y in range(rect.position.y,rect.end.y):
        var offset=(y*WIDTH+rect.position.x)*4
        for x in range(rect.position.x,rect.end.x):
         if full[offset+3]>=128:
          visible+=1
          if clipped[offset+3]<128 or absi(int(full[offset])-int(clipped[offset]))>2 or absi(int(full[offset+1])-int(clipped[offset+1]))>2 or absi(int(full[offset+2])-int(clipped[offset+2]))>2:
           lost+=1
         offset+=4
       var id: String=entries[index].id
       if visible==0:
        push_error("No rendered pixels for "+id)
        quit(1)
        return
       if lost>0:
        lost_by_id[id]=int(lost_by_id.get(id,0))+lost
        if not samples.has(id):
         samples[id]=true
         var tile=Rect2i(Vector2i(index%7,int(index/7))*TILE,Vector2i.ONE*TILE)
         full_image.get_region(tile).save_png("res://tests/clipping-%s-full.png" % id)
         clipped_image.get_region(tile).save_png("res://tests/clipping-%s-masked.png" % id)
         print("ITEM_CLIP_FOUND: %s scale=%.3f cell=%d pitch=%d state=%d rotation=%d lost=%d/%d" % [id,physical_scale,cell,pitch,state,rotation,lost,visible])
       checked+=1
      clipped_view.remove_child(clipped_canvas)
      full_view.remove_child(full_canvas)
      clipped_canvas.queue_free()
      full_canvas.queue_free()
      batches+=1
      if batches%32==0:
       print("ITEM_CLIP_PROGRESS: %d cases; affected=%s" % [checked,str(lost_by_id.keys())])
 print("ALL_ITEM_CLIPPING: %d cases; lost pixels by item=%s" % [checked,str(lost_by_id)])
 quit(0 if lost_by_id.is_empty() else 1)

func make_viewport() -> SubViewport:
 var viewport=SubViewport.new()
 viewport.size=Vector2i(WIDTH,HEIGHT)
 viewport.transparent_bg=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 return viewport

func add_icon(parent: Node,item: Dictionary,rotation: int,cell: int,position: Vector2,masked: bool) -> Control:
 var points=Storage.shape(item.id,rotation)
 var extent=Storage.extent(points)
 var container: Control
 if masked:
  container=preload("res://scripts/cell_mask.gd").new()
  container.cells=points
  container.cell=cell
 else:
  container=Control.new()
 container.position=position
 container.size=Vector2(extent)*cell
 parent.add_child(container)
 var icon=preload("res://scripts/item_view.gd").new()
 icon.item=item
 icon.grid_rotation=rotation
 icon.position=Vector2(2,2)
 icon.size=Vector2(extent)*cell-Vector2(4,4)
 container.add_child(icon)
 return icon
