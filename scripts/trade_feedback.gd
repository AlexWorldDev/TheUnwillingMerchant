extends Control
var host: Control
var model_id: int=0
var seen_sequence: int=0
var particles: Array=[]
const LIFETIME=2.3

func _ready():
 name="TradeFeedback"
 z_index=400
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_model()

func set_model():
 model_id=host.game.get_instance_id()
 seen_sequence=host.game.trade_log_sequence

static func amount_text(value: float) -> String:
 var result=("%+.4f" if absf(value)<.01 else "%+.2f") % value
 while result.ends_with("0"): result=result.left(-1)
 if result.ends_with("."): result=result.left(-1)
 return result.replace(".",",")

func emit_amount(value: float,money: bool):
 if is_zero_approx(value): return
 var label=Label.new()
 label.name="CoinDelta" if money else "RelationshipDelta"
 label.text=("%+d монет" % roundi(value)) if money else amount_text(value)+" отношения"
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 label.add_theme_font_size_override("font_size",25)
 label.add_theme_color_override("font_color",Color("70dc83") if value>0 else Color("ff7770"))
 label.add_theme_color_override("font_outline_color",Color("24180f"))
 label.add_theme_constant_override("outline_size",5)
 label.add_theme_color_override("font_shadow_color",Color(0,0,0,.7))
 label.add_theme_constant_override("shadow_offset_y",2)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.size=Vector2(340,40)
 var opening=host.visitor_window()
 var anchor=Vector2(host.layout_size.x-420,108) if money else opening.position+Vector2(opening.size.x*.5-170,opening.size.y*.55)
 var overlapping=0
 for entry in particles:
  if entry.money==money and entry.age<1.0: overlapping+=1
 anchor.y+=overlapping*31
 label.position=anchor
 add_child(label)
 particles.append({"label":label,"origin":anchor,"age":0.0,"money":money,"value":value})

func _process(delta: float):
 if host.game.get_instance_id()!=model_id:
  set_model()
  for entry in particles: entry.label.queue_free()
  particles.clear()
 for event in host.game.trade_log:
  if int(event.seq)<=seen_sequence: continue
  if event.has("raw_relation"):
   emit_amount(float(event.relation_delta),false)
   emit_amount(float(event.get("coins_after",0))-float(event.get("coins_before",0)),true)
  elif event.has("auth_delta"):
   emit_amount(float(event.auth_delta),false)
 seen_sequence=host.game.trade_log_sequence
 for i in range(particles.size()-1,-1,-1):
  var entry: Dictionary=particles[i]
  entry.age=float(entry.age)+delta
  if float(entry.age)>=LIFETIME:
   entry.label.queue_free()
   particles.remove_at(i)
   continue
  var t=float(entry.age)/LIFETIME
  entry.label.position=entry.origin+Vector2(0,-64*t)
  entry.label.modulate.a=1.0-smoothstep(.35,1.0,t)
