extends SceneTree
const E=preload("res://scripts/economy.gd")
const D=preload("res://scripts/dialogues.gd")
const Voices=preload("res://scripts/dialogue_character.gd")
const S=preload("res://scripts/spoken_items.gd")
var failed=0
var passed=0
func check(ok: bool,why: String):
 if ok: passed+=1
 else:
  failed+=1
  push_error(why)

func seller(person: int) -> E:
 var g=E.new(427)
 g.start(true)
 g.coins=1000
 var first=g.clean_item("dagger")
 var second=g.clean_item("book")
 g.visitor={"type":"seller","person":person,"offers":[]}
 for item in [first,second]:
  g.visitor.offers.append({"item":item,"offer":40,"initial_offer":40,"limit":1,"limit_base":1,"patience":3,"turns":0})
 g.select_offer(first.uid)
 return g

func _initialize():
 var phrases=S.words([{"id":"perfume","qty":1}])
 check(phrases.wants=="цветочную воду" and phrases.goods=="цветочная вода" and phrases.needed=="нужна" and phrases.found=="найдётся","Singular feminine requests need natural accusative and nominative forms")
 phrases=S.words([{"id":"bottle","qty":2},{"id":"axe","qty":1}])
 check(phrases.wants=="две склянки настоя зверобоя и топор" and phrases.needed=="нужны","A spoken shopping list must describe actual quantities and join the final request with и")
 check(S.words([{"id":"scales","qty":1}]).needed=="нужны" and S.words([{"id":"antidote","qty":1}]).needed=="нужно","Plural and neuter goods need their own agreement")
 check(D.render("Дам {price} монет.",{"price":1})=="Дам 1 монету." and D.render("Дам {price} монет.",{"price":22})=="Дам 22 монеты.","Spoken coin amounts must use the correct Russian form")
 check(D.render("На {price} монетах сойдёмся?",{"price":21})=="На 21 монете сойдёмся?","A bargaining price must also inflect after на")
 check(D.voice("{g:Я готов|Я готова}. Ты уверен?", "marfa")=="Я готова. Ты уверен?","Speaker gender must not change words addressed to the male protagonist")
 for person in Voices.REGISTER:
  var unique: Dictionary={}
  for i in range(1200):
   var line=D.for_person("seller_more",str(i),{"price":60},person)
   unique[line]=true
   check(not line.contains("Получено") and not line.contains("Сделка состоялась") and not line.contains("{"),"A character must speak as a person instead of announcing an accounting entry")
  check(unique.size()>=15 and unique.size()<=20,"Each character must retain fifteen to twenty complete, distinct deal responses")
 for person in ["sava","teodor","marfa","greta","fox","miroslava"]:
  for event in ["seller_quote","buyer_quote","seller_counter","buyer_counter","buyer_detected"]:
   for i in range(30):
    var words=D.for_person(event,str(i),{"price":21,"item":"этот кинжал"},person)
    check(words.contains("21") and not words.contains("{"),"Character-specific price and deception speech must keep the exact numeric offer")
 var g=seller(10)
 var state=g.rng.state
 var welcome=g.visitor_words()
 for i in range(20): check(g.visitor_words()==welcome and g.rng.state==state,"Personal introductions must stay stable across redraw and consume no economic randomness")
 var result=g.negotiate(40)
 check(result.ok and g.coins==960 and not result.text.contains("40") and not g.visitor.is_empty(),"A fair partial sale needs a natural continuation rather than repeating the payment receipt")
 g=seller(10)
 result=g.negotiate(20)
 check(result.ok and not result.text.contains("Спасибо") and not result.text.contains("выручил"),"A materially worse price must not produce a grateful or enthusiastic response")
 g=seller(16)
 g.visitor.accusation={"outcome":"false_rejected"}
 result=g.negotiate(40)
 check(result.ok and not result.text.contains("Спасибо") and not result.text.contains("славно"),"A customer hurt by a false accusation must remain reserved after accepting the original price")
 g=seller(10)
 g.visitor.speech_cache={"seller_quote:"+str(g.visitor.item.uid)+":40:{\"item\":\"этот кинжал\",\"price\":40}":"Получено 40 монет."}
 state=g.rng.state
 var words=g.selected_offer_words()
 check(not words.contains("Получено") and g.rng.state==state,"Old cached dialogue must be replaced without rerolling bargaining")
 print("SPOKEN_DIALOGUE_TESTS: ",passed," passed; ",failed," failed; character voices, natural requests, price grammar, speaker gender, contextual reactions and stable selection")
 quit(0 if failed==0 else 1)
