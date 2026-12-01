extends SceneTree
const Sizes=preload("res://scripts/item_sizes.gd")
const Geometry=preload("res://scripts/physical_items.gd")
var failed=0
func check(ok: bool,message: String):
 if not ok:
  failed+=1
  push_error(message)

func _initialize():
 Sizes.load_settings(false)
 var item={"id":"axe","defects":0,"fake":false,"royal":false}
 var original=Geometry.geometry(item)
 Sizes.set_length("axe",112.3)
 Geometry.invalidate_size("axe")
 var resized=Geometry.geometry(item)
 check(is_equal_approx(maxf(resized.size.x,resized.size.y),112.3),"A size override must change real physical geometry")
 var ratio=112.3/Sizes.default_length("axe")
 check(is_equal_approx(resized.factor/original.factor,ratio),"The whole silhouette must scale uniformly")
 check(is_equal_approx(resized.area/original.area,pow(ratio,2)),"Mass and collisions must use the same resized shape")
 var path="res://tests/item-sizes-roundtrip.cfg"
 Sizes.persistent=true
 var saved=Sizes.save_settings(path)
 check(saved==OK,"Debug sizes must be writable to a separate settings file")
 Sizes.load_settings(true,path)
 check(is_equal_approx(Sizes.length_for("axe"),112.3),"The exact chosen size must survive restarting")
 var report=JSON.parse_string(Sizes.report())
 check(report.items.size()==28,"The report must include every item, including unchanged defaults")
 var entry=report.items.filter(func(value): return value.id=="axe")[0]
 check(is_equal_approx(float(entry.longest_side),112.3),"The copied report must contain the chosen size")
 Sizes.set_length("axe",9999)
 check(Sizes.length_for("axe")==260,"The size editor must bound extreme values")
 Sizes.overrides.erase("axe")
 check(Sizes.length_for("axe")==105.2,"Reset must restore the user-approved item size")
 DirAccess.remove_absolute(path)
 Sizes.load_settings(false)
 Geometry.invalidate_size("axe")
 print("ITEM_SIZE_SETTINGS: exact geometry, shared scaling/mass, independent save/load, complete report, limits and reset; failures: ",failed)
 quit(0 if failed==0 else 1)
