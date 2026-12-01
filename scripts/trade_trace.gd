extends RefCounted
const Bargaining=preload("res://scripts/bargaining.gd")

static func format_entry(e: Dictionary) -> String:
 var lines: PackedStringArray=[]
 lines.append("#%d · День %d · %s" % [int(e.get("seq",0)),int(e.day),e.title])
 lines.append("%s · %s · %s" % [e.name,e.role,"клиент продаёт нам" if e.seller else "клиент покупает у нас"])
 if not e.has("item_name"):
  lines.append(str(e.get("message","")))
  return "\n".join(lines)
 lines.append("%s [%s]" % [e.item_name,e.uid])
 var p: Dictionary=e.price
 lines.append("Цена: основа %d; подделка −%.2f; корона +%d." % [p.base,p.authenticity_loss,p.royal_bonus])
 lines.append("Изъяны: лёгкий (14%%) −%.2f; средний (20%%) −%.2f; тяжёлый (28%%) −%.2f." % [p.losses[1],p.losses[2],p.losses[0]])
 lines.append("Состояние %d%%; истинная цена %d; спрос ×%.2f → рыночная %d. Оплачено за вещь: %d." % [e.condition,p.value,e.demand_factor,e.market_value,e.paid])
 lines.append("Первое предложение: %d; текущее: %d; наше: %s." % [e.initial,e.current,str(e.amount) if e.has("amount") else "—"])
 var pricing: Dictionary=e.get("pricing",{})
 if not pricing.is_empty():
  var basis=p.base+p.royal_bonus if e.seller else e.market_value
  if pricing.get("valuation","")=="copy":
   basis=int(e.get("copy_value",basis))
  elif not e.seller and not e.get("presentation",{}).is_empty():
   basis=int(e.get("original_value",basis)) if e.presentation.accepted_original else int(e.get("copy_value",basis))
  lines.append("Начальная цена: %s %d × случайные %.4f × сословие %.4f → %.4f; затем округление%s." % ["целая вещь" if e.seller else "рынок",basis,pricing.random_rate,pricing.faction_factor,basis*float(pricing.effective_rate)," и ограничение кошельком" if not e.seller else ""])
 var q: Dictionary=e.get("bargaining",{})
 if not q.is_empty():
  lines.append("%s: диапазон %.1f–%.1f%%; характер %.2f; случайная позиция %.3f → уступка %.3f%%." % [q.class_name,q.range_min*100,q.range_max*100,q.temperament,q.roll_position,q.base*100])
  lines.append("Обстоятельства +%.3f п.п.; знание товара −%.1f п.п.; отношения %+.4f → %+.4f п.п." % [q.urgency_points*100,q.expert_points*100,e.relation_before,e.relation_before*.08])
  if float(q.get("distrust_points",0))>0:
   lines.append("После обнаруженного обмана уступка дополнительно уменьшена на %.1f п.п. до конца встречи." % [float(q.distrust_points)*100])
  lines.append("Итого уступка %.4f%%; предел %s: %d мон. (округление к первой цене)." % [Bargaining.concession(q,e.relation_before,e.seller)*100,"минимум" if e.seller else "максимум",e.limit])
  if not e.seller:
   lines.append("Без ограничения кошелька максимум был бы %d мон." % Bargaining.limit(int(e.initial),q,e.relation_before,false))
 else:
  lines.append("Прежняя сделка: сохранённая граница %d; старая поправка личных отношений." % e.limit)
 if e.budget>=0:
  lines.append("Кошелёк клиента: %d мон. Остаток после действия: %d." % [e.budget,e.get("budget_after",e.budget)])
 if e.has("auth_detail"):
  var a: Dictionary=e.auth_detail
  var outcome={"detected":"обман замечен","original_claim":"принято заявление об оригинале","declared_copy":"открытая продажа копии","exposed":"продавец признал подделку","stubborn":"продавец настаивает на оригинале","already_disclosed":"копия не скрывалась","false_rejected":"ложное обвинение отвергнуто","false_believed":"продавец поверил ложному обвинению"}.get(a.outcome,a.outcome)
  lines.append("Подлинность: %s; в действительности %s; подлинный аналог %d мон., копия %d мон." % [outcome,"подделка" if a.actual_fake else "оригинал",a.original_value,a.copy_value])
  if float(a.roll)>=0:
   lines.append("Закреплённая проверка: шанс %.2f%%; бросок %.6f. Повторного броска не будет." % [float(a.chance)*100,float(a.roll)])
  lines.append("Пересмотр исходной цены: %d → %d. Штраф: %.1f%% от %d = %+.6f." % [a.previous_initial,a.new_initial,float(a.penalty_rate)*100,a.penalty_basis,e.auth_raw])
  lines.append("Отношения: %+.6f → %+.6f; реально %+.6f. Итог по вещи %+.6f." % [e.auth_before,e.auth_after,e.auth_delta,e.auth_total])
 if e.has("raw_relation"):
  if e.has("negotiation_decision"):
   var n: Dictionary=e.negotiation_decision
   lines.append("Живой торг: шанс принять встречную цену %.3f%%; бросок %.6f. Шанс уступить %.3f%%; бросок %.6f." % [n.accept_chance*100,n.accept_roll,n.move_chance*100,n.move_roll])
   lines.append("Уступка: %s; заявлена последняя цена: %s. Заявление не запрещает последующую уступку." % ["да" if n.moved else "нет","да" if n.final else "нет"])
  if e.get("accepted",false):
   lines.append("Невыгодное клиенту отклонение: %.4f%%. Множитель: max(0, 1 − %.6f)² = %.6f." % [e.adverse*100,e.adverse,e.multiplier])
   lines.append("Бонус: %d × 1%% × %.6f = %+.6f." % [e.amount,e.multiplier,e.raw_relation])
  elif absf(float(e.raw_relation))>0:
   lines.append("Штраф за отказ: %d × −1%% = %+.6f." % [e.initial,e.raw_relation])
  else:
   lines.append("Штрафа нет: обычное первое предложение или взаимная уступка.")
  lines.append("Отношения: %+.6f → %+.6f; реально %+.6f (предел −100…100)." % [e.relation_before,e.relation_after,e.relation_delta])
  lines.append("Итог по этой вещи с начала торга: %+.6f. Терпение: %d." % [e.get("item_relation_total",e.relation_delta),e.patience])
  if e.has("next_offer"):
   lines.append("Встречная цена клиента: %d; обычная готовность уступить: %d." % [e.next_offer,e.next_limit])
  lines.append("Сословная репутация: %+.0f → %+.0f." % [e.faction_before,e.faction_after])
  lines.append("Монеты лавочника: %d → %d." % [e.coins_before,e.coins_after])
 if e.has("message"):
  lines.append(e.message)
 return "\n".join(lines)
