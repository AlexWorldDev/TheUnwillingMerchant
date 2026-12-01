extends SceneTree
const Economy=preload("res://scripts/economy.gd")
var failures=0
func check(ok: bool,message: String):
 if not ok:
  failures+=1
  push_error(message)
func _initialize():
 var game=Economy.new(45)
 game.start()
 check(game.visitor.is_empty() and not game.trading_open and not game.closed,"A new morning must be quiet, shuttered and not charged as a closed day")
 game.next_visitor()
 check(game.visitor.is_empty(),"Customers must not appear before the shutters open")
 var path="res://tests/day-cycle-save.json"
 var saved=game.save_to(path)
 var restored=Economy.new(1)
 var loaded=restored.load_from(path)
 check(saved and loaded and not restored.trading_open and not restored.closed and restored.visitor.is_empty(),"A saved quiet morning must reload quietly")
 var opened=game.open_shop()
 var first=game.visitor.duplicate(true)
 check(opened and game.trading_open and not first.is_empty(),"Opening shutters must start the first real visit")
 check(not game.open_shop() and game.visitor==first,"Repeated opening must not replace a customer")
 game.capacity=1
 game.refuse()
 game.next_visitor()
 check(game.visitor.is_empty() and game.trading_open and not game.closed,"After the final visit the shop must wait open for the bell")
 game.coins=1000
 game.upgrade_furniture("sign")
 game.next_visitor()
 check(game.capacity==1 and game.visitor.is_empty(),"Evening improvements must not summon another guest after the last customer")
 var coins=game.coins
 var fee=game.daily_fee()
 game.close_day()
 game.close_day()
 check(game.closed and not game.trading_open and game.coins==coins-fee,"The bell must close the day and charge exactly once")
 game.advance_day()
 check(game.day==2 and not game.closed and not game.trading_open and game.visitor.is_empty(),"The next morning must again wait behind closed shutters")
 game.open_shop()
 saved=game.save_to(path)
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(path))
 legacy.version=6
 legacy.erase("trading_open")
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(legacy))
 file.close()
 loaded=restored.load_from(path)
 check(saved and loaded and restored.trading_open and not restored.visitor.is_empty(),"An old mid-trade save must retain its current customer")
 DirAccess.remove_absolute(path)
 print("SHOP_DAY_MODEL: quiet mornings, shutter opening, final guest, bell accounting, next morning and legacy saves; failures: ",failures)
 quit(0 if failures==0 else 1)
