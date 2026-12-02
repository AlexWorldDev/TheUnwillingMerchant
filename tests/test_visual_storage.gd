extends SceneTree
## Ownership and the physical location replace the former cell layout checks.
const E=preload("res://scripts/economy.gd")
var passed=0
var failed=0
func check(ok: bool,why: String):
 if ok:
  passed+=1
 else:
  failed+=1
  push_error(why)
func _initialize():
 var game=E.new(71)
 game.start(true)
 check(game.stock.size()==2 and game.stock[0].location=="shelf","Starting goods belong on the physical shelves")
 var original=game.stock.duplicate(true)
 var item=game.clean_item("dagger")
 item.physics_x=.52
 item.physics_y=.70
 item.physics_angle=.319
 game.visitor={"type":"seller","person":0,"offers":[{"item":item,"offer":30,"limit":20,"patience":3,"turns":0}]}
 game.layout_offers()
 game.select_offer(item.uid)
 var coins=game.coins
 var result=game.negotiate(30)
 check(result.ok and game.coins==coins-30,"Buying pays exactly once")
 check(game.stock.size()==3 and game.stock.back().uid==item.uid and game.stock.back().location=="counter","Buying transfers ownership but leaves the item on the counter")
 check(is_equal_approx(game.stock.back().physics_angle,.319) and game.stock.back().physics_x==.52,"Buying preserves the exact physical pose")
 check(not game.negotiate(30).ok and game.stock.size()==3,"The same seller's item cannot be bought twice")
 game.stock.back().location="shelf"
 var path="res://tests/physical-ownership-save.json"
 check(game.save_to(path),"Physical stock saves")
 var restored=E.new(1)
 check(restored.load_from(path) and restored.stock==game.stock,"Physical ownership, defects, poses and locations survive loading")
 DirAccess.remove_absolute(path)
 var presented=game.stock.back()
 presented.location="counter"
 # This fixture tests outstanding requests, independently of a resident's
 # generated poverty or the separate exhausted-budget end-of-visit rule.
 game.citizen(1).wealth=1000
 game.visitor={"type":"buyer","person":1,"requests":[game.buyer_request("dagger",1,1),game.buyer_request("relic",1,1)]}
 check(game.select_buyer_stock(presented.uid),"A physically presented owned item can satisfy a buyer request")
 result=game.negotiate(game.visitor.offer)
 check(result.ok and game.stock.size()==2 and game.stock==original,"Selling removes only the presented UID and preserves shelf belongings")
 check(game.visitor.get("requests",[]).size()==1 and game.visitor.get("requests",[])[0].id=="relic","A missing requested item remains pending")
 print("VISUAL_STORAGE_TESTS: %d passed, %d failed" % [passed,failed])
 quit(0 if failed==0 else 1)
