extends RefCounted
const B=preload("res://scripts/bargaining.gd")

static func fresh() -> Dictionary:
 return {"last_player":0,"attempts":0,"final_claimed":false,"penalties":0,"stood_firm":0}

static func bounds(state: Dictionary,seller: bool) -> Vector2i:
 var previous=int(state.get("last_player",0))
 return Vector2i(mini(9999,previous+1),9999) if seller and previous>0 else (Vector2i(1,maxi(1,previous-1)) if previous>0 else Vector2i(1,9999))

static func decide(rng: RandomNumberGenerator,amount: int,initial: int,current: int,comfort: int,seller: bool,person_id: String,relation: float,quote: Dictionary,state: Dictionary,budget: int=-1) -> Dictionary:
 var direction=1 if seller else -1
 # Honour a price the client has already actually offered.
 var effective=mini(comfort,current) if seller else maxi(comfort,current)
 var result={"accepted":direction*(amount-effective)>=0,"counter":current,"moved":false,"final":bool(state.final_claimed),"insult":false,"penalty":false,"accept_chance":1.0,"accept_roll":-1.0,"move_chance":0.0,"move_roll":-1.0}
 var affordable=seller or budget<0 or amount<=budget
 result.accepted=bool(result.accepted) and affordable
 if result.accepted: return result
 var adverse=maxf(0,float(direction)*(initial-amount)/maxi(1,initial))
 result.insult=adverse>=.75
 var profile=B.profile(person_id)
 var warmth=float(profile.temper)
 var urgency=float(quote.get("urgency_points",0))
 var expertise=float(quote.get("expert_points",0))
 var distrust=float(quote.get("distrust_points",0))
 var gap=float(absi(amount-effective))/maxi(1,initial)
 var openness=clampf(.04+warmth*.15+urgency*.6+relation*.0008-expertise*.5-distrust*.5,.01,.30)
 var final_factor=.55 if state.final_claimed else 1.0
 result.accept_chance=0.0 if result.insult or not affordable else clampf(openness*exp(-gap/.12)*final_factor,.001,.30)
 if float(result.accept_chance)>0:
  result.accept_roll=rng.randf()
  if float(result.accept_roll)<float(result.accept_chance):
   result.accepted=true
   return result
 var room=direction*(current-comfort)
 var progress=0.0 if int(state.last_player)==0 else maxf(0,float(direction)*(amount-int(state.last_player))/maxi(1,initial))
 var willingness=.36+warmth*.34+urgency*1.4+relation*.0015-expertise*2-distrust
 willingness+=minf(.16,progress*.8)
 if int(state.attempts)==0 and room>0: willingness+=.18
 if state.final_claimed: willingness-=.20
 willingness-=mini(3,int(state.stood_firm))*.035
 if room<=0: willingness*=.26*exp(-gap/.25)
 if result.insult: willingness*=.25
 result.move_chance=clampf(willingness,.025,.94)
 result.move_roll=rng.randf()
 if float(result.move_roll)<float(result.move_chance):
  var distance=absi(current-amount)
  var step=maxi(1,roundi(distance*rng.randf_range(.35,.60)))
  var counter=current-direction*step
  if room>0:
   counter=maxi(comfort,counter) if seller else mini(comfort,counter)
  if not seller and budget>=0: counter=mini(counter,budget)
  # A client can occasionally go past their normal willingness, even after
  # calling a price final. This is a new concession, never a hard speech lock.
  if direction*(amount-counter)>=0 and affordable:
   result.accepted=true
   return result
  result.counter=counter
  result.moved=counter!=current
 if not result.moved:
  result.final=true
 else:
  var firmness=.18+expertise*2+(1-warmth)*.12
  if int(result.counter)==comfort: firmness+=.35
  result.final=rng.randf()<clampf(firmness,.12,.85)
 # A normal opening bid is not an insult. Subsequent losses only occur when
 # the client refuses to move; a mutual concession does not cost friendship.
 result.penalty=result.insult or (not result.moved and int(state.attempts)>0)
 return result
