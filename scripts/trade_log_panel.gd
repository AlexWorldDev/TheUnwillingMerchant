extends Control
const Trace=preload("res://scripts/trade_trace.gd")
var host: Control
var dragging=false
var text: RichTextLabel
var follow: CheckBox
var seen_model: int=0
var seen_sequence: int=-1
var plain_text: String=""

func _ready():
 name="TradeLogWindow"
 size=Vector2(900,790)
 z_index=290
 mouse_filter=Control.MOUSE_FILTER_STOP
 var sheet=host.paper(self,Rect2(Vector2.ZERO,size))
 var handle=host.box(sheet,Rect2(12,8,810,61))
 handle.mouse_default_cursor_shape=Control.CURSOR_DRAG
 handle.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   dragging=event.pressed
  elif event is InputEventMouseMotion and dragging:
   # GUI mouse deltas already use this Control's local coordinates.
   position=(position+event.relative).clamp(Vector2.ZERO,(host.layout_size-size).max(Vector2.ZERO)))
 host.text_at(handle,"Торговля · отладочный журнал",Rect2(12,14,780,35),25,host.INK,true)
 host.button(sheet,"×",Rect2(840,20,36,36),func(): host.set_trade_log_visible(false)).name="CloseTradeLog"
 follow=CheckBox.new()
 follow.text="Следить за новыми записями"
 follow.name="FollowTrades"
 follow.position=Vector2(24,78)
 follow.size=Vector2(420,32)
 follow.add_theme_font_size_override("font_size",18)
 for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
  follow.add_theme_color_override(state,host.INK)
 follow.button_pressed=true
 sheet.add_child(follow)
 host.button(sheet,"Копировать",Rect2(496,76,180,35),func(): DisplayServer.clipboard_set(plain_text)).name="CopyTradeLog"
 host.button(sheet,"Очистить",Rect2(688,76,188,35),func(): host.game.clear_trade_log(); host.persist(); update_log()).name="ClearTradeLog"
 var background=ColorRect.new()
 background.color=Color("e4d09d")
 background.position=Vector2(24,125)
 background.size=Vector2(852,638)
 background.mouse_filter=Control.MOUSE_FILTER_IGNORE
 sheet.add_child(background)
 text=RichTextLabel.new()
 text.name="TradeLogText"
 text.position=Vector2(36,135)
 text.size=Vector2(828,618)
 text.bbcode_enabled=false
 text.selection_enabled=true
 text.scroll_following=true
 text.add_theme_font_size_override("normal_font_size",18)
 text.add_theme_color_override("default_color",host.INK)
 text.add_theme_constant_override("line_separation",4)
 sheet.add_child(text)
 follow.toggled.connect(func(value): text.scroll_following=value)
 update_log()

func _process(_delta: float):
 update_log()

func update_log():
 var model=host.game.get_instance_id()
 if model==seen_model and seen_sequence==host.game.trade_log_sequence:
  return
 seen_model=model
 seen_sequence=host.game.trade_log_sequence
 var entries: PackedStringArray=[]
 for entry in host.game.trade_log:
  entries.append(Trace.format_entry(entry))
 plain_text="\n\n────────────────────────────────────────\n\n".join(entries)
 if plain_text.is_empty():
  plain_text="Журнал пуст. При выборе товара здесь появится расчёт цены и границы клиента; после предложения — результат и изменение отношений.\n\nХранятся последние 200 записей. Журнал сохраняется вместе с игрой."
 var previous=text.get_v_scroll_bar().value
 text.text=plain_text
 if not follow.button_pressed:
  text.get_v_scroll_bar().set_value.call_deferred(previous)
