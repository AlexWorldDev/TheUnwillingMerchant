extends RefCounted
const B=preload("res://scripts/bargaining.gd")
const DETECTION={"poor":.08,"common":.18,"artisan":.35,"guard":.25,"wealthy":.45,"broker":.60}
const JOB_INSIGHT={"marfa":.0,"oswald":.0,"severin":.10,"fox":.10,"greta":.08,"ratmir":.05,"agata":.0,"teodor":.10,"matvey":.15,"boris":.10,"sava":.08,"miroslava":.0,"yakov":.0,"eleonora":.05,"agniya":.05,"demyan":.0,"ulyana":.05,"konrad":.10}

static func detection_chance(person_id: String,kind: String) -> float:
 var profile=B.profile(person_id)
 return clampf(float(DETECTION[profile["class"]])+float(JOB_INSIGHT.get(person_id,0))+(.35 if kind in profile.expert else 0.0),.03,.95)

static func stubborn_chance(person_id: String) -> float:
 return {"poor":.05,"common":.06,"artisan":.08,"guard":.08,"wealthy":.10,"broker":.10}[B.profile(person_id)["class"]]

static func valued_item(item: Dictionary,original: bool) -> Dictionary:
 var copy=item.duplicate(true)
 copy.fake=not original
 return copy

static func restore_numbers(data: Dictionary):
 for key in ["chance","roll"]:
  if data.has(key): data[key]=float(data[key])
