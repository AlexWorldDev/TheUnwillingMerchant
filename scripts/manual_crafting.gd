extends RefCounted
## Saved hands-on work. A portion leaves the pantry once, when picked up.
const P=preload("res://scripts/production.gd")
const DURATIONS={"bread":9.0,"stew":7.0,"soup":7.0,"pie":10.0,"pickles":8.0,"roast":8.0,"cheese":8.0,"mead":9.0,"heal":7.0,"salve":7.0,"sleep":8.0,"perfume":9.0,"tonic":7.0,"ink":7.0,"antidote":10.0,"candles":7.0}

static func state(game,station:String) -> Dictionary:
 if station not in ["kitchen","alchemy"]: return {}
 if not game.workbenches.has(station):
  game.workbenches[station]={"recipe":"bread" if station=="kitchen" else "heal","phase":"prepare","pieces":[],"poses":{},"mix":0.0,"heat":0.0,"cost":0,"committed":{},"outputs":[],"sequence":0}
 return game.workbenches[station]

static func recipe(game,station:String) -> Dictionary:
 var s=state(game,station)
 return P.lookup(P.RECIPES,str(s.get("recipe","")))

static func result(ok:bool,text:String="") -> Dictionary:
 return {"ok":ok,"text":text}

static func select_recipe(game,station:String,id:String) -> Dictionary:
 var d=P.lookup(P.RECIPES,id)
 if d.is_empty() or d.station!=station: return result(false,"Такого рецепта здесь нет.")
 if int(game.furnishings[station])<int(d.level): return result(false,"Для этой работы сначала нужно обустроить мастерскую.")
 var s=state(game,station)
 if s.recipe==id: return result(true)
 if s.phase!="prepare" or not s.pieces.is_empty(): return result(false,"Сначала закончим смесь или уберём сырьё со стола.")
 s.recipe=id;s.mix=0.0;s.heat=0.0
 return result(true)

static func take(game,station:String,id:String,point:Vector2) -> Dictionary:
 if not game.can_work(): return result(false,"Сначала закончим расчёт в лавке.")
 var s=state(game,station)
 var d=recipe(game,station)
 if not d.inputs.has(id): return result(false,"В этом рецепте этого нет.")
 if s.phase!="prepare" and id!="bottle": return result(false,"Смесь уже готова. Больше ничего не добавляем.")
 if s.pieces.size()>=24: return result(false,"Сперва освободим стол.")
 if int(game.materials.get(id,0))<1: return result(false,"%s закончились." % P.MATERIALS[id].name)
 s.sequence=int(s.sequence)+1
 var piece={"uid":"craft-%s-%d" % [station,int(s.sequence)],"id":id,"x":point.x,"y":point.y,"a":0.0,"inside":false,"outlet":false}
 s.pieces.append(piece)
 game.materials[id]-=1
 return {"ok":true,"piece":piece,"text":""}

static func piece(game,station:String,uid:String) -> Dictionary:
 for p in state(game,station).pieces:
  if str(p.uid)==uid: return p
 return {}

static func return_piece(game,station:String,uid:String) -> Dictionary:
 var s=state(game,station)
 var p=piece(game,station,uid)
 if p.is_empty(): return result(false)
 game.materials[p.id]=int(game.materials.get(p.id,0))+1
 s.pieces.erase(p);s.mix=0.0 if s.phase=="prepare" else s.mix
 return result(true)

static func contents(game,station:String) -> Dictionary:
 var result:Dictionary={}
 for p in state(game,station).pieces:
  if p.id!="bottle" and p.inside: result[p.id]=int(result.get(p.id,0))+1
 return result

static func correct_contents(game,station:String) -> bool:
 var d=recipe(game,station)
 var actual=contents(game,station)
 var expected=d.inputs.duplicate()
 expected.erase("bottle")
 return actual==expected

static func mix(game,station:String,amount:float) -> Dictionary:
 var s=state(game,station)
 if not game.can_work() or s.phase!="prepare" or amount<=0 or not is_finite(amount): return result(false)
 if not correct_contents(game,station): return result(false,"Проверим, всё ли сложено по рецепту.")
 s.mix=minf(1.0,float(s.mix)+minf(.2,amount))
 if float(s.mix)>=.99999:
  s.mix=1.0;s.phase="mixed"
  s.committed=contents(game,station)
  for id in s.committed: s.cost+=int(s.committed[id])*int(P.MATERIALS[id].price)
  for p in s.pieces.duplicate():
   if p.id!="bottle" and p.inside: s.pieces.erase(p)
 return result(true)

