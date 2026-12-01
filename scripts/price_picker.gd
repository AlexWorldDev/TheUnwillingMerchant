extends Control
## A quoted amount with mirrored, fixed-step bargaining buttons.
signal value_changed(amount: int)
const STEPS = [-50,-10,-5,-1,1,5,10,50]
var amount_label: Label
var step_buttons: Array[Button] = []
var minimum: int=1
var maximum: int=9999
var value: int = 1:
 set(amount):
  var next=clampi(amount,minimum,maximum)
  var changed=next!=value
  value=next
  if is_instance_valid(amount_label):
   amount_label.text=str(value)
   update_buttons()
  if changed:
   value_changed.emit(value)

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 amount_label=Label.new()
 amount_label.name="Amount"
 amount_label.text=str(value)
 amount_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 amount_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 amount_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 amount_label.add_theme_font_size_override("font_size",32)
 amount_label.add_theme_color_override("font_color",Color("422b23"))
 add_child(amount_label)
 for delta in STEPS:
  var step=Button.new()
  step.name=("Minus" if delta<0 else "Plus")+str(absi(delta))
  step.text=("−" if delta<0 else "+")+str(absi(delta))
  step.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
  step.add_theme_font_size_override("font_size",18)
  step.add_theme_color_override("font_color",Color("422b23"))
  step.add_theme_color_override("font_hover_color",Color("422b23"))
  step.add_theme_color_override("font_pressed_color",Color("422b23"))
  step.add_theme_color_override("font_disabled_color",Color("8c7451"))
  step.add_theme_stylebox_override("normal",button_style(Color("bc9c67"),Color("8f693e")))
  step.add_theme_stylebox_override("hover",button_style(Color("d1b77f"),Color("e9c889")))
  step.add_theme_stylebox_override("pressed",button_style(Color("a98a57"),Color("65472f")))
  step.add_theme_stylebox_override("focus",button_style(Color(0,0,0,0),Color("e9c889")))
  step.add_theme_stylebox_override("disabled",button_style(Color("b29a73"),Color("9f855b")))
  step.pressed.connect(func(): value+=delta)
  add_child(step)
  step_buttons.append(step)
 resized.connect(arrange)
 arrange()
 update_buttons()

func button_style(fill: Color, border: Color) -> StyleBoxFlat:
 var style=StyleBoxFlat.new()
 style.bg_color=fill
 style.border_color=border
 style.set_border_width_all(2)
 style.content_margin_left=3
 style.content_margin_right=3
 style.content_margin_top=2
 style.content_margin_bottom=2
 return style

func arrange():
 var width=(size.x-120.0)/8.0
 amount_label.position=Vector2(width*4+12,0)
 amount_label.size=Vector2(96,size.y)
 for i in range(step_buttons.size()):
  var x=i*(width+3) if i<4 else width*4+111+(i-4)*(width+3)
  step_buttons[i].position=Vector2(x,2)
  step_buttons[i].size=Vector2(width,size.y-4)

func update_buttons():
 for i in range(step_buttons.size()):
  step_buttons[i].disabled=(value==minimum and STEPS[i]<0) or (value==maximum and STEPS[i]>0)

func set_bounds(low: int,high: int):
 minimum=clampi(low,1,9999)
 maximum=clampi(high,minimum,9999)
 value=value
