extends RefCounted
const SUCCESS_RATE=.01
const FAILED_RATE=.01

static func success_bonus(amount: float,initial: float,seller: bool) -> float:
 var worse=maxf(0,(initial-amount if seller else amount-initial)/maxf(1,initial))
 var multiplier=pow(maxf(0,1-worse),2)
 return maxf(0,amount)*SUCCESS_RATE*multiplier

static func failed_loss(initial: float) -> float:
 return -maxf(0,initial)*FAILED_RATE

static func limit_factor(relation: float,seller: bool) -> float:
 return 1+clampf(relation,-100,100)*(-.002 if seller else .002)
