extends CheckBox
var locked: bool=false
const PROMPT="Выдавать предмет за оригинал при продаже?"
const WARNING="Клиент может заподозрить обман"

func _ready():
 tooltip_text=PROMPT+"\n"+WARNING
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func _make_custom_tooltip(_text: String) -> Object:
 var panel=PanelContainer.new()
 var background=StyleBoxFlat.new()
 background.bg_color=Color("e5d3a2")
 background.border_color=Color("856338")
 background.set_border_width_all(2)
 background.content_margin_left=14
 background.content_margin_right=14
 background.content_margin_top=12
 background.content_margin_bottom=12
 panel.add_theme_stylebox_override("panel",background)
 var column=VBoxContainer.new()
 column.add_theme_constant_override("separation",8)
 panel.add_child(column)
 for i in range(3 if locked else 2):
  var line=Label.new()
  line.name="RiskLine" if i==1 else ("QuestionLine" if i==0 else "LockedLine")
  line.custom_minimum_size=Vector2(350,0)
  line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  line.text=PROMPT if i==0 else (WARNING if i==1 else "С этим покупателем товар уже обсуждался. Условия этой сделки больше не меняются.")
  line.add_theme_font_size_override("font_size",18 if i<2 else 16)
  line.add_theme_font_override("font",get_theme_font("font"))
  line.add_theme_color_override("font_color",Color("ad2e25") if i==1 else Color("422b23"))
  column.add_child(line)
 return panel
