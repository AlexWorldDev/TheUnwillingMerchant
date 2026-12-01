extends SceneTree
const E=preload("res://scripts/economy.gd")
const T=preload("res://scripts/town_simulation.gd")
const Content=preload("res://scripts/town_content.gd")
const Portraits=preload("res://scripts/portrait_library.gd")
var passed=0
var failed=0
func check(value:bool,message:String):
 if value: passed+=1
 else: failed+=1; push_error(message)
func game(seed_value:int=771) -> E:
 var g=E.new(seed_value)
 g.start(); g.coins=10000; g.trading_open=true
 g.town.events=[]; g.town.stories=[]
 return g
func story(g:E,d:Dictionary) -> Dictionary:
 var e={"id":d.id,"definition":Content.STORIES.find(d),"actors":[0,4,6],"step":0,"due":1,"state":"waiting","helped":false,"choices":[],"outcome":"","last_words":"","trade_uid":""}
 g.town.stories.append(e)
 return e
func visit(g:E,e:Dictionary,stage:int):
 g.visitor={"type":"story","person":e.actors[stage],"event_id":e.id,"major":false}
func event_game(id:String) -> E:
 var g=game()
 T.force_event(g.town,id,2,1.0)
 T.tick(g.town,2)
 return g
func _initialize():
 check(Content.STORIES.size()==150 and Content.EVENTS.size()==100,"The authored banks must be five times their original sizes")
 check(Portraits.ENTRIES.size()==160,"One hundred original citizens plus sixty reserve paintings must exist")
 var hashes:Dictionary={}
 for entry in Portraits.ENTRIES:
  var image=Image.new()
  image.load_png_from_buffer(FileAccess.get_file_as_bytes(entry.asset))
  check(image!=null and image.get_size()==Vector2i(512,512),"Every citizen must have its own full-resolution512px sprite: "+str(entry.id))
  if image==null: continue
  image.convert(Image.FORMAT_RGBA8)
  hashes[hash(image.get_data())]=true
  var clear=0
  for y in range(0,512,8):
   for x in range(0,512,8):
    if image.get_pixel(x,y).a<.1: clear+=1
  check(clear>100,"Painted people need actual alpha, not a rectangular background: "+str(entry.id))
 check(hashes.size()==160,"All one hundred sixty paintings must be distinct image data")
 var original=E.new(93); original.start()
 var used:Dictionary={}
 for p in original.people():
  used[p.portrait_id]=true
  var art:Dictionary=Portraits.ENTRIES[int(p.portrait_id)]
  check(art.gender==p.gender and (int(art.age)<16)==(int(p.age)<16),"Assigned paintings must agree with gender and child/adult age")
 check(used.size()==100 and original.people().all(func(p): return not p.met),"The initial cast must have one hundred unique faces and no known strangers")
 for d in Content.STORIES.slice(30):
  for help in [true,false]:
   var g=game(); var e=story(g,d); var loan_uid=""
   for stage in range(3):
    visit(g,e,stage)
    if stage<2:
     var action:String=d.action
     if action not in ["donate","lend"]:
      var before=g.coins
      var served_before=g.served
      var result=g.choose_story("ask")
      check(result.ok and result.conversation and e.step==stage and g.coins==before and g.served==served_before,"Questions must reveal detail without spending, advancing or consuming visits")
      check(not T.words(g.town,g.visitor).contains("{") and not T.choices(g.town,g.visitor).any(func(c): return c.id=="ask"),"An answered question must persist and not repeat on this page")
     if help and action in ["donate","lend"]:
      var item=g.clean_item(d.item); loan_uid=str(item.uid) if loan_uid.is_empty() else loan_uid
      g.stock.append(item)
     var result=g.choose_story("help" if help else "decline")
     check(result.ok,"Each authored story action must work: "+d.id)
     if help and action=="trade":
      check(g.visitor.type in ["buyer","seller"] and not int(e.step) in e.get("fulfilled",[]),"A promised trade must not count before actual settlement")
      if g.visitor.type=="buyer":
       var item=g.clean_item(d.item)
       item.location="counter"; g.stock.append(item)
       check(g.select_buyer_stock(item.uid),"A story customer must select a real item from our stock")
      var paid=g.negotiate(int(g.visitor.offer))
      check(paid.ok and e.helped and int(e.step) in e.fulfilled,"An actual settled trade must fulfill the story contract")
      if not g.visitor.is_empty(): g.refuse()
    else:
     var result=g.choose_story("listen")
     check(result.ok and e.state=="finished","Both branches of every family arc must reach a saved ending")
   if help and d.action=="lend": check(g.stock.any(func(i): return str(i.uid)==loan_uid) and e.loan.is_empty(),"A loan must return the same physical item, not generate a replacement")
 var g=event_game("salt_shortage")
 var food=g.clean_item("bread")
 check(T.market_multiplier(g.town,food)>1,"A shortage must actually raise the affected market price")
 var orders=[{"supplier":"test","ready_day":4}]
 g=event_game("long_rains")
 T.adjust_deliveries(g.town,orders,2)
 check(orders[0].ready_day==6,"Long rains must delay real deliveries")
 T.adjust_deliveries(g.town,orders,3)
 check(orders[0].ready_day==6,"The same event must not repeatedly postpone an order forever")
 var arrived=[{"supplier":"test","ready_day":1}]
 T.adjust_deliveries(g.town,arrived,2)
 check(arrived[0].ready_day==1,"A new crisis must not delay a wagon which already arrived before that morning")
 g=game(); var before=g.town.housing
 var r=T.random(g.town)
 T.apply_effects(g.town,r,2,{"housing":12,"food_output":8,"migrants":4,"education":.5},1,0)
 check(g.town.housing==before+12 and g.people().size()==104 and g.town.food_output==113,"Construction and migration must change real capacity, production and actual citizens")
 check(float(g.citizen(0).education)==.5,"Education must persist on the actual residents")
 var old=g.town.duplicate(true);old.erase("content_version")
 old.stories=[];old.events=[]
 var ids=old.residents.map(func(p): return p.portrait_id)
 T.upgrade_content(old,40)
 check(old.content_version==3 and old.stories.size()>0 and old.events.size()>0 and old.residents.map(func(p): return p.portrait_id)==ids,"Existing saves must gain future content without replacing people or their portraits")
 var snapshot=JSON.stringify(old)
 T.upgrade_content(old,41)
 check(JSON.stringify(old)==snapshot,"Content migration must run only once")
 var save="res://tests/expansion-save.json"
 original.save_to(save)
 var restored=E.new(1)
 check(restored.load_from(save) and restored.people().map(func(p): return p.portrait_id)==original.people().map(func(p): return p.portrait_id),"Save/load must preserve every assigned painted identity")
 DirAccess.remove_absolute(save)
 print("TOWN_EXPANSION_TESTS: ",passed," passed; ",failed," failed")
 quit(0 if failed==0 else 1)
