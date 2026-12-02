extends SceneTree
const E=preload("res://scripts/economy.gd")
const P=preload("res://scripts/production.gd")
const M=preload("res://scripts/manual_crafting.gd")
const R=preload("res://scripts/shop_renovation.gd")
var passed=0
var failed=0
func check(ok:bool,text:String):
 if ok:passed+=1
 else:failed+=1;push_error(text)
func game() -> E:
 var g=E.new(718);g.start();g.stock=[];g.coins=50000
 g.town.stories=[];g.town.events=[]
 return g
func equivalent(a,b) -> bool:
 if a is Dictionary and b is Dictionary:
  if a.size()!=b.size():return false
  for key in a:
   if not b.has(key) or not equivalent(a[key],b[key]):return false
  return true
 if a is Array and b is Array:
  if a.size()!=b.size():return false
  for i in range(a.size()):
   if not equivalent(a[i],b[i]):return false
  return true
 if (a is float or a is int) and (b is float or b is int):return is_equal_approx(float(a),float(b))
 return a==b
func _initialize():
 for d in P.RECIPES:
  var g=game();g.furnishings[d.station]=2
  check(M.select_recipe(g,d.station,d.id).ok,"Every recipe must be available at a properly fitted station")
  var original=g.materials.duplicate()
  for id in d.inputs:
   for n in range(int(d.inputs[id])):
    var taken=M.take(g,d.station,id,Vector2(.4,.7))
    check(taken.ok,"Each ingredient must become a real reserved portion")
    taken.piece.inside=id!="bottle"
  var s=M.state(g,d.station)
  check(M.correct_contents(g,d.station),"Only the correct physical mixture satisfies a recipe")
  check(not M.finish(g,d.station,"plate").ok,"Raw ingredients cannot instantly create goods")
  for n in range(5):M.mix(g,d.station,.2)
  check(s.phase=="mixed" and s.committed.size()>0,"Actual stirring must consume the loaded portions into one saved mixture")
  check(not M.select_recipe(g,d.station,"stew" if d.station=="kitchen" else "heal").ok or s.recipe==("stew" if d.station=="kitchen" else "heal"),"An unfinished mixture cannot be replaced with another recipe")
  var before_heat=float(s.heat)
  M.warm(g,d.station,.2,false,false)
  check(float(s.heat)==before_heat,"Heat time must not accrue away from the actual stove or resting board")
  for n in range(100):M.warm(g,d.station,.2,not M.cold_process(g,d.station),M.cold_process(g,d.station))
  check(s.phase=="ready","Each correctly processed recipe must become ready")
  if d.inputs.has("bottle"):
   check(not M.finish(g,d.station,"flask").ok,"A heated brew must still need its actual reserved empty glassware at the outlet")
   for piece in s.pieces:
    if piece.id=="bottle":piece.outlet=true
  var tool="plate" if d.station=="kitchen" else ("mold" if d.id=="candles" else "flask")
  check(M.finish(g,d.station,tool).ok and s.outputs.size()==int(d.qty) and g.stock.is_empty(),"Finishing must create only the intended physical goods on the worktable")
  for id in d.inputs:check(int(g.materials[id])==int(original[id])-int(d.inputs[id]),"A whole manual batch must consume exactly one recipe's actual materials")
  check(not M.finish(g,d.station,tool).ok and s.outputs.size()==int(d.qty),"Finishing the same batch twice must be impossible")
  var output=s.outputs[0];var uid=str(output.item.uid)
  g.shelf_placement=func(_batch):return false
  check(not M.store(g,d.station,uid).ok and s.outputs.size()==int(d.qty),"A full shop must leave the cooked item safe on its worktable")
  g.shelf_placement=func(_batch):return true
  check(M.store(g,d.station,uid).ok and g.stock.size()==1 and g.stock[0].uid==uid,"Carrying a finished product to the crate must transfer that same unique item")
  check(not M.store(g,d.station,uid).ok and g.stock.size()==1,"A finished item cannot be stored twice")
 var g=game();var original=int(g.materials.grain)
 var piece=M.take(g,"kitchen","grain",Vector2(.4,.3)).piece
 check(g.materials.grain==original-1 and M.return_piece(g,"kitchen",piece.uid).ok and g.materials.grain==original,"Returning an untouched portion must refund it exactly once")
 check(not M.return_piece(g,"kitchen",piece.uid).ok and g.materials.grain==original,"A returned portion cannot refund twice")
 check(not M.select_recipe(g,"kitchen","pie").ok,"Locked workshop recipes remain locked")
 piece=M.take(g,"kitchen","grain",Vector2(.4,.3)).piece;piece.inside=true
 check(not M.mix(g,"kitchen",.2).ok and M.state(g,"kitchen").mix==0,"A wrong or incomplete mixture cannot be stirred into a valid batch")
 var path="res://tests/manual-work-save.json"
 g.workbenches.kitchen.poses.vessel={"x":.5,"y":.7,"a":.2}
 g.save_to(path)
 var restored=E.new(1)
 check(restored.load_from(path) and equivalent(restored.workbenches,g.workbenches),"Workbench portions and exact poses must survive a save/load")
 var old_data=JSON.parse_string(FileAccess.get_file_as_string(path))
 old_data.version=15;old_data.erase("workbenches");old_data.erase("renovation")
 var old_file=FileAccess.open(path,FileAccess.WRITE);old_file.store_string(JSON.stringify(old_data));old_file.close()
 restored=E.new(1)
 check(restored.load_from(path) and restored.workbenches.is_empty() and restored.renovation.is_empty() and restored.coins==g.coins,"A version-15 save must gain empty workbenches without changing its existing possessions")
 g=game();g.start_recipe("heal");var herb=int(g.materials.herb)
 check(not M.claim_legacy(g,"alchemy").ok,"Old in-progress jobs must keep their promised maturation day")
 g.day+=1
 check(M.claim_legacy(g,"alchemy").ok and g.jobs.is_empty() and g.materials.herb==herb and M.state(g,"alchemy").outputs.size()==2,"A saved old batch must move onto the new worktable without charging or cooking it again")
 for d in P.UPGRADES:
  g=game()
  for level in range(1,int(d.max)+1):
   var cash=g.coins
   check(R.begin(g,d.id).ok and g.coins==cash,"Picking a furnishing must not charge before it is actually installed")
   check(not R.place(g,Vector2(-100,-100)).ok,"Furniture cannot be installed outside its usable architectural location")
   check(R.place(g,R.slot(d.id,level).get_center()).ok,"Each upgrade must have a valid place in the actual shop")
   var points=R.nails(g)
   for i in range(4):
    var hit=R.hit(g,points[i])
    check(hit.ok,"All four physical nails must be installable")
    if i<3:check(g.coins==cash and int(g.furnishings[d.id])==level-1,"Partial carpentry must not spend or grant an upgrade early")
   check(g.renovation.is_empty() and int(g.furnishings[d.id])==level and g.coins==cash-int(d.cost)*level,"The last nail must install and charge the upgrade exactly once")
   check(not R.hit(g,points[-1]).ok and g.coins==cash-int(d.cost)*level,"Repeated hammer strokes cannot grant another upgrade")
  check(not R.begin(g,d.id).ok,"Completed furnishings cannot exceed their existing maximum")
 g=game();var money=g.coins
 R.begin(g,"lights");R.place(g,R.slot("lights").get_center());R.hit(g,R.nails(g)[0]);g.save_to(path)
 restored=E.new(1)
 check(restored.load_from(path) and restored.renovation.nails[0] and restored.coins==money,"Partly nailed furniture must resume after reloading without an advance charge")
 R.cancel(restored)
 check(restored.renovation.is_empty() and restored.coins==money and restored.furnishings.lights==0,"Putting a project aside must preserve money and the existing shop")
 var bench=preload("res://scripts/craft_table.gd").new()
 var vessel=preload("res://scripts/craft_body.gd").new()
 var art=preload("res://scripts/craft_art.gd")
 vessel.data=art.geometry(art.texture("tools","flask"),112,"test-flask")
 bench.station="alchemy"
 var placed=bench.supported_release(vessel,Vector2(1035,510),0)
 check(placed.y+vessel.data.size.y*.5<508,"Letting go of a vial partway through its raised stand must resolve it above the solid support")
 var below=bench.supported_release(vessel,Vector2(1035,600),PI*.5)
 check(below.y-vessel.data.size.x*.5>518,"An object entirely below a raised stand must remain in the lower workspace")
 bench.station="kitchen"
 vessel.data=art.geometry(art.texture("tools","bowl"),255,"test-bowl")
 placed=bench.supported_release(vessel,Vector2(932,350),0)
 check(placed.y+vessel.data.size.y*.5<bench.fire_area().position.y,"A hand-placed cooking vessel must resume physics above the stove rather than halfway inside its grate")
 vessel.free();bench.free()
 DirAccess.remove_absolute(path)
 print("MANUAL_WORK_TESTS: ",passed," passed; ",failed," failed")
 quit(0 if failed==0 else 1)
