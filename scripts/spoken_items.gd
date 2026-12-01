extends RefCounted
## Nominative, accusative, a pair, grammatical number/gender.
const NAMES={
 "chalice":["кубок","кубок","два кубка","m"],
 "dagger":["кинжал","кинжал","два кинжала","m"],
 "bottle":["настой зверобоя","настой зверобоя","две склянки настоя зверобоя","m"],
 "relic":["реликварий","реликварий","два реликвария","m"],
 "ring":["перстень","перстень","два перстня","m"],
 "axe":["топор","топор","два топора","m"],
 "book":["травник","травник","два травника","m"],
 "scales":["весы","весы","двое весов","p"],
 "cloth":["сукно","сукно","два отреза сукна","n"],
 "lantern":["фонарь","фонарь","два фонаря","m"],
 "crossbow":["арбалет","арбалет","два арбалета","m"],
 "coins":["старые монеты","старые монеты","два кошелька старых монет","p"],
 "heal":["заживляющий настой","заживляющий настой","две склянки заживляющего настоя","m"],
 "salve":["мазь для суставов","мазь для суставов","две баночки мази для суставов","f"],
 "sleep":["сонные капли","сонные капли","две склянки сонных капель","p"],
 "perfume":["цветочная вода","цветочную воду","две склянки цветочной воды","f"],
 "tonic":["согревающий бальзам","согревающий бальзам","две склянки согревающего бальзама","m"],
 "ink":["чернила","чернила","две склянки чернил","p"],
 "antidote":["противоядие","противоядие","две склянки противоядия","n"],
 "candles":["восковые свечи","восковые свечи","две связки восковых свечей","p"],
 "bread":["хлеб","хлеб","две буханки хлеба","m"],
 "stew":["похлёбка","похлёбку","два горшочка похлёбки","f"],
 "soup":["грибная юшка","грибную юшку","две миски грибной юшки","f"],
 "pie":["медовые пироги","медовые пироги","две порции медовых пирогов","p"],
 "pickles":["соленья","соленья","две банки солений","p"],
 "roast":["печёные коренья","печёные коренья","две порции печёных кореньев","p"],
 "cheese":["сыр","сыр","две головки сыра","m"],
 "mead":["сбитень","сбитень","две кружки сбитня","m"]
}

static func words(requests: Array) -> Dictionary:
 var nominative: PackedStringArray=[]
 var accusative: PackedStringArray=[]
 var gender="p"
 for request in requests:
  var entry: Array=NAMES.get(request.id,["товар","товар","две вещи","m"])
  var qty=int(request.qty)
  var plural=qty>1 or entry[3]=="p"
  var pair: String=entry[2]
  if qty>2:
   pair=str(qty)+pair.substr(pair.find(" "))
  nominative.append(pair if qty>1 else entry[0])
  accusative.append(pair if qty>1 else entry[1])
  if requests.size()==1: gender="p" if plural else str(entry[3])
 return {"wants":join_list(accusative),"goods":join_list(nominative),"needed":{"m":"нужен","f":"нужна","n":"нужно","p":"нужны"}[gender],"found":"найдутся" if gender=="p" else "найдётся"}

static func join_list(words: PackedStringArray) -> String:
 if words.size()<2: return "" if words.is_empty() else words[0]
 return ", ".join(words.slice(0,words.size()-1))+" и "+words[-1]
