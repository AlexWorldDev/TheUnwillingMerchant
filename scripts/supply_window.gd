extends Control
const R=preload("res://scripts/supply_routes.gd")
const P=preload("res://scripts/production.gd")
var host:Control
var selected:String="shop"
var map:Control
var detail:Control
var drafts:Dictionary={}
var readouts:Dictionary={}
var total:Label
var send:Button
var notice:Label
var message:String=""

func _ready():
 name="SupplyWindow"
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(1540,930)
 map=preload("res://scripts/supply_map.gd").new()
 map.host=host;map.selected=selected
 map.position=Vector2(28,114);map.size=Vector2(920,620)
 map.place_selected.connect(select_place)
 add_child(map)
 var legend=host.text_at(self,"Сорочий двор и окрестные земли",Rect2(44,752,890,34),23,host.INK,true)
 legend.mouse_filter=Control.MOUSE_FILTER_IGNORE
 host.text_at(self,"Местные телеги идут от ворот к воротам. Дальний тракт связывает посад с купеческими стоянками.",Rect2(44,798,870,68),19,host.MUTED)
 detail=host.box(self,Rect2(972,108,540,760))
 build_detail()

func select_place(id:String):
 selected=id;map.selected=id;message=""
 build_detail()

func current_order() -> Dictionary:
 for order in host.game.orders:
  if str(order.supplier)==selected: return order
 return {}

func build_detail():
 for child in detail.get_children():
  detail.remove_child(child);child.queue_free()
 readouts.clear()
 notice=null;send=null;total=null
 host.paper(detail,Rect2(Vector2.ZERO,detail.size))
 if selected=="shop": build_home();return
 var place=R.place(selected)
 if place.is_empty(): return
 host.text_at(detail,place.name,Rect2(20,18,500,64),24,host.INK,true)
 var order=current_order()
 if not order.is_empty(): build_manifest(place,order);return
 host.text_at(detail,place.description,Rect2(20,91,500,82),18,host.MUTED)
 var unlocked=int(host.game.furnishings.supplies)>=int(place.level)
 var terms="Поднесут сегодня" if int(place.days)==0 else "Дорога: %d дн. · извоз %d мон." % [int(place.days),int(place.fee)]
 host.text_at(detail,terms,Rect2(20,178,500,29),19,host.INK,true)
 if not drafts.has(selected): drafts[selected]={}
 var offers=R.offers(selected)
 var body=host.scroll_area(detail,Rect2(18,221,508,350),offers.size()*72)
 for i in range(offers.size()):
  var offer:Dictionary=offers[i]
  var card=host.box(body,Rect2(0,i*72,487,68))
  var label=host.text_at(card,offer.name,Rect2(5,1,295,30),19,host.INK,true)
  label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  label.autowrap_mode=TextServer.AUTOWRAP_OFF
  label.tooltip_text=offer.name
  var stored=int(host.game.materials.get(offer.id,0)) if offer.type=="material" else host.game.stock.filter(func(item): return item.id==offer.id).size()
  var price=host.text_at(card,"%d мон./шт. · запас %d" % [int(offer.unit),stored],Rect2(5,34,295,27),16,host.MUTED)
  price.autowrap_mode=TextServer.AUTOWRAP_OFF
  price.clip_text=true
  var minus=host.button(card,"−",Rect2(309,12,43,39),func(): change_quantity(offer,-1))
  minus.name="CargoMinus_"+offer.key.replace(":","_")
  var number=host.text_at(card,"0",Rect2(355,15,69,33),23,host.INK,true)
  number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  number.name="CargoQuantity_"+offer.key.replace(":","_")
  var plus=host.button(card,"+",Rect2(427,12,43,39),func(): change_quantity(offer,1))
  plus.name="CargoPlus_"+offer.key.replace(":","_")
  readouts[offer.key]={"number":number,"minus":minus,"plus":plus,"offer":offer}
 total=host.text_at(detail,"",Rect2(22,590,494,39),25,host.INK,true)
 total.name="CargoTotal"
 send=host.button(detail,"Отправить за грузом",Rect2(22,646,494,49),send_order,true)
 send.name="CargoSend"
 send.disabled=not unlocked
 notice=host.text_at(detail,"",Rect2(22,704,494,51),17,host.MUTED)
 notice.name="CargoNotice"
 update_invoice()

func change_quantity(offer:Dictionary,delta:int):
 var draft:Dictionary=drafts[selected]
 draft[offer.key]=clampi(int(draft.get(offer.key,0))+delta,0,int(offer.limit))
 message=""
 update_invoice()

