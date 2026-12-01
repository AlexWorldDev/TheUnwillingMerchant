extends SceneTree
const C=preload("res://scripts/catalog.gd")
const E=preload("res://scripts/economy.gd")
const Geometry=preload("res://scripts/physical_items.gd")
var failed: int=0
func check(ok: bool,message: String):
 if not ok:
  failed+=1
  push_error(message)
func _initialize():
 var states=0
 var pixels=0
 for definition in C.all_items():
  for fake in [false,true]:
   for royal in [false,true]:
    for mask in range(8):
     var item={"id":definition.id,"defects":mask,"condition":C.condition_for(mask),"fake":fake,"royal":royal,"stolen":false}
     var data=Geometry.geometry(item)
     var image: Image=data.image
     var covered=BitMap.new()
     covered.create(image.get_size())
     for rect in data.spans:
      covered.set_bit_rect(rect,true)
     var matches=true
     for y in range(image.get_height()):
      for x in range(image.get_width()):
       if covered.get_bit(x,y)!=(image.get_pixel(x,y).a>=.35):
        matches=false
       pixels+=1
     check(matches,"Texture and physical silhouette disagree: %s/%d/%s/%s" % [definition.id,mask,fake,royal])
     check(data.area>0 and data.spans.size()>0,"Physical item must have a nonempty shape")
     check(is_equal_approx(maxf(data.size.x,data.size.y),preload("res://scripts/item_sizes.gd").length_for(definition.id)),"Each item variant must retain its approved physical size")
     states+=1
 var game=E.new(61)
 game.start(true)
 var bought=game.clean_item("ring")
 bought.location="counter"
 bought.physics_x=.45
 bought.physics_y=.70
 bought.physics_angle=.376
 bought.physics_vx=.12
 bought.physics_spin=-.7
 game.stock.append(bought)
 var path="res://tests/physics-model-save.json"
 check(game.save_to(path),"Physical save writes")
 var copy=E.new(1)
 check(copy.load_from(path),"Physical save loads")
 check(copy.stock.back()==bought,"Location, arbitrary angle, velocity, ownership and item identity round-trip")
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(path))
 legacy.version=5
 var old=legacy.stock[0]
 old.erase("location")
 old.grid_x=3
 old.grid_y=6
 old.rotation=1
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(legacy))
 file.close()
 check(copy.load_from(path),"Grid-era version5 save migrates")
 check(copy.stock[0].location=="shelf" and is_equal_approx(float(copy.stock[0].physics_angle),PI*.5),"Legacy rotations migrate to a real angle without removing possessions")
 check(copy.stock.size()==game.stock.size() and copy.coins==game.coins,"Migration preserves possessions and money")
 DirAccess.remove_absolute(path)
 print("PHYSICS_SHAPES: %d complete states, %d alpha pixels checked, %d failures" % [states,pixels,failed])
 quit(0 if failed==0 else 1)
