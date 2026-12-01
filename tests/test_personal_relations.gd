extends SceneTree
const Economy=preload("res://scripts/economy.gd")
const R=preload("res://scripts/trade_relations.gd")
const Citizens=preload("res://scripts/citizens.gd")
var failures=0
func check(ok: bool,message: String):
 if not ok:
  failures+=1
  push_error(message)

func buyer() -> Economy:
 var game=Economy.new(36)
 game.start(true)
 var item=game.clean_item("dagger")
 game.stock=[item]
 var request=game.buyer_request("dagger",1,1)
 # Legacy fixed-price fixture isolates relationship arithmetic from new rolls.
 request.erase("bargaining")
 request.erase("authenticity")
 request.offer_rate=roundi(40.0/game.price(item)*10000)
 request.initial_rate=request.offer_rate
 request.limit_rate=roundi(60.0/game.price(item)*10000)
 game.visitor={"type":"buyer","person":1,"requests":[request]}
 game.select_buyer_stock(item.uid)
 return game

func seller() -> Economy:
 var game=Economy.new(36)
 game.start(true)
 game.coins=1000
 var item=game.clean_item("dagger")
 game.visitor={"type":"seller","person":0,"offers":[{"item":item,"offer":40,"initial_offer":40,"limit":20,"limit_base":20,"patience":3,"turns":0}]}
 game.select_offer(item.uid)
 return game

func _initialize():
 check(is_equal_approx(R.success_bonus(40,40,false),.4),"Accepting the original40 offer must give0.4")
 check(is_equal_approx(R.success_bonus(50,40,false),.28125),"A50 sale against an original40 offer must apply0.75 squared")
 check(is_equal_approx(R.success_bonus(30,40,true),.16875),"Buying for30 instead of the requested40 must use the symmetric discount penalty")
 check(is_equal_approx(R.success_bonus(50,40,true),.5),"A better price for the customer must not receive an adverse multiplier")
 check(R.success_bonus(100,40,false)==0,"An extreme markup must not turn a negative multiplier into a positive bonus")
 check(is_equal_approx(R.failed_loss(40),-.4),"A rejected40 quote must cost the specified1 percent")
 var sale=buyer()
 var result=sale.negotiate(50)
 check(result.ok and is_equal_approx(sale.personal_relation(1),.28125),"A real buyer sale must apply the exact fractional bonus")
 check(sale.personal_relation(0)==0,"A trade with Oswald must not change Marfa's own relationship")
 check(sale.citizen_record(1).trades==1 and sale.citizen_record(1).volume==50,"Each NPC must keep their own completed trade history")
 var purchase=seller()
 result=purchase.negotiate(30)
 check(result.ok and is_equal_approx(purchase.personal_relation(0),.16875),"A real seller purchase must apply the symmetric formula")
 var haggling=buyer()
 var uid: String=haggling.stock[0].uid
 result=haggling.negotiate(90)
 check(not result.ok and is_equal_approx(haggling.personal_relation(1),-.4),"A rejected excessive asking price must damage only this client's relationship")
 var counter=int(haggling.visitor.offer)
 haggling.select_buyer_stock(uid)
 check(haggling.visitor.initial_offer==40 and haggling.visitor.offer==counter,"Reselecting an item after a counteroffer must preserve the original quote")
 var mid_path="res://tests/personal-mid-bargain.json"
 var mid_saved=haggling.save_to(mid_path)
 var mid_loaded=Economy.new(1)
 var mid_restored=mid_loaded.load_from(mid_path)
 mid_loaded.select_buyer_stock(uid)
 check(mid_saved and mid_restored and mid_loaded.visitor.initial_offer==40 and mid_loaded.visitor.offer==counter,"Saving in the middle of bargaining must preserve the first quote and the counteroffer")
 DirAccess.remove_absolute(mid_path)
 result=haggling.negotiate(50)
 check(result.ok and is_equal_approx(haggling.personal_relation(1),-.4+.28125),"The final bonus must use40, never the changed counteroffer")
 haggling=seller()
 uid=str(haggling.visitor.item.uid)
 haggling.negotiate(5)
 haggling.select_offer(uid)
 check(haggling.visitor.initial_offer==40,"Switching seller goods must not rebase the starting quote")
 result=haggling.negotiate(30)
 check(result.ok and is_equal_approx(haggling.personal_relation(0),-.4+.16875),"Seller haggling must preserve accumulated failures and the initial quote")
 var friend=seller()
 friend.visitor.limit_base=50
 friend.visitor.initial_offer=80
 friend.visitor.offer=80
 friend.change_personal_relation(0,100)
 result=friend.negotiate(45)
 check(result.ok,"A friendly seller must accept a lower offer using the actual personal standing")
 var enemy=seller()
 enemy.visitor.limit_base=50
 enemy.visitor.initial_offer=80
 enemy.visitor.offer=80
 enemy.change_personal_relation(0,-100)
 result=enemy.negotiate(45)
 check(not result.ok,"An unfriendly seller must reject the same offer")
 friend=buyer()
 friend.visitor.limit_base=50
 friend.change_personal_relation(1,100)
 check(friend.negotiate(55).ok,"A friendly buyer must be willing to pay more")
 enemy=buyer()
 enemy.visitor.limit_base=50
 enemy.change_personal_relation(1,-100)
 check(not enemy.negotiate(55).ok,"An unfriendly buyer must reject that same higher price")
 var blocked=seller()
 blocked.coins=0
 blocked.negotiate(50)
 check(blocked.personal_relation(0)==0,"Lacking coins must not count as a rejected negotiation")
 sale.change_personal_relation(0,999)
 check(sale.personal_relation(0)==100,"Personal relations cannot exceed100")
 sale.change_personal_relation(0,-999)
 check(sale.personal_relation(0)==-100,"Personal relations cannot fall below-100")
 var path="res://tests/personal-relations-save.json"
 var saved=sale.save_to(path)
 var restored=Economy.new(1)
 var loaded=restored.load_from(path)
 check(saved and loaded and is_equal_approx(restored.personal_relation(1),.28125) and restored.citizen_record(1).trades==1,"Fractional personal standing and individual histories must survive saving")
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(path))
 legacy.version=6
 legacy.erase("personal_relations")
 legacy.erase("citizen_records")
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(legacy))
 file.close()
 loaded=restored.load_from(path)
 check(loaded and restored.personal_relation(1)==0 and restored.coins==sale.coins,"Old saves must migrate with neutral new relationships and unchanged money")
 DirAccess.remove_absolute(path)
 var ids: Dictionary={}
 for person in Citizens.PEOPLE:
  ids[person.id]=true
 check(ids.size()==18,"All18 citizens must have different stable identities")
 var city=Economy.new(874)
 city.start(true)
 city.capacity=1000
 var seen: Dictionary={}
 for i in range(360):
  seen[city.citizen(int(city.visitor.person)).id]=true
  city.refuse()
  city.next_visitor()
 check(seen.size()==Economy.Town.eligible(city.town).size(),"The customer generator must draw from the living adult city, without inventing or revealing other people")
 print("PERSONAL_RELATIONS: exact price formula, repeated bargaining anchors, rejection losses, individual identity/history, price limits, bounds, save migration and18-citizen sampling; failures: ",failures)
 quit(0 if failures==0 else 1)