func update_invoice():
 var selection:Dictionary=drafts[selected]
 for key in readouts:
  var row:Dictionary=readouts[key]
  var quantity=int(selection.get(key,0))
  row.number.text=str(quantity)
  row.minus.disabled=quantity==0
  row.plus.disabled=quantity>=int(row.offer.limit)
 var place=R.place(selected)
 var quote=R.quote(selected,selection)
 var locked=int(host.game.furnishings.supplies)<int(place.level)
 var affordable=quote.ok and host.game.cash_box_coins()>=int(quote.get("cost",0))
 total.text="Всего: %d монет" % int(quote.cost) if quote.ok else "Накладная пуста" if selection.values().all(func(v): return int(v)==0) else "На телеге не хватит места"
 send.disabled=locked or not quote.ok or not affordable or not host.game.can_work()
 notice.text=message
 if notice.text.is_empty():
  if locked: notice.text="Для этого пути ещё нужен договор с купцами у ворот."
  elif not host.game.can_work(): notice.text="Сначала закончим начатый расчёт."
  elif quote.ok and not affordable: notice.text="В кассе не хватает монет."
  elif quote.ok: notice.text="За товар: %d · за дорогу: %d" % [int(quote.goods_cost),int(quote.fee)]

func send_order():
 var result=host.game.order_cargo(selected,drafts[selected])
 message=str(result.text)
 if result.ok:
  message=""
  drafts[selected]={}
  host.refresh();host.persist()
  build_detail()
 else: update_invoice()

func build_manifest(place:Dictionary,order:Dictionary):
 var ready=int(order.ready_day)<=host.game.day
 host.text_at(detail,"У ворот лавки" if ready else "Обоз в пути",Rect2(22,95,494,37),25,host.GREEN if ready else host.INK,true)
 host.text_at(detail,"Груз можно разобрать." if ready else "Прибытие утром дня %d" % int(order.ready_day),Rect2(22,141,494,34),20,host.MUTED)
 var cargo=R.manifest(order)
 var body=host.scroll_area(detail,Rect2(20,200,506,320),cargo.size()*57)
 for i in range(cargo.size()):
  var line:Dictionary=cargo[i]
  host.text_at(body,R.cargo_name(line),Rect2(4,i*57,378,50),20,host.INK)
  var amount=host.text_at(body,"×%d" % int(line.qty),Rect2(391,i*57,79,40),23,host.INK,true)
  amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var legacy=P.lookup(P.SUPPLIERS,str(order.supplier))
 host.text_at(detail,"Оплачено: %d монет" % int(order.get("cost",legacy.get("cost",0))),Rect2(22,541,494,38),25,host.INK,true)
 if order.has("town_delays") and not order.town_delays.is_empty():
  host.text_at(detail,"На дороге задержка. День прибытия учтён в накладной.",Rect2(22,582,494,54),17,host.RED)
 var receive=host.button(detail,"Разобрать груз" if ready else "Ждём обоз",Rect2(22,646,494,48),func(): receive_order(str(order.uid)),ready,not ready or not host.game.can_work())
 receive.name="CargoReceive"
 host.text_at(detail,message,Rect2(22,702,494,53),16,host.MUTED)

func receive_order(uid:String):
 var before=host.game.orders.size()
 message=host.game.receive_order(uid)
 if host.game.orders.size()<before: message="Груз разобрали. Всё доставлено в лавку."
 host.refresh();host.persist()
 build_detail()

func build_home():
 host.text_at(detail,"Сорочий двор",Rect2(22,20,494,44),28,host.INK,true)
 host.text_at(detail,"Наша лавка у городских рядов",Rect2(22,76,494,58),20,host.MUTED)
 if host.game.orders.is_empty():
  host.text_at(detail,"У ворот тихо.\n\nЗаказанных обозов пока нет.",Rect2(28,194,470,170),24,host.INK)
 else:
  var body=host.scroll_area(detail,Rect2(18,160,508,482),host.game.orders.size()*145)
  for i in range(host.game.orders.size()):
   var order:Dictionary=host.game.orders[i]
   var place=R.place(str(order.supplier))
   var title:String=place.get("name",str(order.supplier))
   var ready=int(order.ready_day)<=host.game.day
   var card=host.paper(body,Rect2(0,i*145,485,136))
   host.text_at(card,title,Rect2(15,10,452,49),20,host.INK,true)
   host.text_at(card,"Прибыл к лавке" if ready else "В пути · утро дня %d" % int(order.ready_day),Rect2(15,62,452,27),18,host.GREEN if ready else host.MUTED)
   host.button(card,"Накладная",Rect2(15,95,452,30),func(): select_place(str(order.supplier))).name="CargoInvoice_"+str(order.supplier)
 host.text_at(detail,message,Rect2(22,671,494,66),18,host.MUTED)