static func cold_process(game,station:String) -> bool:
 return str(recipe(game,station).id)=="pickles"

static func warm(game,station:String,seconds:float,on_fire:bool,on_board:bool) -> Dictionary:
 var s=state(game,station)
 if not game.can_work() or s.phase not in ["mixed","heating"] or seconds<=0 or not is_finite(seconds): return result(false)
 var active=on_board if cold_process(game,station) else on_fire
 if not active: return result(false)
 s.phase="heating"
 var duration=float(DURATIONS.get(s.recipe,8.0))/(1+float(game.furnishings[station])*.18)
 s.heat=minf(1.0,float(s.heat)+minf(seconds,.25)/duration)
 if float(s.heat)>=.99999: s.heat=1.0;s.phase="ready"
 return result(true)

static func finish(game,station:String,tool:String) -> Dictionary:
 var s=state(game,station)
 if not game.can_work() or s.phase!="ready": return result(false,"Ещё не готово.")
 var d=recipe(game,station)
 if s.outputs.size()+int(d.qty)>12: return result(false,"Сначала уберём готовое со стола.")
 if station=="kitchen" and tool!="plate": return result(false,"Перенесём миску к блюду.")
 if station=="alchemy" and tool!=("mold" if d.id=="candles" else "flask"): return result(false,"Подставим подходящую посуду.")
 var packages:Array=[]
 for p in s.pieces:
  if p.id=="bottle" and p.outlet: packages.append(p)
 var needed=int(d.inputs.get("bottle",0))
 if packages.size()<needed: return result(false,"Подставим пустые склянки под отвод.")
 for i in range(needed):
  s.pieces.erase(packages[i]);s.cost+=int(P.MATERIALS.bottle.price)
 for i in range(int(d.qty)):
  var item=game.clean_item(str(d.output))
  item.paid=ceili(float(s.cost)/int(d.qty))
  s.outputs.append({"item":item,"x":.28+i*.10,"y":.50,"a":0.0})
 game.record("Своими руками приготовлено: %s ×%d." % [d.name,int(d.qty)])
 s.phase="prepare";s.mix=0.0;s.heat=0.0;s.cost=0;s.committed={}
 return result(true,"Готово. Можно убрать в лавку.")

static func store(game,station:String,uid:String) -> Dictionary:
 var s=state(game,station)
 if not game.can_work(): return result(false,"Сейчас лавка закрыта.")
 for output in s.outputs:
  if str(output.item.uid)!=uid: continue
  var item:Dictionary=output.item
  if not game.place_on_shelves([item]): return result(false,"На полках тесно. Оставим пока на столе.")
  game.stock.append(item);s.outputs.erase(output)
  game.record("Убрано с рабочего стола: "+str(game.Catalog.definition(item.id).name))
  return result(true)
 return result(false)

static func discard(game,station:String) -> Dictionary:
 var s=state(game,station)
 if not s.committed.is_empty(): game.record("Испорченная смесь выброшена. Сырьё потрачено.")
 s.phase="prepare";s.mix=0.0;s.heat=0.0;s.cost=0;s.committed={}
 return result(true)

static func claim_legacy(game,station:String) -> Dictionary:
 var s=state(game,station)
 for job in game.jobs:
  if job.station!=station: continue
  var d=P.lookup(P.RECIPES,str(job.recipe))
  if int(job.ready_day)>game.day: return result(false,"Партия пока отстаивается.")
  if s.outputs.size()+int(d.qty)>12: return result(false,"Сначала освободим рабочий стол.")
  for i in range(int(d.qty)):
   var item=game.clean_item(str(d.output));item.paid=ceili(float(job.cost)/int(d.qty))
   s.outputs.append({"item":item,"x":.28+i*.10,"y":.50,"a":0.0})
  game.jobs.erase(job)
  return result(true,"Партия снята. Можно убрать готовое в лавку.")
 return result(false)
