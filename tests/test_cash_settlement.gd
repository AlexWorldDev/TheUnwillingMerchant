extends SceneTree
const E=preload("res://scripts/economy.gd")
var passed=0
var failed=0
func check(ok: bool,message: String):
 if ok: passed+=1
 else:
  failed+=1
  push_error(message)

func seller() -> E:
 var g=E.new(83)
 g.start()
 g.trading_open=true
 var item=g.clean_item("bottle")
 g.visitor={"type":"seller","person":0,"offers":[{"item":item,"offer":40,"initial_offer":40,"limit":20,"limit_base":20,"patience":3,"turns":0}]}
 g.select_offer(item.uid)
 return g

func buyer() -> E:
 var g=E.new(97)
 g.start()
 g.trading_open=true
 var item=g.clean_item("dagger")
 item.location="counter"
 g.stock=[item]
 g.visitor={"type":"buyer","person":1,"requests":[g.buyer_request(item.id,1,1)],"bargaining_visit":{"budget":200,"spent":0,"urgent":false,"urgency_points":0.0}}
 g.select_buyer_stock(item.uid)
 return g

func _initialize():
 var g=seller()
 var count=g.stock.size()
 var result=g.negotiate(40,true)
 check(result.ok and result.pending and g.coins==180 and g.stock.size()==count and g.personal_relation(0)==0,"Agreeing a price must not yet transfer money, ownership or relationship credit")
 check(not g.select_offer(str(g.visitor.item.uid)),"The pending agreement must keep its chosen item fixed until settlement")
 var pile=g.withdraw_cash(25)
 var uid=str(pile.uid)
 check(g.coins==180 and g.cash_box_coins()==155 and g.withdraw_cash(156).is_empty(),"Cash extraction must reserve actual coins without creating spending or allowing double withdrawal")
 result=g.pay_cash_pile(uid)
 check(result.partial and g.pending_trade.paid==25 and g.coins==180 and g.stock.size()==count,"A partial physical payment must leave the sale pending")
 pile=g.withdraw_cash(15)
 result=g.pay_cash_pile(str(pile.uid))
 check(result.settled and g.pending_trade.is_empty() and g.coins==140 and g.cash_box_coins()==140 and g.stock.size()==count+1 and is_equal_approx(g.personal_relation(0),.4),"The final pile must complete the exact transfer once, including ownership and normal relationship credit")
 check(not g.pay_cash_pile(str(pile.uid)).ok and g.coins==140,"A consumed pile cannot pay twice")
 g=seller()
 g.negotiate(40,true)
 pile=g.withdraw_cash(50)
 result=g.pay_cash_pile(str(pile.uid))
 check(result.settled and g.coins==140 and g.cash_piles.size()==1 and g.cash_piles[0].amount==10 and g.cash_box_coins()==130,"Overpayment must leave real change on the counter instead of charging extra or duplicating money")
 uid=str(g.cash_piles[0].uid)
 g.deposit_cash(uid)
 check(g.coins==140 and g.cash_box_coins()==140 and g.cash_piles.is_empty(),"Collecting one's own change must return it to the box without crediting it twice")
 g=buyer()
 var amount=int(g.visitor.offer)
 result=g.negotiate(amount,true)
 check(result.pending and g.cash_piles.size()==1 and g.cash_piles[0].owner=="client" and g.coins==180 and g.stock.size()==1,"A buying client must put their payment on the counter while the item still belongs to us")
 uid=str(g.cash_piles[0].uid)
 result=g.deposit_cash(uid)
 check(result.settled and g.coins==180+amount and g.stock.is_empty() and g.pending_trade.is_empty(),"Depositing the client's coins must finish the sale and remove the sold item")
 check(not g.deposit_cash(uid).ok and g.coins==180+amount,"The same client payment cannot be deposited again")
 g=seller()
 g.negotiate(40,true)
 pile=g.withdraw_cash(10)
 g.pay_cash_pile(str(pile.uid))
 pile=g.withdraw_cash(30)
 uid=str(pile.uid)
 var path="res://tests/cash-settlement-save.json"
 var saved=g.save_to(path)
 var loaded=E.new(1)
 var restored=loaded.load_from(path)
 check(saved and restored and loaded.pending_trade.paid==10 and loaded.cash_pile(uid).location=="counter" and loaded.coins==180 and loaded.cash_box_coins()==140,"Reloading a held partial payment must retain reservations and put the recoverable stack on the counter")
 result=loaded.pay_cash_pile(uid)
 check(result.settled and loaded.coins==140 and loaded.stock.size()==3,"A saved partial transaction must settle exactly once")
 g=buyer()
 amount=int(g.visitor.offer)
 g.negotiate(amount,true)
 uid=str(g.cash_piles[0].uid)
 g.cash_piles[0].in_transit=true
 g.save_to(path)
 loaded=E.new(2)
 loaded.load_from(path)
 check(not loaded.cash_pile(uid).in_transit and loaded.coins==180,"Reloading midway through deposit animation must not grant money early")
 loaded.deposit_cash(uid)
 check(loaded.coins==180+amount,"The restored incoming payment must remain collectible")
 g=seller()
 g.negotiate(40,true)
 pile=g.withdraw_cash(10)
 g.pay_cash_pile(str(pile.uid))
 g.refuse()
 check(g.coins==180 and g.cash_box_coins()==180 and g.pending_trade.is_empty() and g.cash_piles.is_empty(),"Abandoning a pending deal must return reserved coins without gifting or losing the item")
 g=seller()
 g.withdraw_cash(50)
 g.close_day()
 check(g.cash_piles.is_empty() and g.coins==176 and g.cash_box_coins()==176,"Closing must collect loose own currency before daily costs")
 DirAccess.remove_absolute(path)
 print("CASH_SETTLEMENT_TESTS: ",passed," passed; ",failed," failed; escrow, partial payment, real change, atomic ownership, persistent in-flight money and no duplication")
 quit(0 if failed==0 else 1)
