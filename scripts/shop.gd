extends Control
const Economy = preload("res://scripts/economy.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Paper = preload("res://scripts/parchment.gd")
const ItemView = preload("res://scripts/item_view.gd")
const Production = preload("res://scripts/production.gd")
const ShopCalendar = preload("res://scripts/shop_calendar.gd")
const SAVE_PATH = "user://sorochiy_dvor.json"
var save_path: String=SAVE_PATH
const INK = Color("422b23")
const MUTED = Color("63452e")
const RED = Color("793d32")
const GREEN = Color("3f5844")
const VISITOR_WINDOW = Rect2(536,112,554,372)
const COUNTER_AREA = Rect2(465,225,640,335)
const ALCOVE_AREA = Rect2(1125,649,412,302)
const VISITOR_POSITION = Vector2(150,128)
const LAYOUT_SIZE = Vector2(1600,1000)
const VisualSettings = preload("res://scripts/visual_settings.gd")
const ItemSizes = preload("res://scripts/item_sizes.gd")
var visual_settings = VisualSettings.new()
var layout_size = LAYOUT_SIZE
var world_stretch = Vector2.ONE
var debug_panel: Control
var town_debug_panel: Control
var town_debug_visible=false
var trade_log_panel: Control
var trade_feedback: Control
var cash_register: Control
var payment_interactions: bool=true
var item_debug_panel: Control
var debug_goods: Array=[]
var debug_item_sequence: int=0
var debug_selected_uid: String=""
var debug_readouts: Dictionary = {}
var debug_dragging: bool = false
var debug_drag_offset = Vector2.ZERO
var prop_sources: Dictionary = {}
var shelf_place: Control
var alcove_place: Control
var counter_place: Control
var carried: Dictionary={}
var carry_preview: TextureRect
var carry_point=Vector2.ZERO
var carry_angle: float=0.0
var carry_motion: RefCounted
const CUSTOMER_ENTER_SECONDS = 0.80
const CUSTOMER_EXIT_SECONDS = 0.65
const SHUTTER_SECONDS = 0.72
var automatic_customers: bool=true
var service_wait: float=0.0
var service_gap: String=""
var shutter_progress: float=0.0
var shutter_phase: String="closed"
var shutter_elapsed: float=0.0
var shutter_model_id: int=0
var shutter_close_from: float=1.0
var shutter_view: Control
var closing_day: bool=false
var customer_animations: bool = true
var customer_person: int = -1
var customer_phase: String = ""
var customer_elapsed: float = 0.0
var customer_target_key: String = ""
var customer_display_key: String = ""
var customer_exit_start: float = 0.0
const SPEECH_LETTERS_PER_SECOND = 42.0
var speech_animations: bool = true
var speech_key: String = ""
var speech_actor: String = ""
var speech_heading: String = ""
var speech_text: String = ""
var speech_revealed: float = 0.0
var speech_label: Label
var game = Economy.new()
var body_font: Font
var title_font: Font
var portrait: Control
var stage: Control
var guide_window: Control
var guide_window_position=Vector2(18,100)
var overlay: Control
var status: Label
var price_picker: Control
var selected_uid: String = ""
var dialogue: String = ""
var muted: bool = false
var sound: AudioStreamPlayer
var closed: bool = false
var book_animations: bool = true
var rep_tab: String = ""
var time: float = 0.0
var dust: Node2D
var workshop_notice: String = ""
var selected_trade_uid: String = ""
var test_window_size = Vector2i.ZERO

func _ready():
 # The window framebuffer stays at the physical monitor resolution. Only the
 # layout transform changes; there is no low-resolution whole-frame texture.
 set_anchors_preset(Control.PRESET_TOP_LEFT)
 size = LAYOUT_SIZE
 if "--ui-test" in OS.get_cmdline_user_args():
  for arg in OS.get_cmdline_user_args():
   if arg.begins_with("--test-window="):
    var dimensions = arg.trim_prefix("--test-window=").split("x")
    test_window_size = Vector2i(int(dimensions[0]),int(dimensions[1]))
    get_window().mode = Window.MODE_WINDOWED
    get_window().size = test_window_size
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 var launch_mode=str(get_tree().get_meta("game_launch_mode",""))
 if get_tree().has_meta("game_launch_mode"):
  get_tree().remove_meta("game_launch_mode")
 if "--boot-test" in OS.get_cmdline_user_args() and get_tree().has_meta("boot_test_save_path"):
  save_path=str(get_tree().get_meta("boot_test_save_path"))
  get_tree().remove_meta("boot_test_save_path")
 # Static layout fixtures settle instantly; a separate UI check exercises motion.
 customer_animations=not ("--ui-test" in OS.get_cmdline_user_args())
 automatic_customers=customer_animations
 speech_animations=not ("--ui-test" in OS.get_cmdline_user_args())
 book_animations=not ("--ui-test" in OS.get_cmdline_user_args())
 visual_settings.persistent=not ("--ui-test" in OS.get_cmdline_user_args() or "--manual-test" in OS.get_cmdline_user_args() or "--boot-test" in OS.get_cmdline_user_args())
 visual_settings.load_settings()
 ItemSizes.load_settings(visual_settings.persistent)
 if get_tree().has_meta("launch_graphics"):
  var chosen: Dictionary=get_tree().get_meta("launch_graphics")
  visual_settings.overrides=chosen.overrides.duplicate()
  visual_settings.show_physics_bounds=bool(chosen.bounds)
  visual_settings.show_trade_log=bool(chosen.get("trade_log",false))
  get_tree().remove_meta("launch_graphics")
 get_viewport().set_meta("visual_settings",visual_settings)
 var pixel_font: FontFile = load("res://assets/pt-mono.ttf")
 pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
 pixel_font.hinting = TextServer.HINTING_NORMAL
 pixel_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
 pixel_font.oversampling = 1.0
 body_font = pixel_font
 var bold=FontVariation.new()
 bold.base_font=body_font
 bold.variation_embolden=0.4
 title_font=bold
 get_viewport().size_changed.connect(fit_native_display)
 fit_native_display()
 var theme_value = Theme.new()
 theme_value.default_font = body_font
 theme_value.default_font_size = 22
 theme = theme_value
 # Automated UI checks use a separate state and never overwrite a player's save.
 if "--ui-test" in OS.get_cmdline_user_args() or "--manual-test" in OS.get_cmdline_user_args():
  game = Economy.new(12345)
  game.start("--ui-test" in OS.get_cmdline_user_args())
 elif launch_mode=="new":
  game=Economy.new()
  game.start()
 elif not game.load_from(save_path):
  game.start()
 closed = game.closed
 refresh()
 trade_feedback=preload("res://scripts/trade_feedback.gd").new()
 trade_feedback.host=self
 add_child(trade_feedback)
 if visual_settings.show_trade_log:
  set_trade_log_visible(true)
 if launch_mode=="new":
  persist()
 if "--ui-test" in OS.get_cmdline_user_args():
  run_ui_check.call_deferred()

func fit_native_display():
 var native_size = get_viewport_rect().size
 var factor = minf(native_size.x/LAYOUT_SIZE.x,native_size.y/LAYOUT_SIZE.y)
 var previous_layout=layout_size
 layout_size=native_size/factor
 world_stretch=layout_size/LAYOUT_SIZE
 size=layout_size
 scale = Vector2.ONE*factor
 get_viewport().set_meta("art_pixel_pitch",maxi(1,roundi(factor*2.0)))
 position = Vector2.ZERO
 if body_font is FontFile:
  # Rasterize the font at its physical on-screen size; downsampling larger
  # glyph textures would remove strokes, while upsampling would soften them.
  body_font.oversampling = factor
 if title_font is FontFile:
  title_font.oversampling = factor
 if is_instance_valid(guide_window):
  guide_window.position=guide_window.position.clamp(Vector2.ZERO,(layout_size-guide_window.size).max(Vector2.ZERO))
  guide_window_position=guide_window.position
 if previous_layout!=layout_size and is_instance_valid(stage):
  if is_instance_valid(overlay):
   overlay.size=layout_size
   overlay.get_child(0).size=layout_size
   var sheet=overlay.get_meta("sheet",null)
   if is_instance_valid(sheet):
    sheet.position=Vector2(layout_size.x-sheet.size.x,112*world_stretch.y) if overlay.get_meta("floating",false) else (layout_size-sheet.size)*0.5
  if is_instance_valid(debug_panel):
   debug_panel.position=debug_panel.position.clamp(Vector2.ZERO,(layout_size-debug_panel.size).max(Vector2.ZERO))
  if is_instance_valid(item_debug_panel):
   item_debug_panel.position=item_debug_panel.position.clamp(Vector2.ZERO,(layout_size-item_debug_panel.size).max(Vector2.ZERO))
  if is_instance_valid(trade_log_panel):
   trade_log_panel.position=trade_log_panel.position.clamp(Vector2.ZERO,(layout_size-trade_log_panel.size).max(Vector2.ZERO))
  refresh.call_deferred()

func world_rect(rect: Rect2) -> Rect2:
 return Rect2(rect.position*world_stretch,rect.size*world_stretch)

func visitor_window() -> Rect2:
 return world_rect(VISITOR_WINDOW)

func visitor_position() -> Vector2:
 var opening=visitor_window()
 return Vector2((opening.size.x-256.0)*0.5,opening.size.y-256.0+12.0)

func customer_key() -> String:
 if game.visitor.is_empty():
  return ""
 return "%d:%d:%d:%s" % [game.day,game.served,int(game.visitor.person),game.visitor.type]

func sync_customer_visual():
 var next_key=customer_key()
 if not customer_animations:
  customer_target_key=next_key
  customer_display_key=next_key
  customer_person=int(game.visitor.person) if not game.visitor.is_empty() else -1
  customer_phase="present" if customer_person>=0 else ""
  return
 if next_key==customer_target_key:
  return
 customer_target_key=next_key
 if customer_person>=0:
  if customer_phase!="leaving":
   customer_exit_start=customer_position().x
   customer_phase="leaving"
   customer_elapsed=0.0
 elif not next_key.is_empty():
  customer_person=int(game.visitor.person)
  customer_display_key=next_key
  customer_phase="arriving"
  customer_elapsed=0.0

func customer_position() -> Vector2:
 var point=visitor_position()
 if customer_phase=="arriving":
  var progress=clampf(customer_elapsed/CUSTOMER_ENTER_SECONDS,0.0,1.0)
  point.x=lerpf(-272.0,point.x,1.0-pow(1.0-progress,3.0))
  point.y+=roundf(sin(progress*TAU*2.0))*2.0
 elif customer_phase=="leaving":
  var progress=clampf(customer_elapsed/CUSTOMER_EXIT_SECONDS,0.0,1.0)
  point.x=lerpf(customer_exit_start,visitor_window().size.x+16.0,progress*progress)
  point.y+=roundf(sin(progress*TAU*2.0))*2.0
 else:
  point.y+=roundf(sin(time*1.7))*2.0
 return point

func customer_ready() -> bool:
 return game.trading_open and not closing_day and shutter_phase=="open" and customer_phase=="present" and customer_display_key==customer_key()

func sync_shutter_model():
 if shutter_model_id==game.get_instance_id():
  return
 shutter_model_id=game.get_instance_id()
 shutter_progress=1.0 if game.trading_open else 0.0
 shutter_phase="open" if game.trading_open else "closed"
 shutter_elapsed=0
 closing_day=false
 service_wait=0
 service_gap=""
 customer_person=-1
 customer_phase=""
 customer_target_key=""
 customer_display_key=""

func open_shop_window():
 if shutter_phase!="closed" or closed or game.won or game.lost:
  return
 shutter_phase="opening"
 shutter_elapsed=0
 dialogue=""
 refresh()

func advance_shutters(delta: float):
 var duration=SHUTTER_SECONDS if customer_animations else .001
 if shutter_phase=="waiting_close" and customer_person<0 and carried.is_empty():
  shutter_phase="closing"
  shutter_elapsed=0
 if shutter_phase in ["opening","closing"]:
  shutter_elapsed+=delta
  var t=clampf(shutter_elapsed/duration,0,1)
  var eased=t*t*(3-2*t)
  shutter_progress=eased if shutter_phase=="opening" else shutter_close_from*(1-eased)
  if t>=1:
   if shutter_phase=="opening":
    shutter_phase="open"
    game.open_shop()
   else:
    shutter_phase="closed"
    closing_day=false
   persist()
   refresh.call_deferred()
 if is_instance_valid(shutter_view):
  shutter_view.openness=shutter_progress
  shutter_view.can_open=shutter_phase=="closed" and not closed and not game.won and not game.lost

func advance_service(delta: float):
 if not automatic_customers or not game.trading_open or shutter_phase!="open" or closed or game.won or game.lost or game.served>=game.capacity or not game.visitor.is_empty() or customer_person>=0 or not carried.is_empty():
  return
 var key="%d:%d" % [game.day,game.served]
 if service_gap!=key:
  service_gap=key
  service_wait=0
 if is_instance_valid(speech_label) and speech_revealed<speech_text.length():
  return
 service_wait+=delta
 if service_wait>=.65:
  service_wait=0
  game.next_visitor()
  dialogue=""
  persist()
  refresh.call_deferred()

func draw_shutters():
 shutter_view=preload("res://scripts/window_shutters.gd").new()
 shutter_view.position=visitor_window().position
 shutter_view.size=visitor_window().size
 shutter_view.openness=shutter_progress
 shutter_view.can_open=shutter_phase=="closed" and not closed and not game.won and not game.lost
 shutter_view.activated.connect(open_shop_window)
 stage.add_child(shutter_view)

func advance_customer(delta: float):
 if not customer_animations:
  return
 customer_elapsed+=delta
 # Completing a walk rebuilds the scene. Finish any inventory drag first.
 if get_viewport().gui_is_dragging() or not carried.is_empty():
  return
 if customer_phase=="arriving" and customer_elapsed>=CUSTOMER_ENTER_SECONDS:
  customer_phase="present"
  refresh.call_deferred()
 elif customer_phase=="leaving" and customer_elapsed>=CUSTOMER_EXIT_SECONDS:
  customer_person=-1
  customer_display_key=""
  customer_phase=""
  customer_elapsed=0.0
  if not game.visitor.is_empty():
   customer_person=int(game.visitor.person)
   customer_display_key=customer_target_key
   customer_phase="arriving"
  refresh.call_deferred()

func box(parent: Node, rect: Rect2) -> Control:
 var node = Control.new()
 node.position = rect.position
 node.size = rect.size
 parent.add_child(node)
 return node

func paper(parent: Node, rect: Rect2) -> Control:
 var node = Paper.new()
 node.position = rect.position
 node.size = rect.size
 parent.add_child(node)
 return node

func text_at(parent: Node, content: String, rect: Rect2, font_size: int = 20, color: Color = INK, bold: bool = false) -> Label:
 var label = Label.new()
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.clip_text = true
 label.add_theme_font_override("font",title_font if bold else body_font)
 label.add_theme_font_size_override("font_size",maxi(20,font_size))
 label.add_theme_constant_override("line_spacing",4)
 label.add_theme_color_override("font_color",color)
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(label)
 label.text = content
 label.position = rect.position
 label.size = rect.size
 label.size.y = maxf(rect.size.y,label.get_line_height()*float(content.count("\n")+1)+2)
 return label

func style(bg: Color, border: Color) -> StyleBoxFlat:
 var value = StyleBoxFlat.new()
 value.bg_color = bg
 value.border_color = border
 value.set_border_width_all(2)
 value.content_margin_left = 12
 value.content_margin_right = 12
 value.content_margin_top = 5
 value.content_margin_bottom = 5
 value.shadow_color = Color(0,0,0,0.25)
 value.shadow_size = 3
 value.shadow_offset = Vector2(1,3)
 return value

func button(parent: Node, caption: String, rect: Rect2, action: Callable, primary: bool = false, disabled: bool = false) -> Button:
 var btn = Button.new()
 btn.text = caption
 btn.position = rect.position
 btn.size = rect.size
 btn.disabled = disabled
 btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 btn.add_theme_font_override("font",title_font if primary else body_font)
 var button_font: Font=title_font if primary else body_font
 var button_size=22
 while button_size>16 and button_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,button_size).x>rect.size.x-24:
  button_size-=1
 btn.add_theme_font_size_override("font_size",button_size)
 var bg = RED if primary else Color("bc9c67")
 btn.add_theme_stylebox_override("normal",style(bg,Color("8f693e")))
 btn.add_theme_stylebox_override("hover",style(bg.lightened(0.15),Color("e9c889")))
 btn.add_theme_stylebox_override("pressed",style(bg.darkened(0.12),Color("65472f")))
 btn.add_theme_stylebox_override("focus",style(Color(0,0,0,0),Color("e9c889")))
 btn.add_theme_stylebox_override("disabled",style(Color("a88f66"),Color("9f855b")))
 btn.add_theme_color_override("font_color",Color("f0dfb6") if primary else INK)
 btn.add_theme_color_override("font_hover_color",Color("fff0c8") if primary else INK)
 btn.add_theme_color_override("font_pressed_color",Color("fff0c8") if primary else INK)
 btn.add_theme_color_override("font_disabled_color",Color("78674f"))
 btn.pressed.connect(action)
 parent.add_child(btn)
 return btn

func refresh():
 sync_shutter_model()
 sync_customer_visual()
 if is_instance_valid(stage):
  remove_child(stage)
  stage.queue_free()
 stage = box(self,Rect2(Vector2.ZERO,layout_size))
 # GUI picking follows sibling order, independently of the visual z-index.
 # A refreshed shop must stay behind its floating, interactive windows.
 move_child(stage,0)
 visual_settings.metrics.clear()
 var bg = preload("res://scripts/pixel_sprite.gd").new()
 bg.source_texture = load("res://assets/detail/shop-right-storage.png")
 bg.resample_filter=Image.INTERPOLATE_LANCZOS
 bg.name="ShopBackground"
 bg.pixel_group="shop"
 bg.cover_bounds=true
 bg.size = layout_size
 bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
 stage.add_child(bg)
 var decor = preload("res://scripts/interior.gd").new()
 decor.scale=world_stretch
 decor.furnishings = game.furnishings
 stage.add_child(decor)
 # Small, quiet nameplate; the shop remains the main image.
 var plaque = paper(stage,Rect2(Vector2(27,23)*world_stretch,Vector2(435,101)))
 text_at(plaque,"СОРОЧИЙ ДВОР",Rect2(21,16,395,39),30,INK,true)
 text_at(plaque,"Крепостной • путь к вольной",Rect2(22,58,390,28),20,MUTED)
 var purse = paper(stage,Rect2(layout_size.x-466,27,435,72))
 var purse_row=HBoxContainer.new()
 purse_row.name="PurseTextRow"
 purse_row.position=Vector2(20,14)
 purse_row.size=purse.size-Vector2(40,28)
 purse_row.alignment=BoxContainer.ALIGNMENT_CENTER
 purse_row.add_theme_constant_override("separation",28)
 purse_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
 purse.add_child(purse_row)
 var purse_title=text_at(purse_row,"СУНДУК",Rect2(0,0,100,32),20,MUTED,true)
 var purse_amount=text_at(purse_row,"%d монет" % game.cash_box_coins(),Rect2(0,0,230,40),29,INK,true)
 for label in [purse_title,purse_amount]:
  label.autowrap_mode=TextServer.AUTOWRAP_OFF
  label.clip_text=false
  label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 draw_town_street()
 draw_visitor()
 draw_shutters()
 draw_trade()
 draw_counter()
 draw_inventory()
 draw_world_objects()
 draw_calendar()
 if not is_instance_valid(cash_register):
  cash_register=preload("res://scripts/cash_register.gd").new()
  cash_register.host=self
  add_child(cash_register)
 var register_rect=world_rect(Rect2(1300,452,230,135))
 cash_register.position=register_rect.position
 cash_register.size=register_rect.size
 status = text_at(stage,"",Rect2(layout_size.x-460,780*world_stretch.y,430,140),22,Color("f0dcb4"))
 status.visible=selected_trade_uid.is_empty() and game.visitor.get("type","")!="inspection"
 var footer=box(stage,Rect2(layout_size.x-300,layout_size.y-58,274,36))
 footer.name="FooterActions"
 footer.z_index=40
 footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 button(footer,"Графика · F8",Rect2(0,0,180,36),toggle_graphics_debug)
 button(footer,"?",Rect2(194,0,36,36),func(): open_help())
 button(footer,"♪" if not muted else "×",Rect2(238,0,36,36),func(): muted = not muted; refresh())
 if game.won:
  show_ending(true)
 elif game.lost:
  show_ending(false)
 elif closed and not closing_day:
  show_day_report()

func prop_source(index: int) -> Dictionary:
 if prop_sources.has(index):
  return prop_sources[index]
 var source: Texture2D = load("res://assets/pixel/world-props.png")
 var cell_size = Vector2i(source.get_size()/Vector2(4,3))
 var origin = Vector2i(index%4,index/4)*cell_size
 var source_image = source.get_image()
 if source_image.is_compressed():
  source_image.decompress()
 var used = source_image.get_region(Rect2i(origin,cell_size)).get_used_rect().grow(1).intersection(Rect2i(Vector2i.ZERO,cell_size))
 var atlas = AtlasTexture.new()
 # Preserve the established layout, but sample the original detailed cutout.
 var detailed: Texture2D=load("res://assets/detail/world-props.png")
 var detail_cell=Vector2i(detailed.get_size()/Vector2(4,3))
 var detail_origin=Vector2i(index%4,index/4)*detail_cell
 var detail_image=detailed.get_image()
 if detail_image.is_compressed():
  detail_image.decompress()
 var detail_used=detail_image.get_region(Rect2i(detail_origin,detail_cell)).get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO,detail_cell))
 atlas.atlas = detailed
 atlas.region = Rect2(detail_used.position+detail_origin,detail_used.size)
 prop_sources[index]={"atlas":atlas,"used":used}
 return prop_sources[index]

func object_at(index: int, rect: Rect2, hint: String, action: Callable) -> Button:
 rect=world_rect(rect)
 var object = Button.new()
 object.name = "WorldObject%d" % index
 object.position = rect.position
 object.size = rect.size
 object.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 object.tooltip_text = hint
 var invisible = StyleBoxEmpty.new()
 for state in ["normal","hover","pressed","disabled","focus"]:
  object.add_theme_stylebox_override(state,invisible)
 var source=prop_source(index)
 var used: Rect2i=source.used
 var picture = preload("res://scripts/pixel_sprite.gd").new()
 picture.pixel_group="shop"
 picture.source_texture = source.atlas
 picture.resample_filter=Image.INTERPOLATE_LANCZOS
 var factor: float = minf(2.0,minf(rect.size.x/used.size.x,rect.size.y/used.size.y))
 picture.size = Vector2(used.size)*factor
 picture.position = Vector2((rect.size.x-picture.size.x)/2,rect.size.y-picture.size.y).snapped(Vector2(2,2))
 picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
 picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 var material = ShaderMaterial.new()
 material.shader = preload("res://scripts/alpha_outline.gdshader")
 picture.material = material
 object.add_child(picture)
 object.pressed.connect(func(): material.set_shader_parameter("highlighted",false); action.call())
 object.mouse_entered.connect(func():
  material.set_shader_parameter("highlighted",true))
 object.mouse_exited.connect(func(): material.set_shader_parameter("highlighted",false))
 object.focus_entered.connect(func(): material.set_shader_parameter("highlighted",true))
 object.focus_exited.connect(func(): material.set_shader_parameter("highlighted",false))
 stage.add_child(object)
 return object

func draw_world_objects():
 object_at(3,Rect2(114,167,78,143),"Грамота барона — оброк, крепостная повинность и вольная",func(): open_lord())
 object_at(2,Rect2(197,179,146,134),"Гербы на стене — отношения с жителями, знатью, церковью и гильдиями",func(): open_reputation())
 object_at(0,Rect2(141,526,222,68),"Открытая книга на прилавке — справочник оценщика, 28 товаров",func(): open_book())
 object_at(1,Rect2(10,522,128,76),"Книга с пером на прилавке — доходы, расходы и история сделок",func(): open_ledger())
 object_at(8,Rect2(258,850,174,128),"Купеческий ящик — карта дорог и накладные обозов",func(): open_supplies())
 object_at(7,Rect2(397,239,85,111),"Инструменты на стене — полки, убранство и улучшения мастерской",func(): open_improvements())
 var plants_ready: int = 0
 for pot in game.pots:
  if pot.get("ready",false):
   plants_ready += 1
 object_at(6,Rect2(956,387,136,106),"Горшки на подоконнике — посев, полив и урожай. Готово: %d" % plants_ready,func(): open_garden())
 object_at(4,Rect2(388,412,96,86),"Ступка у рабочего столика — алхимия: 8 рецептов",func(): open_workshop("alchemy"))
 object_at(5,Rect2(50,834,199,163),"Котелок в очаге — готовка: 8 блюд",func(): open_workshop("kitchen"))
 object_at(9,Rect2(1138,501,64,96),"Колокольчик на прилавке — закрыть лавку и закончить день",func(): end_day())

func draw_calendar():
 var calendar=ShopCalendar.new()
 calendar.name="ShopCalendar"
 calendar.day=game.day
 calendar.ink_font=title_font
 var rect=world_rect(Rect2(256,636,116,92))
 calendar.position=rect.position
 calendar.size=rect.size
 calendar.pressed.connect(open_calendar)
 stage.add_child(calendar)

func open_calendar():
 var year=int((game.day-1)/360)+1
 var sheet=modal("%s • год %d" % [ShopCalendar.month_name(game.day),year],740,660)
 var page=preload("res://scripts/calendar_page.gd").new()
 page.name="CalendarMonth"
 page.day=game.day
 page.ink_font=body_font
 page.position=Vector2(44,121)
 page.size=Vector2(652,474)
 sheet.add_child(page)

func draw_town_street():
 if game.town.is_empty(): return
 var street=preload("res://scripts/town_street.gd").new()
 street.name="LivingTownStreet"
 street.host=self
 street.scene=str(game.town.get("scene","normal"))
 var rect=visitor_window()
 street.position=rect.position
 street.size=rect.size
 stage.add_child(street)

func answer_story(choice: String):
 var coins_before=game.coins
 var actor=int(game.visitor.get("person",0))
 var relation_before=game.personal_relation(actor)
 var result=game.choose_story(choice)
 if result.get("ok",false) and is_instance_valid(trade_feedback):
  trade_feedback.emit_amount(game.coins-coins_before,true)
  trade_feedback.emit_amount(game.personal_relation(actor)-relation_before,false)
 dialogue=str(result.get("text",""))
 selected_trade_uid=""
 close_owned_inspection()
 refresh()
 persist()

func set_town_debug_visible(enabled: bool):
 town_debug_visible=enabled
 if enabled and not is_instance_valid(town_debug_panel):
  town_debug_panel=preload("res://scripts/town_debug_panel.gd").new()
  town_debug_panel.host=self
  town_debug_panel.position=Vector2(28,100)
  add_child(town_debug_panel)
 elif not enabled and is_instance_valid(town_debug_panel):
  remove_child(town_debug_panel)
  town_debug_panel.queue_free()
  town_debug_panel=null
 if is_instance_valid(debug_panel):
  var toggle=debug_panel.get_node_or_null("TownDebugToggle")
  if toggle!=null: toggle.set_pressed_no_signal(enabled)

func draw_visitor():
 var v: Dictionary = game.visitor
 if customer_person>=0:
  var person: Dictionary = game.citizen(customer_person)
  if ResourceLoader.exists("res://assets/detail/portraits.png"):
   var atlas = preload("res://scripts/citizens.gd").portrait_for(person)
   var opening = box(stage,visitor_window())
   opening.clip_contents = true
   opening.mouse_filter = Control.MOUSE_FILTER_IGNORE
   portrait = preload("res://scripts/pixel_sprite.gd").new()
   portrait.pixel_group="visitors"
   portrait.resample_filter=Image.INTERPOLATE_LANCZOS
   portrait.source_texture = atlas
   portrait.position = customer_position()
   portrait.size = Vector2(256,256)
   portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
   portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
   opening.add_child(portrait)
 if customer_phase=="leaving":
  var departing: Dictionary=game.citizen(customer_person)
  draw_dialogue("%s • %s" % [departing.name,departing.role],"«%s»" % (dialogue if not dialogue.is_empty() else game.say("farewell",{},str(departing.id))))
  return
 if not v.is_empty():
  var person: Dictionary=game.citizen(int(v.person))
  var line: String = dialogue if not dialogue.is_empty() else game.visitor_words()
  if v.type == "inspection" and dialogue.is_empty():
   line = game.visitor_words()
  draw_dialogue("%s • %s" % [person.name,person.role],"«%s»" % line)
 else:
  if not game.trading_open:
   return
  if game.served>=game.capacity and not game.won and not game.lost:
   draw_dialogue("Лавочник","«%s»" % game.evening_words())
  elif not dialogue.is_empty():
   draw_dialogue(speech_heading,"«%s»" % dialogue,true)

func draw_dialogue(heading: String, message: String, advance: bool=false) -> Control:
 if not advance:
  speech_heading=heading
 var story=not advance and game.visitor.get("type","")=="story" and customer_phase!="leaving"
 var buyer=not advance and game.visitor.get("type","")=="buyer" and customer_phase!="leaving"
 var sheet=paper(stage,world_rect(Rect2(465,4,638,218) if story else (Rect2(465,8,638,208) if buyer else Rect2(465,12,638,144))))
 sheet.name="DialoguePaper"
 var title=text_at(sheet,heading,Rect2(26,18,sheet.size.x-52,26),20,INK,true)
 title.autowrap_mode=TextServer.AUTOWRAP_OFF
 title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 if heading.length()>44: title.add_theme_font_size_override("font_size",18)
 title.name="DialogueHeading"
 if advance:
  title.autowrap_mode=TextServer.AUTOWRAP_OFF
  title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 var top=44.0
 var scroll=ScrollContainer.new()
 scroll.name="DialogueBody"
 scroll.position=Vector2(26,top)
 scroll.size=Vector2(sheet.size.x-52,sheet.size.y-top-(87 if story else (64 if buyer else 18)))
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sheet.add_child(scroll)
 var line=Label.new()
 line.name="DialogueText"
 line.text=message
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 line.add_theme_font_size_override("font_size",20 if story else 22)
 line.add_theme_color_override("font_color",INK)
 line.add_theme_constant_override("line_spacing",4)
 line.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 scroll.add_child(line)
 var actor=customer_display_key if customer_person>=0 else speech_actor
 var next_speech_key=actor+"|"+message
 if next_speech_key!=speech_key:
  speech_key=next_speech_key
  speech_actor=actor
  speech_text=message
  speech_revealed=0.0
 speech_label=line
 line.visible_characters=mini(floori(speech_revealed),message.length()) if speech_animations else -1
 scroll.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and speech_revealed<speech_text.length():
   finish_speech()
   scroll.accept_event())
 if story:
  var replies=game.story_choices()
  for n in range(replies.size()):
   var reply:Dictionary=replies[n]
   var b=button(sheet,reply.text,Rect2(22,sheet.size.y-85+n*27,sheet.size.x-44,26),func(): answer_story(reply.id),false,not customer_ready())
   b.name="StoryChoice_"+reply.id
   b.add_theme_font_size_override("font_size",16)
   b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
   b.tooltip_text=reply.text
 if buyer:
  var response=button(sheet,"Больше ничего нет",Rect2(sheet.size.x-326,sheet.size.y-49,300,31),refuse_remaining_requests,false,not customer_ready())
  response.name="BuyerDeclineResponse"
 return sheet

func finish_speech():
 speech_revealed=float(speech_text.length())
 if is_instance_valid(speech_label):
  speech_label.visible_characters=-1

func advance_speech(delta: float):
 if not speech_animations or not is_instance_valid(speech_label):
  return
 speech_revealed=minf(float(speech_text.length()),speech_revealed+delta*SPEECH_LETTERS_PER_SECOND)
 speech_label.visible_characters=floori(speech_revealed) if speech_revealed<speech_text.length() else -1

func draw_trade():
 if not game.pending_trade.is_empty() or game.visitor.get("type","")=="story": return
 if not customer_ready():
  return
 if game.visitor.is_empty():
  return
 if game.visitor.get("type","")!="inspection" and (selected_trade_uid.is_empty() or not game.visitor.has("item")):
  return
 var v: Dictionary = game.visitor
 if v.type == "inspection":
  var sheet = paper(stage,Rect2(layout_size.x-392,112*world_stretch.y,392,807))
  sheet.name="InspectionPanel"
  sheet.z_index=20
  text_at(sheet,"КУПЧАЯ",Rect2(22,23,348,40),29,INK,true)
  text_at(sheet,"ГОРОДСКОЙ ПРИКАЗ",Rect2(22,92,348,40),23,RED,true)
  text_at(sheet,"О досмотре торговых рядов\n\nСержант сверяет товар с описями пропавших вещей. Краденое будет изъято; за каждую вещь назначен штраф 18 монет.\n\nМожно позволить осмотр или предложить кошель за молчание.",Rect2(22,169,348,300),22)
  text_at(sheet,"Подозрение стражи: %d / 100" % game.suspicion,Rect2(22,498,348,55),20,RED)
  button(sheet,"Разрешить досмотр",Rect2(22,585,348,52),func(): finish_inspection(false),true)
  button(sheet,"Поднести кошель · 25",Rect2(22,652,348,52),func(): finish_inspection(true),false,game.cash_box_coins()<25)
  return
 var item: Dictionary = v.item
 var definition: Dictionary = Catalog.definition(item.id)
 var panel=box(stage,Rect2(layout_size.x-500,112*world_stretch.y,500,807))
 panel.name="InspectionPanel"
 panel.z_index=20
 var table=preload("res://scripts/inspection_table.gd").new()
 table.name="LinenInspectionTable"
 table.size=Vector2(500,500)
 table.item=item
 panel.add_child(table)
 var close_inspection=button(panel,"×",Rect2(452,8,36,36),func(): selected_trade_uid=""; refresh())
 close_inspection.name="CloseInspection"
 close_inspection.tooltip_text="Убрать предмет со столика"
 var sheet=paper(panel,Rect2(0,512,500,285 if v.type=="seller" else 200))
 text_at(sheet,definition.name,Rect2(22,18,456,38),25,INK,true)
 price_picker=preload("res://scripts/price_picker.gd").new()
 price_picker.name="PricePicker"
 price_picker.position=Vector2(22,73)
 price_picker.size=Vector2(456,44)
 var allowed=game.negotiation_bounds()
 price_picker.set_bounds(allowed.x,allowed.y)
 price_picker.value=int(v.offer)
 sheet.add_child(price_picker)
 var negotiate_button=button(sheet,"Предложить цену",Rect2(22,132,280,44),func(): trade(),true)
 negotiate_button.name="NegotiatePrice"
 button(sheet,"Отказаться",Rect2(316,132,162,44),refuse_current_offer)
 if v.type=="seller":
  button(sheet,"Это подделка!",Rect2(22,188,456,34),accuse_trade_item).name="AccuseCounterfeit"
  button(sheet,"Позвать стражу",Rect2(22,232,456,30),func(): report_crime())

func draw_counter():
 # Purchased goods remain here, even after the seller has left.
 if not is_instance_valid(counter_place):
  counter_place=preload("res://scripts/physical_place.gd").new()
  counter_place.name="CounterPlace"
  counter_place.kind="counter"
  counter_place.host=self
  counter_place.inspect_item.connect(counter_item_clicked)
  counter_place.changed.connect(persist)
  counter_place.size=world_rect(COUNTER_AREA).size
  counter_place.position=world_rect(COUNTER_AREA).position
  add_child(counter_place)
  move_child(counter_place,1)
 counter_place.game=game
 counter_place.position=world_rect(COUNTER_AREA).position
 counter_place.size=world_rect(COUNTER_AREA).size
 counter_place.synchronize()

func counter_item_clicked(uid: String):
 if not game.cash_pile(uid).is_empty() or not game.pending_trade.is_empty(): return
 if debug_item(uid)!=null:
  open_item_debug(uid)
  return
 if counter_place.is_owned(uid):
  if game.visitor.get("type","")=="buyer" and selected_trade_uid==uid:
   offer_stock(uid)
  else:
   open_stock(uid)
 else:
  select_customer_offer(uid)

func select_customer_offer(uid: String):
 if not game.select_offer(uid):
  return
 close_owned_inspection()
 selected_trade_uid=uid
 dialogue=game.selected_offer_words()
 refresh()

func draw_inventory():
 game.ensure_layout()
 if not is_instance_valid(shelf_place):
  shelf_place=preload("res://scripts/physical_place.gd").new()
  shelf_place.name="ShelfPlace"
  shelf_place.kind="shelf"
  shelf_place.host=self
  shelf_place.inspect_item.connect(on_stock_clicked)
  shelf_place.changed.connect(persist)
  shelf_place.position=world_rect(Rect2(510,754,565,197)).position
  shelf_place.size=world_rect(Rect2(510,754,565,197)).size
  add_child(shelf_place)
  move_child(shelf_place,1)
 shelf_place.game=game
 shelf_place.position=world_rect(Rect2(510,754,565,197)).position
 shelf_place.size=world_rect(Rect2(510,754,565,197)).size
 shelf_place.synchronize()
 if not is_instance_valid(alcove_place):
  alcove_place=preload("res://scripts/physical_place.gd").new()
  alcove_place.name="AlcovePlace"
  alcove_place.kind="alcove"
  alcove_place.host=self
  alcove_place.inspect_item.connect(on_stock_clicked)
  alcove_place.changed.connect(persist)
  alcove_place.position=world_rect(ALCOVE_AREA).position
  alcove_place.size=world_rect(ALCOVE_AREA).size
  add_child(alcove_place)
  move_child(alcove_place,1)
 alcove_place.game=game
 alcove_place.position=world_rect(ALCOVE_AREA).position
 alcove_place.size=world_rect(ALCOVE_AREA).size
 alcove_place.synchronize()
 game.shelf_placement=reserve_storage_batch

func physical_places() -> Array:
 return [shelf_place,alcove_place,counter_place]

func reserve_storage_batch(batch: Array) -> bool:
 var places=[shelf_place,alcove_place]
 var groups=[[],[]]
 var plans=[[],[]]
 for item in batch:
  var assigned=false
  for index in range(places.size()):
   var candidate=groups[index].duplicate()
   candidate.append(item)
   var poses=places[index].plan_spots(candidate)
   if poses.size()==candidate.size():
    groups[index]=candidate
    plans[index]=poses
    assigned=true
    break
  if not assigned:
   return false
 for index in range(places.size()):
  places[index].commit_spots(groups[index],plans[index])
 return true

func physical_point_obscured(point: Vector2) -> bool:
 if is_instance_valid(trade_log_panel) and (trade_log_panel.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,trade_log_panel.size)).has_point(point):
  return true
 if not is_instance_valid(stage):
  return false
 if is_instance_valid(town_debug_panel) and town_debug_panel.get_global_rect().has_point(get_global_transform_with_canvas().affine_inverse()*point): return true
 for node_name in ["InspectionPanel","InspectionSurface","FooterActions"]:
  var node=stage.get_node_or_null(node_name)
  if is_instance_valid(node) and node.visible and (node.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,node.size)).has_point(point):
   return true
 return false

func start_physical_drag(source: Control,body: RigidBody2D,grab: Vector2):
 if body.item.get("currency",false):
  cash_register.take_from_counter(source,body)
  return
 if not game.pending_trade.is_empty() and str(body.item.uid)==str(game.pending_trade.uid): return
 if not carried.is_empty():
  return
 body.sync_pending_pose()
 carried={"source":source,"body":body,"grab":grab,"position":body.position,"angle":body.rotation}
 carry_angle=body.rotation
 carry_motion=preload("res://scripts/held_item_motion.gd").new()
 var anchor=source.get_global_transform_with_canvas()*(body.position+grab.rotated(body.rotation))
 carry_motion.setup(body.geometry,grab,body.rotation,body.angular_velocity,get_global_transform_with_canvas().affine_inverse()*anchor)
 body.held=true
 body.freeze=true
 body.collision_layer=0
 body.collision_mask=0
 body.visible=false
 carry_preview=TextureRect.new()
 carry_preview.texture=body.geometry.texture
 carry_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 carry_preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 carry_preview.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 carry_preview.size=body.geometry.size
 carry_preview.pivot_offset=carry_preview.size*.5
 carry_preview.z_index=90
 add_child(carry_preview)
 move_physical_drag(source.get_global_transform_with_canvas()*(body.position+grab.rotated(body.rotation)))

func move_physical_drag(point: Vector2):
 if carried.is_empty():
  return
 carry_point=point
 update_carried_preview()

func update_carried_preview():
 if carried.is_empty():
  return
 var local=get_global_transform_with_canvas().affine_inverse()*carry_point
 carry_preview.position=local-carry_preview.size*.5-Vector2(carried.grab).rotated(carry_angle)
 carry_preview.rotation=carry_angle

func rotate_physical_drag(angle: float):
 if carried.is_empty():
  return
 carry_motion.turn(angle)
 carry_angle=carry_motion.angle
 move_physical_drag(carry_point)

func finish_physical_drag(source: Control,point: Vector2):
 if carried.is_empty():
  return
 var body: RigidBody2D=carried.body
 var target: Control
 for place in physical_places():
  if is_instance_valid(place) and not physical_point_obscured(point) and (place.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,place.size)).has_point(point):
   target=place
   break
 if target!=source and not body.owned:
  target=null
 var uid=str(body.item.uid)
 var item: Dictionary=body.item
 var release_position: Vector2=carried.position
 var release_angle: float=carried.angle
 var moved=false
 if target!=null:
  var local=target.get_global_transform_with_canvas().affine_inverse()*point-Vector2(carried.grab).rotated(carry_angle)
  local=target.bounded(local,body.geometry,carry_angle)
  if body.owned:
   item.location=target.kind
  item.physics_x=local.x/target.size.x
  item.physics_y=local.y/target.size.y
  item.physics_angle=carry_angle
  var velocity=carry_motion.release_velocity()
  item.physics_vx=velocity.x/target.size.x
  item.physics_vy=velocity.y/target.size.y
  item.physics_spin=carry_motion.angular_velocity
  release_position=local
  release_angle=carry_angle
  if target!=source:
   source.remove_body(uid)
  moved=true
 if is_instance_valid(body) and target==source or (is_instance_valid(body) and target==null):
  body.release_at(release_position,release_angle,carry_motion.release_velocity() if moved else Vector2.ZERO,carry_motion.angular_velocity if moved else 0.0)
 carried.clear()
 carry_motion=null
 carry_preview.queue_free()
 carry_preview=null
 for place in physical_places():
  place.synchronize()
 if moved and debug_item(uid)==null and item.get("location","")=="counter" and counter_place.is_owned(uid) and game.visitor.get("type","")=="buyer":
  offer_stock(uid)
 elif moved and item.get("location","")!="counter" and selected_trade_uid==uid:
  selected_trade_uid=""
  game.clear_buyer_selection()
  dialogue=""
  refresh()
 persist()

func trade():
 var result: Dictionary = game.negotiate(int(price_picker.value),payment_interactions)
 dialogue = result.text
 selected_trade_uid=str(game.visitor.item.uid) if not result.ok and not result.get("left",false) and game.visitor.has("item") else ""
 if result.ok and not result.get("pending",false):
  play_coin()
 if result.get("pending",false): close_owned_inspection()
 persist()
 refresh()

func accuse_trade_item():
 var result=game.accuse_counterfeit()
 dialogue=result.text
 persist()
 refresh()

func refuse_current_offer():
 var buyer=game.visitor.get("type","")=="buyer"
 var words=game.say("decline_buyer" if buyer else "decline_seller",{},selected_trade_uid)
 game.refuse_offer()
 selected_trade_uid=""
 dialogue=words
 if buyer:
  if not game.visitor.is_empty():
   dialogue=game.say("decline_buyer_more",{"wants":game.buyer_wants()},"remaining")
 persist()
 refresh()

func refuse_remaining_requests():
 if game.visitor.get("type","")!="buyer" or not customer_ready():
  return
 var words=game.say("decline_remaining",{},"remaining")
 game.refuse()
 selected_trade_uid=""
 dialogue=words
 persist()
 refresh()

func report_crime():
 dialogue = game.report_theft()
 selected_trade_uid = ""
 persist()
 refresh()

func finish_inspection(bribe: bool):
 dialogue = game.inspection(bribe)
 persist()
 refresh()

func persist():
 if "--ui-test" in OS.get_cmdline_user_args() or "--manual-test" in OS.get_cmdline_user_args() or "--boot-test" in OS.get_cmdline_user_args():
  return
 game.closed = closed
 if not game.save_to(save_path):
  if is_instance_valid(status):
   status.text = "Не удалось записать сохранение. Проверьте свободное место."

func modal(title: String, width: float = 1120, height: float = 820, floating: bool=false) -> Control:
 close_modal(true)
 if is_instance_valid(stage):
  for child in stage.get_children():
   if str(child.name).begins_with("ObjectOutline"):
    child.hide()
 overlay=box(self,Rect2(Vector2.ZERO,layout_size))
 overlay.z_index=100
 overlay.set_meta("floating",floating)
 if floating:
  overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var shade=ColorRect.new()
 shade.color=Color.TRANSPARENT if floating else Color(0.025,0.015,0.009,0.78)
 shade.mouse_filter=Control.MOUSE_FILTER_IGNORE if floating else Control.MOUSE_FILTER_STOP
 shade.size=layout_size
 overlay.add_child(shade)
 var location=Vector2(layout_size.x-width,112*world_stretch.y) if floating else (layout_size-Vector2(width,height))*.5
 var sheet=paper(overlay,Rect2(location,Vector2(width,height)))
 overlay.set_meta("sheet",sheet)
 var shield=Control.new()
 shield.size=sheet.size
 shield.mouse_filter=Control.MOUSE_FILTER_STOP
 sheet.add_child(shield)
 text_at(sheet,title,Rect2(26,25,width-105,65) if floating else Rect2(39,29,width-140,49),24 if floating else 31,INK,true)
 button(sheet,"×",Rect2(width-65,25,36,36) if floating else Rect2(width-80,30,42,39),func(): close_modal())
 return sheet

func close_modal(_immediate: bool=false):
 if is_instance_valid(overlay):
  remove_child(overlay)
  overlay.queue_free()
 overlay=null

func toggle_graphics_debug():
 if is_instance_valid(item_debug_panel):
  close_item_debug(false)
  return
 if is_instance_valid(debug_panel):
  visual_settings.save_settings()
  remove_child(debug_panel)
  debug_panel.queue_free()
  debug_panel=null
  debug_readouts.clear()
  return
 debug_panel=paper(self,Rect2(18,85,560,890))
 debug_panel.name="GraphicsDebug"
 debug_panel.z_index=300
 debug_panel.mouse_filter=Control.MOUSE_FILTER_STOP
 var handle=box(debug_panel,Rect2(12,8,482,68))
 handle.mouse_default_cursor_shape=Control.CURSOR_DRAG
 handle.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   debug_dragging=event.pressed
  elif event is InputEventMouseMotion and debug_dragging:
   debug_panel.position+=event.relative/scale
   debug_panel.position=debug_panel.position.clamp(Vector2.ZERO,(layout_size-debug_panel.size).max(Vector2.ZERO)))
 text_at(handle,"Графика · отладка",Rect2(12,14,450,36),26,INK,true)
 button(debug_panel,"×",Rect2(500,20,36,36),toggle_graphics_debug)
 text_at(debug_panel,"1 — полная детализация.\n2–8 — степень пикселизации.",Rect2(26,83,508,65),20,MUTED)
 for i in range(VisualSettings.GROUPS.size()):
  var group: String=VisualSettings.GROUPS[i]
  var y=163+i*87
  text_at(debug_panel,VisualSettings.LABELS[i],Rect2(26,y,430,27),20,INK,true)
  var value_label=text_at(debug_panel,"",Rect2(459,y,76,27),20,RED,true)
  var slider=HSlider.new()
  slider.name="PixelSlider_"+group
  slider.position=Vector2(30,y+34)
  slider.size=Vector2(310,25)
  slider.min_value=1
  slider.max_value=8
  slider.step=1
  slider.tick_count=8
  slider.ticks_on_borders=true
  slider.value=visual_settings.pitch(group,int(get_viewport().get_meta("art_pixel_pitch",2)))
  debug_panel.add_child(slider)
  var resolution=text_at(debug_panel,"",Rect2(357,y+32,180,44),20,MUTED)
  debug_readouts[group]={"value":value_label,"resolution":resolution,"slider":slider}
  slider.value_changed.connect(func(value): visual_settings.set_pitch(group,roundi(value)))
 var town_toggle=CheckBox.new()
 town_toggle.name="TownDebugToggle"
 town_toggle.text="Город · жители, семьи и события"
 town_toggle.position=Vector2(26,811)
 town_toggle.size=Vector2(508,30)
 town_toggle.add_theme_font_size_override("font_size",18)
 town_toggle.add_theme_color_override("font_color",INK)
 town_toggle.button_pressed=town_debug_visible
 town_toggle.toggled.connect(set_town_debug_visible)
 debug_panel.add_child(town_toggle)
 var physics_toggle=CheckBox.new()
 physics_toggle.name="PhysicsBoundsToggle"
 physics_toggle.text="Показать границы физики"
 physics_toggle.position=Vector2(26,696)
 physics_toggle.size=Vector2(508,34)
 physics_toggle.add_theme_font_size_override("font_size",20)
 physics_toggle.add_theme_color_override("font_color",INK)
 physics_toggle.add_theme_color_override("font_hover_color",INK)
 physics_toggle.add_theme_color_override("font_pressed_color",INK)
 physics_toggle.add_theme_color_override("font_hover_pressed_color",INK)
 physics_toggle.button_pressed=visual_settings.show_physics_bounds
 physics_toggle.toggled.connect(func(enabled): visual_settings.show_physics_bounds=enabled)
 debug_panel.add_child(physics_toggle)
 var trade_toggle=CheckBox.new()
 trade_toggle.name="TradeLogToggle"
 trade_toggle.text="Окно журнала торговли"
 trade_toggle.position=Vector2(26,731)
 trade_toggle.size=Vector2(508,32)
 trade_toggle.add_theme_font_size_override("font_size",20)
 for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
  trade_toggle.add_theme_color_override(state,INK)
 trade_toggle.button_pressed=visual_settings.show_trade_log
 trade_toggle.toggled.connect(set_trade_log_visible)
 debug_panel.add_child(trade_toggle)
 button(debug_panel,"Предметы · размеры и варианты",Rect2(26,771,508,35),func(): open_item_debug()).name="OpenItemSizeDebug"

 button(debug_panel,"По умолчанию",Rect2(26,844,242,34),func():
  visual_settings.reset()
  physics_toggle.set_pressed_no_signal(false)
  set_trade_log_visible(false)
  var fallback=int(get_viewport().get_meta("art_pixel_pitch",2))
  for group in debug_readouts:
   debug_readouts[group].slider.set_value_no_signal(visual_settings.pitch(group,fallback)))
 button(debug_panel,"Сохранить",Rect2(285,844,249,34),func():
  var result=visual_settings.save_settings()
  if is_instance_valid(status):
   status.text="Настройки изображения сохранены." if result==OK else "Не удалось сохранить настройки изображения.")
 update_debug_readouts()

func set_trade_log_visible(enabled: bool):
 visual_settings.show_trade_log=enabled
 if enabled and not is_instance_valid(trade_log_panel):
  trade_log_panel=preload("res://scripts/trade_log_panel.gd").new()
  trade_log_panel.host=self
  trade_log_panel.position=Vector2(maxf(18,layout_size.x-918),150)
  add_child(trade_log_panel)
  if is_instance_valid(debug_panel):
   move_child(debug_panel,get_child_count()-1)
  if is_instance_valid(item_debug_panel):
   move_child(item_debug_panel,get_child_count()-1)
 elif not enabled and is_instance_valid(trade_log_panel):
  remove_child(trade_log_panel)
  trade_log_panel.queue_free()
  trade_log_panel=null
 if is_instance_valid(debug_panel):
  var toggle=debug_panel.get_node_or_null("TradeLogToggle")
  if toggle!=null:
   toggle.set_pressed_no_signal(enabled)
 visual_settings.save_settings()

func open_item_debug(uid: String=""):
 if is_instance_valid(item_debug_panel):
  if not uid.is_empty():
   item_debug_panel.select_existing(uid)
  move_child(item_debug_panel,get_child_count()-1)
  return
 if is_instance_valid(debug_panel):
  toggle_graphics_debug()
 item_debug_panel=preload("res://scripts/item_debug_panel.gd").new()
 item_debug_panel.host=self
 item_debug_panel.selected_uid=uid if not uid.is_empty() else debug_selected_uid
 item_debug_panel.position=Vector2(18,85)
 item_debug_panel.closed.connect(close_item_debug)
 add_child(item_debug_panel)

func close_item_debug(back_to_graphics: bool=false):
 if is_instance_valid(item_debug_panel):
  remove_child(item_debug_panel)
  item_debug_panel.queue_free()
 item_debug_panel=null
 if back_to_graphics:
  toggle_graphics_debug()

func debug_item(uid: String):
 for item in debug_goods:
  if str(item.uid)==uid:
   return item
 return null

func spawn_debug_item(id: String) -> String:
 debug_item_sequence+=1
 var item={"id":id,"uid":"debug-%d-%d" % [Time.get_ticks_usec(),debug_item_sequence],"defects":0,"condition":100,"fake":false,"royal":false,"stolen":false,"paid":0,"known":[],"location":"counter"}
 var data=preload("res://scripts/physical_items.gd").geometry(item)
 var spot=counter_place.free_start(data,counter_place.size*Vector2(.56,.68),0)
 item.physics_x=spot.x/counter_place.size.x
 item.physics_y=spot.y/counter_place.size.y
 item.physics_angle=0.0
 item.physics_spin=0.0
 debug_goods.append(item)
 counter_place.synchronize()
 return item.uid

func synchronize_debug_goods():
 if not carried.is_empty():
  finish_physical_drag(carried.source,Vector2(-10000,-10000))
 for place in physical_places():
  place.synchronize()

func refresh_item_size(id: String):
 preload("res://scripts/physical_items.gd").invalidate_size(id)
 synchronize_debug_goods()

func clear_debug_goods():
 if not carried.is_empty() and debug_item(str(carried.body.item.uid))!=null:
  finish_physical_drag(carried.source,Vector2(-10000,-10000))
 debug_goods.clear()
 synchronize_debug_goods()

func update_debug_readouts():
 if not is_instance_valid(debug_panel):
  return
 for group in debug_readouts:
  debug_readouts[group].value.text="%d px" % visual_settings.pitch(group,int(get_viewport().get_meta("art_pixel_pitch",2)))
  var metric: Dictionary=visual_settings.metrics.get(group,{})
  if metric.is_empty():
   debug_readouts[group].resolution.text="Нет на экране"
  else:
   debug_readouts[group].resolution.text="%d × %d%s" % [metric.raster.x,metric.raster.y," / яч." if metric.cell else ""]

func open_book():
 if is_instance_valid(guide_window):
  move_child(guide_window,get_child_count()-1)
  return
 var book=preload("res://scripts/guide_book.gd").new()
 book.host=self
 book.animations_enabled=book_animations
 book.size=Vector2(1060,780)
 book.position=guide_window_position.clamp(Vector2.ZERO,(layout_size-book.size).max(Vector2.ZERO))
 book.z_index=120
 book.closed.connect(func():
  guide_window_position=book.position
  if guide_window==book:
   guide_window=null
  remove_child(book)
  book.queue_free())
 guide_window=book
 add_child(book)

func close_book():
 if is_instance_valid(guide_window):
  guide_window.request_close()

func open_reputation():
 if rep_tab!="factions":
  var page=modal("Городские знакомства",1260,880)
  button(page,"Горожане",Rect2(44,98,250,40),func(): rep_tab="citizens"; open_reputation(),true).name="CitizenTab"
  button(page,"Сословия",Rect2(310,98,250,40),func(): rep_tab="factions"; open_reputation()).name="FactionTab"
  var book=preload("res://scripts/citizen_book.gd").new()
  book.host=self
  book.game=game
  book.position=Vector2(44,158)
  book.size=Vector2(1172,650)
  page.add_child(book)
  return
 var sheet = modal("Гербы и расположение")
 button(sheet,"Горожане",Rect2(44,98,250,40),func(): rep_tab="citizens"; open_reputation()).name="CitizenTab"
 button(sheet,"Сословия",Rect2(310,98,250,40),func(): rep_tab="factions"; open_reputation(),true).name="FactionTab"
 var keys = Catalog.FACTIONS.keys()
 for i in range(keys.size()):
  var key: String = keys[i]
  var value: int = int(game.reputation[key])
  var x: float = 43+(i%3)*353
  var y: float = 162+(i/3)*237
  text_at(sheet,Catalog.FACTIONS[key],Rect2(x,y,312,35),25,INK,true)
  text_at(sheet,"%+d" % value,Rect2(x,y+45,312,44),34,GREEN if value>=0 else RED,true)
  var line = ColorRect.new()
  line.position = Vector2(x,y+100)
  line.size = Vector2(300,8)
  line.color = Color("aa8a56")
  sheet.add_child(line)
  var fill = ColorRect.new()
  fill.position = Vector2(x+150 if value>=0 else x+150+value*1.5,y+100)
  fill.size = Vector2(maxi(2,absi(value)*1.5),8)
  fill.color = GREEN if value>=0 else RED
  sheet.add_child(fill)
  text_at(sheet,"Уважают" if value>=25 else ("Не доверяют" if value<=-20 else "Присматриваются"),Rect2(x,y+126,312,31),18,MUTED)
 text_at(sheet,"Записи городского приказа",Rect2(43,658,1020,39),24,RED,true)
 text_at(sheet,"Подозрение: %d / 100   •   Нарушений при досмотре: %d\nЧестные сделки укрепляют имя. Подделки, ложные доносы и краденое оставляют след." % [game.suspicion,game.strike],Rect2(43,709,1025,78),19)

func open_ledger():
 var sheet = modal("Расходная книга")
 text_at(sheet,"В сундуке: %d мон.   •   Выручка дня: %d   •   Расходы дня: %d" % [game.coins,game.income,game.spending],Rect2(42,91,1030,38),21,MUTED)
 var scroll = ScrollContainer.new()
 scroll.position = Vector2(42,154)
 scroll.size = Vector2(1034,491)
 sheet.add_child(scroll)
 var list = VBoxContainer.new()
 list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 list.add_theme_constant_override("separation",15)
 scroll.add_child(list)
 for entry in game.ledger:
  var label = Label.new()
  label.text = str(entry)
  label.add_theme_color_override("font_color",INK)
  label.add_theme_font_size_override("font_size",19)
  label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  list.add_child(label)
 text_at(sheet,"Дрова и еда: %d мон./день." % game.daily_fee(),Rect2(42,675,1025,38),20,MUTED)

func open_stock(uid: String):
 selected_uid = uid
 var item: Dictionary = {}
 for candidate in game.stock:
  if candidate.uid == uid:
   item = candidate
   break
 if item.is_empty():
  return
 selected_trade_uid=""
 refresh()
 var entry: Dictionary = Catalog.definition(item.id)
 var sheet=modal(entry.name,500,807,true)
 overlay.set_meta("owned_inspection",true)
 var icon=preload("res://scripts/inspection_table.gd").new()
 icon.name="StoredInspectionTable"
 icon.position=Vector2(10,95)
 icon.size=Vector2(480,480)
 icon.item=item
 sheet.add_child(icon)
 if bool(item.fake):
  var tag=paper(sheet,Rect2(28,112,200,39))
  tag.name="CounterfeitOwnedTag"
  text_at(tag,"Подделка",Rect2(10,7,141,27),20,RED,true)
  var toggle=preload("res://scripts/counterfeit_sale_toggle.gd").new()
  toggle.name="SellAsOriginalToggle"
  toggle.position=Vector2(159,3)
  toggle.size=Vector2(32,32)
  toggle.locked=game.sale_preference_locked(uid)
  toggle.disabled=toggle.locked
  toggle.button_pressed=bool(item.get("sell_as_original",false))
  toggle.toggled.connect(func(enabled):
   if game.set_sale_preference(uid,enabled): persist())
  tag.add_child(toggle)
 text_at(sheet,"Закуплено за %d монет" % item.paid,Rect2(22,594,456,42),22,INK,true)
 button(sheet,"Отремонтировать · %d мон." % maxi(8,roundi(Catalog.definition(item.id).value*0.12)),Rect2(22,657,456,44),func(): dialogue=game.repair(uid); persist(); open_stock(uid),false,closed or game.won or game.lost)

func close_owned_inspection():
 if is_instance_valid(overlay) and overlay.get_meta("owned_inspection",false): close_modal()


func on_stock_clicked(uid: String):
 if debug_item(uid)!=null:
  open_item_debug(uid)
  return
 open_stock(uid)

func offer_stock(uid: String):
 var presented=false
 for item in game.stock:
  if str(item.uid)==uid and item.get("location","")=="counter":
   presented=true
 if not presented or game.visitor.get("type","")!="buyer" or not customer_ready():
  return
 if game.select_buyer_stock(uid):
  selected_trade_uid=uid
  selected_uid=uid
  dialogue=str(game.visitor.get("presentation",{}).get("words",game.selected_offer_words()))
 else:
  selected_trade_uid=""
  game.clear_buyer_selection()
  dialogue=game.say("not_requested",{"wants":game.buyer_wants()},uid)
 persist()
 close_modal()
 refresh()

func focus_storage():
 close_modal()
 if is_instance_valid(shelf_place):
  shelf_place.grab_focus()

func end_day():
 if closing_day or shutter_phase=="opening":
  return
 if closed and not game.won and not game.lost:
  show_day_report()
  return
 if game.won or game.lost:
  return
 closed = true
 closing_day=true
 shutter_close_from=shutter_progress
 shutter_phase="waiting_close"
 if customer_person>=0:
  dialogue=game.say("closing",{},"end-day")
 game.close_day()
 persist()
 refresh()

func show_day_report():
 var sheet = modal("Лавка закрыта • день %d" % game.day,930,690)
 var report_lines: PackedStringArray=[]
 for line in game.report.split("\n"):
  if not line.begins_with("До оброка:") and line!="Оброк этой недели уже уплачен.":
   report_lines.append(line)
 text_at(sheet,"\n".join(report_lines),Rect2(43,125,840,316),25)
 text_at(sheet,"Ночью продвинутся политые растения, приготовятся партии и подойдут обозы.",Rect2(43,468,840,93),20,MUTED)
 button(sheet,"Зажечь свечи нового дня →",Rect2(43,589,840,49),start_next_morning,true).name="NextMorning"

func start_next_morning():
 close_modal()
 game.advance_day()
 closed=game.closed
 shutter_model_id=0
 dialogue=""
 persist()
 refresh()

func show_ending(victory: bool):
 var ghost=game.town.get("ending","")=="king_ghost"
 var sheet = modal("Король города-призрака" if ghost else ("Вы свободны!" if victory else "Управляющий забрал ключи"),1000,680)
 var ending_text="Вольная скреплена печатью барона. Вы больше не крепостной: ни ваша работа, ни ваша жизнь не принадлежат хозяину.\n\nДо свободы вы дошли за %d дней. Оброка за всё время уплачено: %d монет. Город запомнит ваши сделки." % [game.day,game.tribute_paid] if victory and not ghost else game.report
 text_at(sheet,ending_text,Rect2(45,130,910,320),26)
 text_at(sheet,"Новая партия начнётся только после второго нажатия подтверждения.",Rect2(45,490,910,45),19,MUTED)
 button(sheet,"Начать новую историю",Rect2(45,568,910,50),func(): confirm_restart(),true)

func confirm_restart():
 var sheet = modal("Начать заново?",830,410)
 text_at(sheet,"Текущая история будет заменена новым сохранением. Старые сделки и товары не сохранятся.",Rect2(44,127,742,107),23)
 button(sheet,"Вернуться",Rect2(44,285,347,51),func(): close_modal())
 button(sheet,"Начать новую историю",Rect2(412,285,374,51),func(): game=Economy.new(); game.start(); closed=false; dialogue=""; persist(); close_modal(); refresh(),true)

func act_and_reopen(action: Callable, reopen: Callable):
 workshop_notice = str(action.call())
 persist()
 close_modal()
 refresh()
 reopen.call()

func notice(sheet: Control, width: float, y: float):
 if not workshop_notice.is_empty():
  text_at(sheet,workshop_notice,Rect2(40,y,width-80,56),18,RED)

func scroll_area(parent: Node, rect: Rect2, content_height: float) -> Control:
 var scroll = ScrollContainer.new()
 scroll.position = rect.position
 scroll.size = rect.size
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 parent.add_child(scroll)
 var content = Control.new()
 content.custom_minimum_size = Vector2(rect.size.x-18,content_height)
 content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(content)
 return content

func open_lord():
 var sheet = modal("Грамота барона Воронца",1120,850)
 text_at(sheet,"О крепостной повинности и отпускной грамоте",Rect2(42,89,1034,35),21,RED)
 text_at(sheet,"Ты приписан к двору барона. Лавка, прилавок и право торговать даны тебе для исправного дохода хозяина. Каждую седьмую ночь управляющий приходит за оброком. Твой путь к свободе — накопить на вольную и рассчитаться по повинностям.",Rect2(43,146,1025,150),24)
 text_at(sheet,"НЕДЕЛЯ %d • ОБРОК %d МОНЕТ" % [game.week_number(),game.tribute()],Rect2(43,312,1015,41),26,INK,true)
 var state: String = "Уплачен за эту неделю" if game.paid_week>=game.week_number() else "Платёж через %d дн. (вечер дня %d)" % [game.days_to_tribute(),game.week_number()*7]
 text_at(sheet,"%s\nНедоимка: %d мон.  •  Всего отдано хозяину: %d мон." % [state,game.arrears,game.tribute_paid],Rect2(43,369,1015,89),23)
 text_at(sheet,"ЦЕНА ВОЛЬНОЙ: %d МОНЕТ" % game.freedom_price(),Rect2(43,479,1015,43),28,RED,true)
 text_at(sheet,"В сундуке: %d. До вольной: %d мон.\nДля освобождения уплатите текущий оброк и закройте недоимку. Две неоплаченные недели подряд — хозяин забирает лавку." % [game.coins,maxi(0,game.freedom_price()-game.coins)],Rect2(43,535,1015,96),21)
 var due: int = game.arrears+(game.tribute() if game.paid_week<game.week_number() else 0)
 button(sheet,"Передать оброк · %d мон." % due,Rect2(43,668,490,49),func(): act_and_reopen(func(): return game.pay_tribute(),func(): open_lord()),false,due==0 or not game.can_work())
 button(sheet,"Получить вольную · %d" % game.freedom_price(),Rect2(565,668,510,49),func():
  if game.buy_freedom():
   persist()
   close_modal()
   refresh(),true,game.coins<game.freedom_price() or game.arrears>0 or game.paid_week<game.week_number() or not game.can_work())
 notice(sheet,1120,750)

func open_improvements():
 close_modal()
 overlay=box(self,Rect2(Vector2.ZERO,layout_size))
 overlay.z_index=110;overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var work=preload("res://scripts/renovation_view.gd").new()
 work.host=self;overlay.add_child(work)

func open_workshop(station: String):
 var sheet=modal("Стол травника" if station=="alchemy" else "У кухонного очага",1540,930)
 var work=preload("res://scripts/craft_window.gd").new()
 work.host=self;work.station=station;sheet.add_child(work)

func open_garden():
 var sheet = modal("Горшки на подоконнике",1300,910)
 text_at(sheet,"Рост идёт при смене дня, если земля полита. Без воды рост приостанавливается. Урожай служит сырьём для кухни и алхимии.",Rect2(41,88,1210,64),20,MUTED)
 button(sheet,"Полить все растения",Rect2(42,157,357,42),func(): act_and_reopen(func(): return game.water_pots(),func(): open_garden()),true,not game.can_work())
 text_at(sheet,"Горшков: %d. Молоток открывает покупку новых стеллажей." % game.pots.size(),Rect2(427,163,820,37),20,MUTED)
 var content = scroll_area(sheet,Rect2(39,226,1221,582),maxf(580,ceili(float(game.pots.size())/2.0)*278))
 for i in range(game.pots.size()):
  var pot: Dictionary = game.pots[i]
  var card = paper(content,Rect2((i%2)*600,(i/2)*278,584,262))
  text_at(card,"Горшок %d" % (i+1),Rect2(20,15,540,36),24,INK,true)
  if pot.is_empty():
   for n in range(Production.CROPS.size()):
    var crop: Dictionary = Production.CROPS[n]
    var seeds: int = int(game.materials.get(crop.seed,0))
    button(card,"%s · %d дн. (семян %d)" % [crop.name,crop.days,seeds],Rect2(19+(n%2)*276,65+(n/2)*59,267,47),func(): act_and_reopen(func(): return game.plant(i,crop.id),func(): open_garden()),false,seeds<1 or not game.can_work())
  else:
   var crop: Dictionary = Production.lookup(Production.CROPS,pot.crop)
   text_at(card,"%s • Рост %d / %d" % [crop.name,pot.growth,crop.days],Rect2(20,65,540,39),24)
   text_at(card,"Урожай готов" if pot.ready else ("Земля влажная — растёт к утру" if pot.watered else "Нужен полив — иначе рост остановится"),Rect2(20,115,540,49),21,GREEN if pot.ready or pot.watered else RED)
   button(card,"Собрать %s ×%d" % [Production.MATERIALS[crop.output].name,crop["yield"]],Rect2(20,191,540,47),func(): act_and_reopen(func(): return game.harvest(i),func(): open_garden()),true,not pot.ready or not game.can_work())
 notice(sheet,1300,837)

func open_supplies():
 var sheet=modal("Карта торговых дорог",1540,930)
 var window=preload("res://scripts/supply_window.gd").new()
 window.host=self
 sheet.add_child(window)

func open_help():
 var sheet = modal("Памятка крепостному лавочнику",1160,900)
 text_at(sheet,"ПРЕДМЕТЫ ВМЕСТО МЕНЮ",Rect2(44,116,1070,37),24,RED,true)
 text_at(sheet,"Грамота с печатью — хозяин и вольная. Гербы — отношения. Книга с кубком — оценка. Книга с пером — счета. Молоток — улучшения. Ящик — сырьё и поставки. Колокольчик — конец дня.",Rect2(44,163,1070,112),22)
 text_at(sheet,"ТОРГУЙТЕ И ПРОИЗВОДИТЕ",Rect2(44,297,1070,37),24,RED,true)
 text_at(sheet,"Продавец выкладывает вещи на стойку. Покупателю перенесите товар с полки на стойку. Место захвата держится под мышью, тяжёлая сторона опускается. R и колесо помогают повернуть вещь.",Rect2(44,344,1070,108),22)
 text_at(sheet,"РАСТИТЕ И ОБУСТРАИВАЙТЕ",Rect2(44,477,1070,37),24,RED,true)
 text_at(sheet,"В горшках растут 6 культур. Полив даёт рост при смене дня; урожай — сырьё. Полки увеличивают запас, свет, ковёр и вывеска — поток гостей. Торговое место у ворот открывает дешёвые обозы и товары на перепродажу.",Rect2(44,525,1070,112),22)
 text_at(sheet,"ВАША ЦЕЛЬ — СВОБОДА",Rect2(44,662,1070,37),24,RED,true)
 text_at(sheet,"Условия повинности и получения вольной записаны в грамоте барона. Все сделки и изменения в лавке сохраняются автоматически.",Rect2(44,710,1070,133),22)

func play_coin():
 if muted:
  return
 if not is_instance_valid(sound):
  sound = AudioStreamPlayer.new()
  sound.volume_db = -22
  add_child(sound)
 var wav = AudioStreamWAV.new()
 wav.format = AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate = 22050
 var data = PackedByteArray()
 var count: int = 5000
 data.resize(count*2)
 for i in range(count):
  var t: float = float(i)/22050
  var sample: float = (sin(t*TAU*1840)+sin(t*TAU*2760)*0.4)*exp(-t*24)*0.45
  data.encode_s16(i*2,int(sample*32700))
 wav.data = data
 sound.stream = wav
 sound.play()

func _physics_process(delta: float):
 if not carried.is_empty():
  carry_motion.step(delta,get_global_transform_with_canvas().affine_inverse()*carry_point)
  carry_angle=carry_motion.angle
  update_carried_preview()

func _process(delta: float):
 time += delta
 advance_customer(delta)
 advance_speech(delta)
 advance_service(delta)
 advance_shutters(delta)
 if is_instance_valid(portrait):
  portrait.position=customer_position()
 update_debug_readouts()
 visual_settings.metrics.clear()

func _unhandled_key_input(event: InputEvent):
 if not event is InputEventKey or not event.pressed or event.echo:
  return
 match event.keycode:
  KEY_F8:
   toggle_graphics_debug()
  KEY_ESCAPE:
   if not carried.is_empty():
    finish_physical_drag(carried.source,Vector2(-10000,-10000))
   elif is_instance_valid(item_debug_panel):
    close_item_debug(false)
   elif is_instance_valid(debug_panel):
    toggle_graphics_debug()
   elif is_instance_valid(trade_log_panel):
    set_trade_log_visible(false)
   elif is_instance_valid(town_debug_panel):
    set_town_debug_visible(false)
   elif is_instance_valid(overlay):
    close_modal()
   elif is_instance_valid(guide_window):
    close_book()
   else:
    var sheet=modal("Лавка ждёт",780,480)
    button(sheet,"Вернуться к прилавку",Rect2(44,121,692,50),func(): close_modal(),true)
    button(sheet,"Начать новую историю",Rect2(44,190,692,50),func(): confirm_restart())
    button(sheet,"Главное меню",Rect2(44,260,692,50),return_to_main_menu).name="ReturnToMainMenu"
    button(sheet,"Сохранить и выйти",Rect2(44,329,692,50),func(): persist(); get_tree().quit())
  KEY_TAB:
   if is_instance_valid(guide_window):
    close_book()
   else:
    open_book()
  KEY_F5:
   persist()
   status.text = "Записано. Сохранение: %s" % ProjectSettings.globalize_path(save_path)
  KEY_I:
   focus_storage()
  KEY_F11:
   var fullscreen = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

func return_to_main_menu():
 persist()
 get_tree().set_meta("skip_startup_intro",true)
 get_tree().change_scene_to_file("res://scenes/boot.tscn")

func run_ui_check():
 # Existing fixtures exercise price/economy independently. A separate full
 # input scenario below turns physical settlement on and tests actual money.
 payment_interactions=false
 await get_tree().process_frame
 await get_tree().process_frame
 if "--craft-render-only" in OS.get_cmdline_user_args():
  await check_manual_craft_render()
  print("MANUAL_CRAFT_RENDER_CHECK_OK")
  get_tree().quit()
  return
 if "--craft-only" in OS.get_cmdline_user_args():
  await check_manual_craft_ui()
  print("MANUAL_CRAFT_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--renovation-only" in OS.get_cmdline_user_args():
  await check_renovation_ui()
  print("RENOVATION_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--supplies-only" in OS.get_cmdline_user_args():
  await check_supply_map_ui()
  print("SUPPLY_MAP_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--town-only" in OS.get_cmdline_user_args():
  await check_town_ui()
  print("TOWN_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--haggle-only" in OS.get_cmdline_user_args():
  await check_haggle_ui()
  print("HAGGLE_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--cash-only" in OS.get_cmdline_user_args():
  await check_cash_ui()
  print("CASH_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--item-size-only" in OS.get_cmdline_user_args():
  await check_item_size_debug()
  print("ITEM_SIZE_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--repeat-drag-only" in OS.get_cmdline_user_args():
  await check_repeated_drag()
  print("REPEAT_DRAG_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--alcove-only" in OS.get_cmdline_user_args():
  await check_alcove_storage()
  print("ALCOVE_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--day-flow-only" in OS.get_cmdline_user_args():
  await check_day_flow()
  print("DAY_FLOW_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--citizens-only" in OS.get_cmdline_user_args():
  await check_personal_relations_ui()
  print("CITIZENS_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--trade-log-only" in OS.get_cmdline_user_args():
  await check_trade_log_ui()
  print("TRADE_LOG_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--authenticity-only" in OS.get_cmdline_user_args():
  await check_authenticity_ui()
  print("AUTHENTICITY_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--feedback-only" in OS.get_cmdline_user_args():
  await check_trade_feedback_ui()
  print("TRADE_FEEDBACK_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--guide-only" in OS.get_cmdline_user_args():
  await check_guide_variants()
  print("GUIDE_UI_CHECK_OK")
  get_tree().quit()
  return
 if "--physics-only" in OS.get_cmdline_user_args():
  await check_physical_storage()
  print("PHYSICS_UI_CHECK_OK")
  get_tree().quit()
  return
 check_native_display()
 await snapshot("shop-screen")
 await check_shop_detail()
 await check_book_density()
 await check_window_frame()
 await check_all_inspection_views()
 await check_graphics_debug()
 await check_item_size_debug()
 await check_physical_storage()
 await check_alcove_storage()
 await check_repeated_drag()
 await check_buyer_requests()
 await check_guide_variants()
 await check_customer_motion()
 await check_farewell_speech()
 await check_day_flow()
 await check_personal_relations_ui()
 await check_trade_log_ui()
 await check_authenticity_ui()
 await check_trade_feedback_ui()
 await check_haggle_ui()
 await check_cash_ui()
 await check_supply_map_ui()
 await check_manual_craft_ui()
 await check_renovation_ui()
 await check_speech_and_calendar()
 close_modal()
 close_book()
 selected_trade_uid=""
 refresh()
 for index in [0,1,2,3,4,5,6,7,8,9]:
  var target: Button=stage.get_node("WorldObject%d" % index)
  await ui_click(target.get_global_transform_with_canvas()*(target.size*.5))
  if index==9:
   var deadline=Time.get_ticks_msec()+5000
   while not is_instance_valid(overlay) and Time.get_ticks_msec()<deadline:
    await get_tree().process_frame
  assert(is_instance_valid(guide_window) if index==0 else is_instance_valid(overlay),"World object did not open its window: "+str(index))
  if index==0:
   close_book()
  else:
   close_modal()
 print("WORLD_OBJECT_CLICKS_OK: 10")
 print("UI_CHECK_OK")
 get_tree().quit()

func snapshot(filename: String):
 await get_tree().process_frame
 await get_tree().process_frame
 if DisplayServer.get_name()!="headless":
  save_test_frame(filename)

func save_test_frame(filename: String):
 # Exported packages are read-only. Release QA writes only its own snapshots
 # in a separate user directory and never changes a player's save.
 var directory = "res://tests" if OS.has_feature("editor") else "user://render-check"
 DirAccess.make_dir_recursive_absolute(directory)
 var result = get_viewport().get_texture().get_image().save_png("%s/%s.png" % [directory,filename])
 assert(result==OK,"Could not save the render verification screenshot")
 check_label_layout(self,filename)

func check_label_layout(node: Node,screen: String):
 if node is Label and node.clip_text and node.get_visible_line_count()<node.get_line_count():
  print("TEXT_CLIPPED [%s] size=%s height=%s lines=%s/%s: %s" % [screen,node.size,node.get_line_height(),node.get_visible_line_count(),node.get_line_count(),node.text.replace("\n"," / ")])
 for child in node.get_children():
  check_label_layout(child,screen)

func check_window_frame():
 if DisplayServer.get_name()=="headless":
  return
 var saved_visitor: Dictionary = game.visitor.duplicate(true)
 # Tall counter piles legitimately overlap the sill. Isolate the portrait
 # for this check of the customer's clipping, without hiding it in gameplay.
 counter_place.hide()
 game.visitor = {}
 refresh()
 await snapshot("window-empty-screen")
 var empty = get_viewport().get_texture().get_image()
 # The central counter now intentionally changes when visitor goods arrive.
 # Compare the fixed right sill, outside the goods grid, instead.
 var band = Rect2i(get_global_transform_with_canvas()*world_rect(Rect2(885,488,246,34)))
 var expected = empty.get_region(band).get_data()
 var sill_start=(get_global_transform_with_canvas()*(visitor_window().position+Vector2(visitor_position().x,visitor_window().size.y))).ceil()
 var lower_sill=Rect2i(sill_start,Vector2(256,4)*scale)
 var expected_lower=empty.get_region(lower_sill).get_data()
 for person in range(game.people().size()):
  game.visitor = saved_visitor.duplicate(true)
  game.visitor.person = person
  refresh()
  await get_tree().process_frame
  await get_tree().process_frame
  assert(portrait.source_texture.region.size==Vector2(512,512),"Every customer must use the original detailed portrait, not the 128px bake")
  assert(portrait.resample_filter==Image.INTERPOLATE_LANCZOS,"Full detail must use high-quality downsampling rather than enlarged pixel blocks")
  var actual = get_viewport().get_texture().get_image().get_region(band).get_data()
  assert(actual==expected,"Visitor %d changes the wooden window frame" % person)
  assert(get_viewport().get_texture().get_image().get_region(lower_sill).get_data()==expected_lower,"Visitor %d protrudes below the window opening" % person)
  if person==4:
   await snapshot("window-visitor-screen")
 game.visitor = saved_visitor
 counter_place.show()
 refresh()
 await get_tree().process_frame
 print("WINDOW_FRAME_PIXELS_OK: empty + %d individual visitors" % game.people().size())

func check_graphics_debug():
 var before=visual_settings.overrides.duplicate(true)
 var before_bounds=visual_settings.show_physics_bounds
 selected_trade_uid=game.visitor.item.uid
 refresh()
 await get_tree().process_frame
 toggle_graphics_debug()
 await snapshot("graphics-debug-screen")
 var bounds_toggle=debug_panel.get_node("PhysicsBoundsToggle")
 assert(not bounds_toggle.button_pressed,"Physical debug bounds must default off")
 await ui_click(bounds_toggle.get_global_rect().get_center())
 await get_tree().process_frame
 assert(visual_settings.show_physics_bounds and shelf_place.bounds_overlay.visible and counter_place.bounds_overlay.visible,"The F8 checkbox must show both physics places immediately")
 await snapshot("physics-bounds-debug-screen")
 toggle_graphics_debug()
 await snapshot("physics-bounds-screen")
 assert(shelf_place.bounds_overlay.visible and counter_place.bounds_overlay.visible,"Debug drawing must remain visible after closing F8")
 var rendered=get_viewport().get_texture().get_image()
 var area=counter_place.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,counter_place.size)
 var cyan_pixels=0
 for y in range(int(area.position.y),int(area.position.y)+8):
  for x in range(int(area.end.x)-25,int(area.end.x)-8):
   var sample=rendered.get_pixel(x,y)
   if sample.r<.4 and sample.g>.6 and sample.b>.7:
    cyan_pixels+=1
 assert(cyan_pixels>8,"Physics walls must actually render in the exported game, rather than only setting an editor hint")
 toggle_graphics_debug()
 bounds_toggle=debug_panel.get_node("PhysicsBoundsToggle")
 assert(bounds_toggle.button_pressed,"Reopening F8 must reflect the current debug setting")
 await ui_click(bounds_toggle.get_global_rect().get_center())
 await get_tree().process_frame
 assert(not shelf_place.bounds_overlay.visible and not counter_place.bounds_overlay.visible,"Unchecking F8 must remove all physics overlays")
 var grid=counter_place
 var grid_size=grid.size
 var item_size=stage.find_child("InspectionItem",true,false).size
 for group in VisualSettings.GROUPS:
  var old=visual_settings.pitch(group,int(get_viewport().get_meta("art_pixel_pitch",2)))
  for pitch in [1,8,3 if old!=3 else 2]:
   debug_readouts[group].slider.value=pitch
   await get_tree().process_frame
   await get_tree().process_frame
   check_density_nodes(self)
   assert(grid.size==grid_size and stage.find_child("InspectionItem",true,false).size==item_size,"Pixel controls must not resize objects or cells")
   var background=stage.get_node("ShopBackground").art
   assert((background.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,background.size)).encloses(get_viewport_rect()),"Pixel settings must not reintroduce screen-edge strips")
 toggle_graphics_debug()
 visual_settings.overrides=before
 visual_settings.show_physics_bounds=before_bounds
 visual_settings.metrics.clear()
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 print("GRAPHICS_DEBUG_OK: 6 live sliders, F8 collision checkbox, actual drawing on/off and retained geometry")

func verify_item_debug(condition: bool,message: String):
 if not condition:
  push_error(message)
  get_tree().quit(1)
  assert(condition,message)

func check_item_size_debug():
 var before_sizes=ItemSizes.overrides.duplicate(true)
 var before_coins=game.coins
 var before_served=game.served
 var before_rng=game.rng.state
 var before_stock=game.stock.map(func(item): return str(item.uid))
 var clipboard_check="--no-clipboard-check" not in OS.get_cmdline_user_args()
 var clipboard=DisplayServer.clipboard_get() if clipboard_check else ""
 if is_instance_valid(debug_panel):
  toggle_graphics_debug()
 toggle_graphics_debug()
 var entry=debug_panel.get_node("OpenItemSizeDebug")
 await ui_click(entry.get_global_transform_with_canvas()*(entry.size*.5))
 var panel=item_debug_panel
 verify_item_debug(is_instance_valid(panel) and not is_instance_valid(debug_panel),"F8 must open an interactive item catalogue")
 verify_item_debug(panel.choices.size()==28,"All 28 goods must be available in the catalogue")
 var axe_button=panel.choices.axe
 await ui_click(axe_button.get_global_transform_with_canvas()*(axe_button.size*.5))
 var uid: String=panel.selected_uid
 verify_item_debug(debug_item(uid)!=null and counter_place.bodies.has(uid),"Choosing a catalogue icon must put a real item on the counter")
 var original_area=counter_place.bodies[uid].geometry.area
 panel.number.value=112.3
 await get_tree().process_frame
 var body=counter_place.bodies[uid]
 verify_item_debug(is_equal_approx(maxf(body.geometry.size.x,body.geometry.size.y),112.3) and is_equal_approx(body.geometry.area/original_area,pow(112.3/ItemSizes.default_length("axe"),2)),"The numeric size must resize both the picture and physical body immediately")
 for stock in game.stock:
  if stock.id=="axe":
   var data=shelf_place.bodies[stock.uid].geometry
   verify_item_debug(is_equal_approx(maxf(data.size.x,data.size.y),112.3),"All real instances of the same item must share its selected size")
 panel.slider.value=96.5
 verify_item_debug(is_equal_approx(ItemSizes.length_for("axe"),96.5) and is_equal_approx(panel.number.value,96.5),"Slider and exact numeric input must stay synchronized")
 panel.variant.select(panel.variant.get_item_index(7))
 panel.variant.item_selected.emit(panel.variant.selected)
 panel.fake.button_pressed=true
 panel.royal.button_pressed=true
 var sample=debug_item(uid)
 verify_item_debug(sample.defects==7 and sample.fake and sample.royal,"Defects, counterfeit and crown controls must change the actual sample")
 await get_tree().create_timer(.4).timeout
 await snapshot("item-size-editor-screen")
 panel.choose("axe")
 verify_item_debug(debug_goods.size()==2 and counter_place.bodies.has(uid),"More than one sample must be allowed for side-by-side size comparison")
 if clipboard_check: panel.copy_sizes()
 else: print("CLIPBOARD_CHECK_SKIPPED: this noninteractive Windows session has no clipboard; checking the same complete export report directly")
 var copied=JSON.parse_string(DisplayServer.clipboard_get() if clipboard_check else ItemSizes.report())
 verify_item_debug(copied is Dictionary and copied.items.size()==28,"The copy action must produce a complete size table")
 var axe_entry=copied.items.filter(func(value): return value.id=="axe")[0]
 verify_item_debug(is_equal_approx(float(axe_entry.longest_side),96.5),"Copied values must exactly identify each selected size")
 var path="user://item-size-debug-save-check.json"
 var saved=game.save_to(path)
 verify_item_debug(saved,"The save-isolation fixture must write")
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 verify_item_debug(data.stock.size()==before_stock.size() and data.stock.all(func(item): return not str(item.uid).begins_with("debug-")),"Debug goods must never enter the player's saved inventory")
 DirAccess.remove_absolute(path)
 for definition in Catalog.all_items():
  panel.clear_samples()
  panel.choose(definition.id)
  verify_item_debug(debug_item(panel.selected_uid).id==definition.id and counter_place.bodies.has(panel.selected_uid),"Every catalogue item must spawn with its own actual artwork")
 var last_uid: String=panel.selected_uid
 toggle_graphics_debug()
 verify_item_debug(not is_instance_valid(item_debug_panel) and counter_place.bodies.has(last_uid),"Closing F8 must leave test goods available on the counter")
 counter_item_clicked(last_uid)
 verify_item_debug(is_instance_valid(item_debug_panel) and item_debug_panel.selected_uid==last_uid,"Clicking a sample must reopen its own size editor")
 item_debug_panel.clear_samples()
 verify_item_debug(debug_goods.is_empty() and not counter_place.bodies.has(last_uid),"Clear samples must remove only debug goods")
 close_item_debug(true)
 verify_item_debug(is_instance_valid(debug_panel),"The catalogue must have a route back to graphics settings")
 toggle_graphics_debug()
 verify_item_debug(game.coins==before_coins and game.served==before_served and game.rng.state==before_rng and game.stock.map(func(item): return str(item.uid))==before_stock,"Debugging sizes must preserve money, visits, random state and real possessions")
 ItemSizes.overrides=before_sizes
 preload("res://scripts/physical_items.gd").cache.clear()
 synchronize_debug_goods()
 if clipboard_check: DisplayServer.clipboard_set(clipboard)
 print("ITEM_SIZE_DEBUG_OK: F8 catalogue, all28 physical spawns, numeric/slider scale, collisions,32 variants, comparison, persistent values/report, isolated saves and cleanup")

func check_guide_variants():
 open_book()
 var book=guide_window
 assert(book.page==0,"Newly opened book must begin with the common rules")
 await snapshot("guide-common-screen")
 assert_guide_text_fits(book)
 assert(book.find_children("Register_*","Button",true,false).is_empty(),"Register belongs after the common leaves")
 book.go_to(1)
 await get_tree().process_frame
 var tiles=book.find_children("Register_*","Button",true,false)
 assert(tiles.size()==28,"The illustrated register must link every good")
 await snapshot("guide-register-screen")
 assert_guide_text_fits(book)
 for index in range(Catalog.all_items().size()):
  var id: String=Catalog.all_items()[index].id
  await ui_click(book.find_child("Register_"+id,true,false).get_global_rect().get_center())
  assert(book.page==index+2,"Every register illustration must link its own good: "+id)
  book.go_to(1)
  await get_tree().process_frame
 for page in range(Catalog.all_items().size()):
  var entry: Dictionary=Catalog.all_items()[page]
  for fake in [false,true]:
   for royal in [false,true]:
    var masks=Catalog.guide_variants(entry.id,fake,royal)
    assert(masks[0]==0 and masks[-1]==7,"Guide must start pristine and end with maximum damage")
    var previous_value=10000
    for mask in masks:
     var example={"id":entry.id,"condition":Catalog.condition_for(mask),"defects":mask,"fake":fake,"royal":royal,"stolen":false}
     var breakdown=Catalog.price_breakdown(example)
     assert(breakdown.value<=previous_value,"Guide prices must descend")
     assert(is_equal_approx(breakdown.raw,breakdown.material_base-breakdown.losses[0]-breakdown.losses[1]-breakdown.losses[2]+breakdown.royal_bonus),"Annotations must explain the actual economic price")
     previous_value=breakdown.value
  book.page=page+2
  book.mask=7
  book.fake=false
  book.royal=false
  book.render_page()
  await get_tree().process_frame
  await get_tree().process_frame
  var annotation=book.find_child("DefectAnnotations",true,false)
  check_label_layout(book,"guide-"+entry.id)
  assert(annotation.notes.size()==3,"Only the three unique defects are annotated on item leaves")
  assert(annotation.target.pixel_layer.source_texture.region.position.x==7*192,"Guide art and explained defects must match")
  assert(book.find_children("Variant_*","Button",true,false).size()==8,"Every good must offer eight illustrated examples")
  if entry.id in ["dagger","book","bread","crossbow"]:
   await snapshot("guide-%s-defects-screen" % entry.id)
  if entry.id=="crossbow":
   book.mask=0
   book.render_page()
   await snapshot("guide-crossbow-pristine-screen")
   book.mask=7
  book.fake=true
  book.royal=true
  book.render_page()
  await get_tree().process_frame
  await get_tree().process_frame
  check_label_layout(book,"guide-full-"+entry.id)
  assert_guide_text_fits(book)
 book.page=3
 book.mask=0
 book.fake=false
 book.royal=false
 book.render_page()
 await snapshot("guide-pristine-screen")
 await ui_click(book.find_child("Variant_2",true,false).get_global_rect().get_center())
 assert(book.mask==2,"Clicking a drawing must show that exact defect state")
 await snapshot("guide-minor-screen")
 await ui_click(book.find_child("ToggleAuthenticity",true,false).get_global_rect().get_center())
 await ui_click(book.find_child("ToggleMark",true,false).get_global_rect().get_center())
 assert(book.fake and book.royal,"Examples must include counterfeit and noble work")
 book.mask=7
 book.render_page()
 await snapshot("guide-counterfeit-screen")
 await ui_click(book.find_child("RegisterBookmark",true,false).get_global_rect().get_center())
 assert(book.page==1,"A physical bookmark must return to the register")
 await ui_click(book.find_child("Register_scales",true,false).get_global_rect().get_center())
 assert(book.page==9 and book.mask==0 and not book.fake and not book.royal,"Register links must open the chosen good, pristine first")
 await check_floating_book(book)
 close_book()
 open_book()
 assert(guide_window.page==0,"Reopening must return to common notes")
 close_book()
 await check_book_motion()
 print("GUIDE_VARIANTS_OK: common rules once, 28 clickable goods, eight descending examples, exact annotations and prices")

func check_floating_book(book: Control):
 var before_visitor=game.visitor.duplicate(true)
 var before_stock=game.stock.duplicate(true)
 var before_selected=selected_trade_uid
 assert(book.get_parent()==self and not is_instance_valid(overlay),"The handbook must be a nonmodal window without a shade")
 assert(book.size.x<layout_size.x*.68 and book.size.y<layout_size.y*.85,"The handbook must leave the shop and inspection visible")
 var ring=game.clean_item("ring")
 game.visitor={"type":"seller","person":0,"offers":[{"item":ring,"offer":78,"limit":50,"patience":3,"turns":0}]}
 game.layout_offers()
 game.select_offer(ring.uid)
 selected_trade_uid=ring.uid
 refresh()
 await get_tree().process_frame
 assert(not book.get_global_rect().intersects(stage.get_node("InspectionPanel").get_global_rect()),"The default book position must not cover the inspection")
 var amount=price_picker.value
 await ui_click(price_picker.step_buttons[4].get_global_rect().get_center())
 assert(price_picker.value==amount+1 and guide_window==book,"Bargaining must remain clickable while reading")
 var handle=book.get_node("BookDragHandle")
 var start=handle.get_global_rect().get_center()
 var original=book.position
 var motion=InputEventMouseMotion.new()
 motion.position=start
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 var press=InputEventMouseButton.new()
 press.button_index=MOUSE_BUTTON_LEFT
 press.pressed=true
 press.button_mask=MOUSE_BUTTON_MASK_LEFT
 press.position=start
 get_viewport().push_input(press,true)
 await get_tree().process_frame
 var move=InputEventMouseMotion.new()
 move.position=start+Vector2(60,35)*scale
 move.relative=Vector2(60,35)*scale
 move.button_mask=MOUSE_BUTTON_MASK_LEFT
 get_viewport().push_input(move,true)
 await get_tree().process_frame
 var release=InputEventMouseButton.new()
 release.button_index=MOUSE_BUTTON_LEFT
 release.position=move.position
 get_viewport().push_input(release,true)
 await get_tree().process_frame
 assert((book.position-original).is_equal_approx(Vector2(60,35)) and Rect2(Vector2.ZERO,layout_size).encloses(Rect2(book.position,book.size)),"Dragging the binding must move the book and keep it on screen")
 assert(selected_trade_uid==ring.uid,"Dragging the book must not change the inspected item")
 book.go_to(6)
 await snapshot("guide-ring-side-by-side-screen")
 game.stock=[ring]
 open_stock(ring.uid)
 var sheet=overlay.get_meta("sheet")
 assert(overlay.get_meta("floating",false) and overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE and overlay.get_child(0).color.a==0,"Owned-item inspection must also leave the handbook and shop interactive")
 assert(not sheet.get_global_rect().intersects(book.get_global_rect()),"Owned-item inspection and the book must fit side by side")
 book.go_to(1)
 await ui_click(book.find_child("Register_ring",true,false).get_global_rect().get_center())
 assert(book.page==6 and overlay.get_meta("sheet")==sheet,"Page controls must work while examining an owned item")
 await snapshot("guide-owned-ring-side-by-side-screen")
 close_modal()
 game.visitor=before_visitor
 game.stock=before_stock
 selected_trade_uid=before_selected
 refresh()
 await get_tree().process_frame
 print("FLOATING_BOOK_OK: compact native text, real dragging, live bargaining and owned/trade inspection side by side")

func check_book_motion():
 book_animations=true
 open_book()
 var book=guide_window
 assert(book.busy and book.motion_name=="open","The cover must open with an animation")
 await get_tree().create_timer(.20).timeout
 assert(book.reveal.size.x>book.size.x*.49 and book.reveal.size.x<book.size.x,"Opening must visibly unfold the binding")
 await snapshot("guide-opening-screen")
 while book.busy:
  await get_tree().process_frame
 await ui_click(book.find_child("OpenRegister",true,false).get_global_rect().get_center())
 await get_tree().create_timer(.20).timeout
 assert(book.busy and book.motion_name=="turn" and is_instance_valid(book.active_motion),"Navigation must animate a turning leaf")
 await snapshot("guide-turning-screen")
 book.go_to(4)
 assert(book.page==1,"Rapid navigation during a turn must not skip or stack leaves")
 while book.busy:
  await get_tree().process_frame
 await ui_click(book.find_child("Register_dagger",true,false).get_global_rect().get_center())
 while book.busy:
  await get_tree().process_frame
 assert(book.page==3,"Animated register links must open the selected good")
 await ui_click(book.find_child("RegisterBookmark",true,false).get_global_rect().get_center())
 while book.busy:
  await get_tree().process_frame
 assert(book.page==1,"Backward turns must also reach the register")
 close_book()
 assert(is_instance_valid(guide_window) and book.busy and book.motion_name=="close","Closing must finish the cover before removing the modal")
 await get_tree().create_timer(.18).timeout
 await snapshot("guide-closing-screen")
 while is_instance_valid(guide_window):
  await get_tree().process_frame
 open_book()
 close_book()
 while is_instance_valid(guide_window):
  await get_tree().process_frame
 book_animations=false
 print("BOOK_MOTION_OK: opening, forward/backward leaf turns, close, rapid-input guard and queued close")

func assert_guide_text_fits(node: Node):
 if node is Label:
  assert(not node.clip_text or node.get_visible_line_count()==node.get_line_count(),"Book text must fit: "+node.text)
 for child in node.get_children():
  assert_guide_text_fits(child)

func check_customer_motion():
 var before=game.visitor.duplicate(true)
 var old_dialogue=dialogue
 var old_served=game.served
 selected_trade_uid=""
 customer_animations=true
 customer_target_key=""
 customer_person=-1
 customer_phase=""
 game.visitor=before.duplicate(true)
 game.visitor.person=0
 game.visitor.type="seller"
 dialogue=""
 refresh()
 assert(customer_phase=="arriving" and portrait.position.x<0,"A customer must enter from the left")
 assert(counter_place.bodies.is_empty(),"Goods must wait until the customer arrives")
 await get_tree().create_timer(0.22).timeout
 assert(portrait.position.x> -272 and portrait.position.x<visitor_position().x,"Arrival must visibly travel toward the window centre")
 await snapshot("customer-arriving-screen")
 await get_tree().create_timer(0.70).timeout
 assert(customer_ready() and not counter_place.bodies.is_empty(),"Trading must become available after arrival")
 refresh()
 assert(customer_phase=="present" and customer_person==0,"Refreshing a deal must not replay the customer's arrival")
 assert(game.visitor_words().contains(game.say("seller_intro",{},"arrival")),"A seller must speak their selling introduction rather than the buying one")
 var prior_person=customer_person
 game.visitor={}
 dialogue="Счастливо оставаться."
 refresh()
 assert(customer_phase=="leaving" and customer_person==prior_person,"Keep the departing customer visible")
 await get_tree().create_timer(0.30).timeout
 assert(portrait.position.x>visitor_position().x,"A departing customer must travel right")
 await snapshot("customer-leaving-screen")
 game.visitor=before.duplicate(true)
 game.visitor.person=1
 game.visitor.type="buyer"
 game.served+=1
 dialogue=""
 refresh()
 assert(customer_phase=="leaving" and customer_person==prior_person,"The next customer must wait for the previous one to leave")
 await get_tree().create_timer(0.43).timeout
 assert(customer_phase=="arriving" and customer_person==1,"The next customer must enter only after departure")
 await get_tree().create_timer(0.90).timeout
 var request_words=preload("res://scripts/spoken_items.gd").words(game.visitor.get("requests",[]))
 assert(customer_ready() and (game.visitor_words().contains(request_words.wants) or game.visitor_words().contains(request_words.goods)),"A buyer must name their requested goods in the correct spoken case")
 assert(counter_place.entries().is_empty(),"A buyer must never create phantom goods on the counter")
 await snapshot("buyer-dialogue-screen")
 customer_animations=false
 game.visitor=before
 game.served=old_served
 dialogue=old_dialogue
 refresh()
 await get_tree().process_frame
 print("CUSTOMER_MOTION_OK: left arrival, right departure, queued successor, trade gating and spoken intent")

func check_farewell_speech():
 var before_game=game
 var before_dialogue=dialogue
 var before_selected=selected_trade_uid
 var before_customer_animations=customer_animations
 var before_speech_animations=speech_animations
 for kind in ["seller","buyer"]:
  for last_customer in [false,true]:
   game=Economy.new(12345)
   game.start(true)
   game.served=game.capacity-1 if last_customer else 0
   game.stock=[]
   var item=game.clean_item("axe")
   if kind=="seller":
    game.visitor={"type":"seller","person":2,"offers":[{"item":item,"offer":40,"limit":20,"patience":3,"turns":0}]}
    game.layout_offers()
    game.select_offer(item.uid)
   else:
    game.stock=[item]
    game.visitor={"type":"buyer","person":4,"requests":[game.buyer_request(item.id,1,4)]}
    game.select_buyer_stock(item.uid)
    if game.visitor.get("presentation_pending",false): game.present_item(not game.visitor.item.fake)
   customer_animations=false
   speech_animations=true
   dialogue=""
   selected_trade_uid=""
   refresh()
   var heading=stage.get_node("DialoguePaper/DialogueHeading").text
   customer_animations=true
   var result=game.negotiate(int(game.visitor.offer))
   assert(result.ok and game.visitor.is_empty(),"The farewell fixture must complete a real final-item trade")
   dialogue=result.text
   refresh()
   assert(customer_phase=="leaving","A completed trade must start the customer's departure")
   assert(stage.get_node("DialoguePaper/DialogueHeading").text==heading,"The departing customer must keep their name")
   var farewell_key=speech_key
   var farewell_text=speech_text
   advance_speech(.15)
   var shown=speech_revealed
   advance_customer(CUSTOMER_EXIT_SECONDS+.01)
   await get_tree().process_frame
   await get_tree().process_frame
   assert(customer_person==-1 and customer_phase=="","The farewell must be checked after the portrait has gone")
   if last_customer:
    assert(stage.get_node("DialoguePaper/DialogueHeading").text=="Лавочник" and speech_text.contains(game.evening_words()),"Only after the last guest leaves must their farewell turn into the shopkeeper's evening thought")
   else:
    assert(stage.get_node("DialoguePaper/DialogueHeading").text==heading,"An ordinary departure must retain the customer's name until the next visit")
    assert(speech_key==farewell_key and speech_text==farewell_text and speech_revealed>=shown,"Finishing an ordinary departure must not restart the farewell")
   var stable_key=speech_key
   finish_speech()
   refresh()
   await get_tree().process_frame
   await get_tree().process_frame
   assert(speech_key==stable_key and speech_label.visible_characters==-1,"A completed farewell or evening thought must remain complete after another refresh")
   if kind=="seller" and not last_customer:
    await snapshot("farewell-name-screen")
   if not last_customer:
    game.next_visitor()
    game.visitor.person=2 if kind=="seller" else 4
    customer_animations=false
    dialogue=""
    refresh()
    assert(speech_key!=farewell_key and speech_revealed==0,"A new visit by the same person must still start a new utterance")
 game=before_game
 dialogue=before_dialogue
 selected_trade_uid=before_selected
 customer_animations=before_customer_animations
 speech_animations=before_speech_animations
 refresh()
 await get_tree().process_frame
 print("FAREWELL_SPEECH_OK: buyer/seller, stable ordinary farewells, final evening thought, no duplicate typing, fresh next visit")

func check_trade_feedback_ui():
 var before=game
 var old_dialogue=dialogue
 close_modal()
 close_book()
 game=auth_ui_fixture(42,false,false)
 var item=game.stock[0]
 item.location="counter"
 selected_trade_uid=""
 dialogue=""
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 game.select_buyer_stock(item.uid)
 game.present_item(true)
 var result=game.negotiate(game.visitor.offer)
 verify_item_debug(result.ok,"Feedback fixture must perform a real sale")
 dialogue=result.text
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 verify_item_debug(trade_feedback.particles.size()==2,"A real sale must create separate coin and relationship deltas")
 for entry in trade_feedback.particles:
  verify_item_debug(entry.value>0 and entry.label.get_theme_color("font_color").g>entry.label.get_theme_color("font_color").r,"Both positive deltas must be green")
 var first=trade_feedback.particles[0].label
 var position=first.position
 await get_tree().create_timer(.45).timeout
 verify_item_debug(first.position.y<position.y,"Feedback numbers must visibly float upwards")
 await snapshot("trade-feedback-positive-screen")
 await get_tree().create_timer(2.0).timeout
 verify_item_debug(trade_feedback.particles.is_empty(),"Feedback must fade away and release its labels after a few seconds")
 var chosen=1
 for candidate in range(1,50):
  var probe=auth_ui_fixture(candidate,true,false)
  if probe.accuse_counterfeit().outcome=="false_rejected":
   chosen=candidate
   break
 game=auth_ui_fixture(chosen,true,false)
 selected_trade_uid=game.visitor.item.uid
 dialogue=game.selected_offer_words()
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 verify_item_debug(trade_feedback.particles.is_empty(),"Changing/loading a model must not replay its saved diagnostic history")
 result=game.accuse_counterfeit()
 dialogue=result.text
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 verify_item_debug(trade_feedback.particles.size()==1 and trade_feedback.particles[0].value<0,"A false accusation must visibly report the actual negative relationship change")
 result=game.negotiate(game.visitor.offer)
 dialogue=result.text
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 var red_coin=false
 var red_relation=false
 for entry in trade_feedback.particles:
  if entry.value<0:
   var colour=entry.label.get_theme_color("font_color")
   verify_item_debug(colour.r>colour.g,"Negative feedback must be red")
   if entry.money: red_coin=true
   else: red_relation=true
 verify_item_debug(red_coin and red_relation,"A purchase after a false accusation must expose spent coins and lost standing separately")
 await snapshot("trade-feedback-negative-screen")
 game=before
 dialogue=old_dialogue
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 print("TRADE_FEEDBACK_UI_OK: actual sale/purchase money, positive and negative standing, correct colours, upward motion, timed fade, separate labels and no saved-history replay")

func auth_ui_fixture(seed_value: int,seller: bool,fake: bool) -> RefCounted:
 var state=Economy.new(seed_value)
 state.start(true)
 state.coins=1000
 var item=state.clean_item("relic" if seller else "ring")
 item.fake=fake
 item.location="counter" if seller else "shelf"
 if seller:
  var context=preload("res://scripts/bargaining.gd").visit(state.rng,"ulyana",true)
  var quote=preload("res://scripts/bargaining.gd").roll(state.rng,"ulyana","Реликвии",true,context)
  state.visitor={"type":"seller","person":16,"bargaining_visit":context,"offers":[{"item":item,"offer":117,"initial_offer":117,"limit":89,"limit_base":89,"bargaining":quote,"patience":3,"turns":0}]}
  state.select_offer(item.uid)
 else:
  state.stock=[item]
  state.visitor={"type":"buyer","person":3,"requests":[],"bargaining_visit":{"budget":1000,"spent":0,"urgent":false,"urgency_points":0.0}}
  state.visitor.requests=[state.buyer_request(item.id,1,3)]
 state.rng.seed=seed_value
 return state

func check_authenticity_ui():
 var before=game
 var before_dialogue=dialogue
 var before_closed=closed
 var before_log=visual_settings.show_trade_log
 close_modal()
 close_book()
 set_trade_log_visible(false)
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 closed=false
 var seller_seed=1
 for candidate in range(1,100):
  var probe=auth_ui_fixture(candidate,true,true)
  if probe.accuse_counterfeit().outcome=="exposed":
   seller_seed=candidate
   break
 game=auth_ui_fixture(seller_seed,true,true)
 selected_trade_uid=game.visitor.item.uid
 dialogue=game.selected_offer_words()
 refresh()
 await get_tree().process_frame
 var accuse=stage.find_child("AccuseCounterfeit",true,false)
 verify_item_debug(accuse!=null,"Every incoming item must offer the same counterfeit accusation button")
 await ui_click(accuse.get_global_transform_with_canvas()*(accuse.size*.5))
 verify_item_debug(game.visitor.accusation.outcome=="exposed" and game.visitor.offer<game.price(game.visitor.item) and game.personal_relation(16)==0,"The real accusation button must reprice a concealed fake below its real value without penalising the player")
 set_trade_log_visible(true)
 trade_log_panel.position=Vector2(18,165)
 await snapshot("counterfeit-seller-exposed-screen")
 var state=game.rng.state
 accuse=stage.find_child("AccuseCounterfeit",true,false)
 await ui_click(accuse.get_global_transform_with_canvas()*(accuse.size*.5))
 verify_item_debug(game.rng.state==state,"Repeated accusation clicks must not reroll the outcome")
 set_trade_log_visible(false)
 var detection_seed=1
 for candidate in range(1,100):
  var probe=auth_ui_fixture(candidate,false,true)
  var item=probe.stock[0]
  item.sell_as_original=true
  probe.select_buyer_stock(item.uid)
  if probe.visitor.presentation.detected:
   detection_seed=candidate
   break
 game=auth_ui_fixture(detection_seed,false,true)
 selected_trade_uid=""
 dialogue=""
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 var item=game.stock[0]
 open_stock(item.uid)
 await get_tree().process_frame
 var toggle=overlay.find_child("SellAsOriginalToggle",true,false)
 verify_item_debug(toggle!=null and not toggle.button_pressed and overlay.find_child("CounterfeitOwnedTag",true,false)!=null,"An owned copy must show its label and unchecked resale option on the inspection cloth")
 var tip=toggle._make_custom_tooltip("")
 var risk=tip.find_child("RiskLine",true,false)
 verify_item_debug(risk!=null and risk.text=="Клиент может заподозрить обман" and risk.get_theme_color("font_color").r>risk.get_theme_color("font_color").g,"The custom tooltip must include the exact risk warning in red")
 tip.free()
 var hover=InputEventMouseMotion.new()
 hover.position=toggle.get_global_transform_with_canvas()*(toggle.size*.5)
 get_viewport().push_input(hover,true)
 await get_tree().create_timer(.7).timeout
 await snapshot("counterfeit-owned-option-screen")
 await ui_click(toggle.get_global_transform_with_canvas()*(toggle.size*.5))
 verify_item_debug(item.sell_as_original,"The inspection checkbox must update the actual individual item")
 close_modal()
 await get_tree().process_frame
 var genuine=game.price(preload("res://scripts/authenticity.gd").valued_item(item,true))
 await ui_move_physical(shelf_place,item.uid,counter_place,Vector2(counter_place.size.x*.55,counter_place.size.y*.45))
 verify_item_debug(not game.visitor.presentation_pending and stage.find_child("ClaimOriginal",true,false)==null and stage.find_child("ClaimCopy",true,false)==null and stage.find_child("PricePicker",true,false)!=null,"Putting a configured item on the counter must open the price directly, with no authenticity choice buttons")
 verify_item_debug(game.visitor.presentation.detected and is_equal_approx(game.personal_relation(3),-.05*genuine),"A copy marked as genuine must automatically use the existing recognition chance and five-percent loss")
 set_trade_log_visible(true)
 trade_log_panel.position=Vector2(18,165)
 await snapshot("counterfeit-buyer-detected-screen")
 set_trade_log_visible(false)
 open_stock(item.uid)
 toggle=overlay.find_child("SellAsOriginalToggle",true,false)
 verify_item_debug(toggle.disabled and toggle.button_pressed,"The already-discussed item must not allow rerolling its claim with the same customer")
 close_modal()
 game=auth_ui_fixture(31,false,true)
 item=game.stock[0]
 item.location="counter"
 game.select_buyer_stock(item.uid)
 selected_trade_uid=item.uid
 dialogue=str(game.visitor.presentation.words)
 refresh()
 await get_tree().process_frame
 verify_item_debug(not game.visitor.presentation.claim_original and not game.visitor.presentation.detected and game.personal_relation(3)==0 and stage.find_child("PricePicker",true,false)!=null,"An unmarked copy must be sold honestly and open ordinary price controls immediately")
 await snapshot("counterfeit-honest-sale-screen")
 game=auth_ui_fixture(31,false,false)
 item=game.stock[0]
 selected_trade_uid=""
 refresh()
 open_stock(item.uid)
 verify_item_debug(overlay.find_child("SellAsOriginalToggle",true,false)==null and overlay.find_child("CounterfeitOwnedTag",true,false)==null,"A genuine owned item needs no counterfeit marker or checkbox")
 close_modal()
 game=before
 dialogue=before_dialogue
 closed=before_closed
 selected_trade_uid=""
 refresh()
 set_trade_log_visible(before_log)
 print("AUTHENTICITY_UI_OK: incoming accusation, owned-copy checkbox and red tooltip, immediate automatic pricing, detected fraud, honest default, stable claims and genuine-item inspection")

func craft_screen_point(bench:Control,point:Vector2) -> Vector2:
 return bench.get_global_transform_with_canvas()*(point/bench.WORLD*bench.size)

func craft_body_grip(b,ratio:Vector2=Vector2(.5,.5)) -> Vector2:
 var image:Image=b.data.image
 var chosen=Vector2(image.get_size())*ratio
 if image.get_pixelv(Vector2i(chosen)).a<.35:
  var nearest=INF
  for y in range(0,image.get_height(),3):
   for x in range(0,image.get_width(),3):
    if image.get_pixel(x,y).a>.5 and Vector2(x,y).distance_squared_to(chosen)<nearest:
     nearest=Vector2(x,y).distance_squared_to(chosen);chosen=Vector2(x,y)
 return b.to_global((chosen-Vector2(image.get_size())*.5)*float(b.data.factor))

func craft_drag(bench:Control,from:Vector2,to:Vector2,frames:int=24):
 await pointer_event(craft_screen_point(bench,from),true)
 print("CRAFT_DRAG: ",bench.station," picked ",bench.held.key if is_instance_valid(bench.held) else "NONE"," from ",from," to ",to)
 for i in range(1,frames+1):
  var motion=InputEventMouseMotion.new();motion.position=craft_screen_point(bench,from.lerp(to,float(i)/frames))
  motion.button_mask=MOUSE_BUTTON_MASK_LEFT
  get_viewport().push_input(motion,true)
  await get_tree().physics_frame
 await get_tree().create_timer(.3).timeout
 await pointer_event(craft_screen_point(bench,to),false)
 await get_tree().physics_frame

func pointer_event(point:Vector2,pressed:bool):
 var motion=InputEventMouseMotion.new();motion.position=point;get_viewport().push_input(motion,true)
 await get_tree().process_frame
 var event=InputEventMouseButton.new();event.position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 get_viewport().push_input(event,true)
 await get_tree().process_frame

func check_manual_craft_render():
 close_modal();close_book()
 for station in ["kitchen","alchemy"]:
  open_workshop(station)
  await get_tree().create_timer(.8).timeout
  var bench=overlay.find_child("CraftTable",true,false)
  verify_item_debug(bench.display.size.is_equal_approx(bench.size),"The viewport display must retain the logical worktable size even when its native texture is larger")
  var physical=bench.size*bench.get_global_transform_with_canvas().get_scale().abs()
  verify_item_debug(Vector2(bench.world.size).distance_to(physical)<1.5,"Workbench framebuffer must match its physical on-screen resolution")
  var rendered=bench.world.get_texture().get_image()
  var original=bench.background.get_image()
  if original.is_compressed(): original.decompress()
  for point in [Vector2(1060,45),Vector2(55,350)]:
   var pixel=Vector2i(point/bench.WORLD*Vector2(rendered.get_size()))
   var reference=Vector2i(point/bench.WORLD*Vector2(original.get_size()))
   var actual=rendered.get_pixelv(pixel)
   var expected=original.get_pixelv(reference)
   verify_item_debug(Vector3(actual.r,actual.g,actual.b).distance_to(Vector3(expected.r,expected.g,expected.b))<.15,"Distant workbench landmarks must render at their intended full-frame positions")
  await snapshot("manual-"+station+"-native-render-screen")
  close_modal()
 print("MANUAL_CRAFT_RENDER_OK: native workbench textures, exact display bounds and distant background landmarks")

func check_manual_craft_ui():
 var before=game
 var old_closed=closed
 close_modal();close_book()
 game=Economy.new(718);game.start();game.coins=5000;game.stock=[]
 game.town.events=[];game.town.stories=[];closed=false
 refresh()
 for recipe_id in ["bread","heal","pickles","mead","candles","salve"]:
  var definition=Production.lookup(Production.RECIPES,recipe_id)
  var station:String=definition.station
  game.furnishings[station]=2
  verify_item_debug(game.Craft.select_recipe(game,station,recipe_id).ok,"Each requested craft fixture must select its recipe")
  open_workshop(station)
  await get_tree().process_frame
  var window=overlay.find_child("CraftWindow",true,false)
  var bench=window.bench
  await get_tree().create_timer(.6).timeout
  verify_item_debug(bench.display.size.is_equal_approx(bench.size),"Physical input and rendered worktable must occupy exactly the same rectangle at native resolution")
  verify_item_debug(bench.bodies.has("vessel") and bench.bodies.has("stir") and bench.world.world_2d!=null,"The craft table needs real vessel/tool rigid bodies in its own physics world")
  await snapshot("manual-"+station+"-empty-screen")
  var d=game.Craft.recipe(game,station)
  var count=0
  for id in d.inputs:
   if id=="bottle":continue
   for n in range(int(d.inputs[id])):
    var vessel=bench.vessel()
    var target=vessel.position+Vector2(-32+(count%3)*30,-vessel.data.size.y*.5-43)
    await craft_drag(bench,bench.sources[id].get_center(),target)
    var portion=game.Craft.state(game,station).pieces.back()
    for settling in range(120):
     var physical=bench.bodies[str(portion.uid)]
     if portion.inside and physical.linear_velocity.length()<40: break
     await get_tree().physics_frame
    count+=1
  for settling in range(90):
   if game.Craft.correct_contents(game,station): break
   await get_tree().physics_frame
  print("CRAFT_CONTENTS_DIAGNOSTIC: ",station," ",JSON.stringify(game.Craft.contents(game,station))," expected ",JSON.stringify(d.inputs))
  await snapshot("manual-"+station+"-filled-screen")
  if not game.Craft.correct_contents(game,station):
   for piece in game.Craft.state(game,station).pieces:
    var physical=bench.bodies[str(piece.uid)]
    print("CRAFT_PORTION_DIAGNOSTIC: ",piece.id," ",physical.position," inside ",piece.inside," vessel ",bench.vessel().position," angle ",bench.vessel().rotation)
  verify_item_debug(game.Craft.correct_contents(game,station),"Real dragged portions must fall inside the hollow vessel and match the recipe")
  # Mix by moving the actual tool, never by calling the recipe model directly.
  var stir=bench.bodies.stir
  var from=craft_body_grip(stir,Vector2(.5,.15))
  await pointer_event(craft_screen_point(bench,from),true)
  verify_item_debug(bench.held==stir,"The wooden spoon or stone pestle must be physically picked up by the cursor")
  for n in range(720):
   if game.Craft.state(game,station).phase!="prepare":break
   var vessel=bench.vessel()
   var tip=vessel.position+Vector2(cos(n*.105)*48,-vessel.data.size.y*.20+sin(n*.105)*22) if station=="kitchen" else vessel.position+Vector2(sin(n*.08)*24,-vessel.data.size.y*.25+sin(n*.15)*26)
   var offset=Vector2(0,stir.data.size.y*.40)-bench.motion.grab
   var pointer=tip-offset.rotated(bench.motion.angle)
   var event=InputEventMouseMotion.new();event.position=craft_screen_point(bench,pointer);event.button_mask=MOUSE_BUTTON_MASK_LEFT
   get_viewport().push_input(event,true)
   await get_tree().physics_frame
  await pointer_event(craft_screen_point(bench,bench.pointer),false)
  print("CRAFT_MIX_DIAGNOSTIC: ",station," ",game.Craft.state(game,station).phase," ",game.Craft.state(game,station).mix)
  verify_item_debug(game.Craft.state(game,station).phase in ["mixed","heating","ready"] and game.Craft.state(game,station).mix==1.0,"Circling the spoon or grinding with the pestle must actually prepare the mixture")
  await snapshot("manual-"+station+"-mixed-screen")
  await get_tree().create_timer(1.2).timeout
  await craft_drag(bench,craft_body_grip(stir,Vector2(.5,.15)),Vector2(705,565),36)
  await get_tree().create_timer(.4).timeout
  var vessel=bench.vessel()
  var grip=craft_body_grip(vessel,Vector2(.5,.22))
  var offset=grip-vessel.position
  var cold=game.Craft.cold_process(game,station)
  var target=bench.PLATE.get_center()-Vector2(0,55) if cold else Vector2(bench.fire_area().get_center().x,bench.fire_area().position.y-vessel.data.size.y*.48-6)
  await craft_drag(bench,grip,target+offset,65)
  await get_tree().create_timer(1.0).timeout
  print("CRAFT_HEAT_PLACEMENT: ",station," onfire ",bench.on_fire()," pos ",vessel.position," rotation ",vessel.rotation)
  await snapshot("manual-"+station+"-heating-screen")
  for frame in range(1100):
   if game.Craft.state(game,station).phase=="ready" or not game.Craft.state(game,station).outputs.is_empty():break
   await get_tree().physics_frame
  verify_item_debug(game.Craft.state(game,station).phase=="ready" or not game.Craft.state(game,station).outputs.is_empty(),"The physically placed vessel must actually heat on the stove or rest at the serving plate and become ready")
  if station=="kitchen" and game.Craft.state(game,station).outputs.is_empty():
   if d.inputs.has("bottle"): await craft_drag(bench,bench.sources.bottle.get_center(),bench.PLATE.get_center(),65)
   grip=craft_body_grip(vessel,Vector2(.5,.22));offset=grip-vessel.position
   await craft_drag(bench,grip,bench.PLATE.get_center()+offset,65)
  elif station=="alchemy":
   if d.inputs.has("bottle"):
    await craft_drag(bench,bench.sources.bottle.get_center(),bench.OUTLET.get_center(),65)
   else:
    await get_tree().create_timer(.6).timeout
    var receiver=bench.bodies.finisher
    var receiver_grip=craft_body_grip(receiver,Vector2(.5,.15))
    var handle=receiver.to_local(receiver_grip)
    await craft_drag(bench,receiver_grip,Vector2(bench.OUTLET.get_center().x,450)+handle,65)
  await get_tree().create_timer(.4).timeout
  var work=game.Craft.state(game,station)
  if station=="alchemy": await get_tree().create_timer(1.2).timeout
  verify_item_debug(work.outputs.size()==int(d.qty) and work.phase=="prepare","Serving the bowl or filling the actual flask must make only the intended finished batch")
  await get_tree().create_timer(1.2).timeout
  await snapshot("manual-"+station+"-finished-screen")
  for output in work.outputs.duplicate():
   var object=bench.bodies[str(output.item.uid)]
   await craft_drag(bench,craft_body_grip(object),bench.RETURN.get_center(),36)
  verify_item_debug(work.outputs.is_empty() and game.stock.filter(func(item): return item.id==d.output).size()==int(d.qty),"Actual product drags into the crate must transfer each unique cooked item to the shop")
  await snapshot("manual-recipe-"+recipe_id+"-complete-screen")
  print("CRAFT_RECIPE_OK: ",recipe_id)
  close_modal()
 game=before;closed=old_closed;refresh()
 print("MANUAL_CRAFT_UI_OK: actual portion drags, hollow vessels, spoon/pestle gestures, stove placement and heat, serving/bottling and physical finished-goods storage")

func check_renovation_ui():
 var before=game
 var old_closed=closed
 close_modal();close_book()
 game=Economy.new(719);game.start();game.coins=5000;game.stock=[]
 game.town.events=[];game.town.stories=[];closed=false
 refresh()
 var renovation=preload("res://scripts/shop_renovation.gd")
 for id in ["lights","shelves"]:
  open_improvements()
  await get_tree().process_frame
  var view=overlay.find_child("RenovationView",true,false)
  for entry in Production.UPGRADES:
   var pick=view.catalog.find_child("FurniturePick_"+str(entry.id),true,false)
   var icon=pick.get_node("FurnitureIcon")
   verify_item_debug(icon.size.is_equal_approx(Vector2(67,61)) and Rect2(Vector2.ZERO,pick.size).encloses(Rect2(icon.position,icon.size)),"Every furniture picture must remain a compact icon inside its own readable catalog row")
  await snapshot("manual-renovation-"+id+"-catalog-screen")
  var row=view.catalog.find_child("FurniturePick_"+id,true,false)
  var coins=game.coins
  await pointer_event(row.get_global_transform_with_canvas()*(row.size*.5),true)
  verify_item_debug(view.dragging and not view.catalog.visible and game.coins==coins,"Picking a furnishing must begin a real uncharged placement in the shop")
  var slot=renovation.slot(id,1)
  var target=view.get_global_transform_with_canvas()*(slot.get_center()*world_stretch)
  var movement=InputEventMouseMotion.new();movement.position=target;movement.button_mask=MOUSE_BUTTON_MASK_LEFT
  get_viewport().push_input(movement,true)
  await pointer_event(target,false)
  verify_item_debug(game.renovation.phase=="placed" and game.coins==coins,"Dropping the furnishing at its architectural spot must leave four unfastened nails")
  await snapshot("manual-renovation-"+id+"-placed-screen")
  var book=stage.get_node("WorldObject0")
  var active_overlay=overlay
  await ui_click(book.get_global_transform_with_canvas()*(book.size*.5))
  verify_item_debug(overlay==active_overlay and not is_instance_valid(guide_window),"Construction must block accidental clicks on shop objects behind its work area")
  var nails=renovation.nails(game).duplicate()
  var tool=stage.get_node("WorldObject7")
  var hammer=tool.get_global_transform_with_canvas()*(tool.size*.5)
  await ui_click(hammer)
  verify_item_debug(view.hammer_held and not view.hammer_down and view.hammer_preview.visible and not tool.visible,"A normal press-and-release on the real wall tool must leave a visible equipped hammer")
  var hover=InputEventMouseMotion.new();hover.position=view.get_global_transform_with_canvas()*(nails[0]*world_stretch)
  hover.relative=Vector2(0,42);get_viewport().push_input(hover,true)
  await get_tree().process_frame
  verify_item_debug(game.renovation.nails.count(false)==4,"Moving an equipped hammer over a nail without pressing must not build or charge anything")
  await snapshot("manual-renovation-"+id+"-hammer-equipped-screen")
  for i in range(nails.size()):
   var point=view.get_global_transform_with_canvas()*(nails[i]*world_stretch)
   if id=="shelves" and i==0:
    var above=point-Vector2(0,42)
    await pointer_event(above,true)
    movement=InputEventMouseMotion.new();movement.position=point;movement.button_mask=MOUSE_BUTTON_MASK_LEFT
    movement.relative=point-above;get_viewport().push_input(movement,true)
    await get_tree().process_frame
    await pointer_event(point,false)
   else: await ui_click(point)
   if i<3:
    verify_item_debug(game.coins==coins and int(game.furnishings[id])==0 and view.hammer_held,"The first three real hammer strokes must retain the equipped tool without charging or installing prematurely")
   if i==0:
    var back=InputEventMouseButton.new();back.position=point;back.button_index=MOUSE_BUTTON_RIGHT;back.pressed=true
    get_viewport().push_input(back,true);await get_tree().process_frame
    back=InputEventMouseButton.new();back.position=point;back.button_index=MOUSE_BUTTON_RIGHT;back.pressed=false
    get_viewport().push_input(back,true);await get_tree().process_frame
    verify_item_debug(not view.hammer_held and not view.hammer_preview.visible and tool.visible,"Putting the hammer back must remove its cursor drawing and restore the actual wall tool")
    if id=="lights":
     close_modal();open_improvements();await get_tree().process_frame
     view=overlay.find_child("RenovationView",true,false)
     verify_item_debug(game.renovation.phase=="placed" and game.renovation.nails[0] and not view.catalog.visible and game.coins==coins,"A previously placed furnishing must resume its saved nail progress without restarting or charging")
    await ui_click(hammer)
    verify_item_debug(view.hammer_held,"The returned hammer must be available for picking up again")
    await ui_click(hammer)
    verify_item_debug(not view.hammer_held and tool.visible,"Clicking the hammer's actual wall position again must put the equipped tool back")
    await ui_click(hammer)
   await get_tree().create_timer(.25).timeout
  verify_item_debug(game.renovation.is_empty() and int(game.furnishings[id])==1,"Four actual downstrokes must install the selected furnishing once")
  var cost=int(game.Production.lookup(game.Production.UPGRADES,id).cost)
  verify_item_debug(game.coins==coins-cost,"Only the installed upgrade may charge its saved quoted price")
  verify_item_debug(not view.hammer_held and not view.hammer_preview.visible and view.catalog.visible,"Finishing the furnishing must return the hammer and restore the compact catalogue")
  await snapshot("manual-renovation-"+id+"-installed-screen")
  close_modal()
 var alcove=alcove_place
 verify_item_debug(alcove.walls.size()==5,"A newly installed shelf must have an actual one-way collision platform in the alcove")
 var item=game.clean_item("bottle");item.location="alcove";item.physics_x=.48;item.physics_y=.12;item.physics_rotation=0.0
 game.stock.append(item);refresh()
 alcove=alcove_place
 await get_tree().create_timer(2.2).timeout
 var body=alcove.bodies[str(item.uid)]
 verify_item_debug(body.position.y<alcove.size.y*.75 and body.position.y>alcove.size.y*.40,"The installed board must physically hold a falling item above the former alcove floor")
 await snapshot("manual-renovation-shelf-support-screen")
 game=before;closed=old_closed;refresh()
 print("RENOVATION_UI_OK: eight contained catalogue icons, click-to-equip visible hammer, hover without striking, click and held strokes, putting the tool back, exactly one payment and a supporting one-way shelf")

func check_supply_map_ui():
 var before=game
 var old_dialogue=dialogue
 var old_closed=closed
 close_modal();close_book()
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 game=Economy.new(731);game.start()
 game.coins=1000;game.stock=[];game.furnishings.supplies=1
 game.town.events=[];game.town.stories=[]
 closed=false;dialogue="";selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 var crate=stage.get_node("WorldObject8")
 await ui_click(crate.get_global_transform_with_canvas()*(crate.size*.5))
 var window=overlay.find_child("SupplyWindow",true,false)
 verify_item_debug(window!=null and window.map.hotspots.size()==11 and window.map.art!=null,"The actual merchant crate must open the painted map with our shop and ten suppliers")
 var map_rect=window.map.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,window.map.size)
 verify_item_debug(get_viewport_rect().encloses(map_rect),"The map must fit the native-resolution screen")
 await snapshot("supply-map-overview-screen")
 var marker:Control=window.map.hotspots.farmer
 await ui_click(marker.get_global_transform_with_canvas()*(marker.size*.5))
 verify_item_debug(window.selected=="farmer" and window.readouts.has("material:vegetable"),"Clicking the farm building must open that farm's selectable goods")
 var plus:Button=window.readouts["material:vegetable"].plus
 await ui_click(plus.get_global_transform_with_canvas()*(plus.size*.5))
 await ui_click(plus.get_global_transform_with_canvas()*(plus.size*.5))
 plus=window.readouts["material:root"].plus
 await ui_click(plus.get_global_transform_with_canvas()*(plus.size*.5))
 verify_item_debug(window.total.text.contains("9") and not window.send.disabled,"The live manifest must quote two vegetables, one root and exactly one carriage fee")
 await snapshot("supply-map-farm-selection-screen")
 var original_vegetables=int(game.materials.vegetable)
 var original_roots=int(game.materials.root)
 var send=window.send
 await ui_click(send.get_global_transform_with_canvas()*(send.size*.5))
 verify_item_debug(game.orders.size()==1 and game.coins==991 and game.orders[0].cargo.size()==2,"The actual dispatch button must store only the chosen quantities and charge once")
 var receive=window.detail.find_child("CargoReceive",true,false)
 verify_item_debug(receive!=null and receive.disabled,"An ordered wagon must show its manifest and cannot unload while still travelling")
 await snapshot("supply-map-wagon-in-transit-screen")
 var due=int(game.orders[0].ready_day)
 close_modal();game.day=due;refresh()
 await get_tree().process_frame
 crate=stage.get_node("WorldObject8")
 await ui_click(crate.get_global_transform_with_canvas()*(crate.size*.5))
 window=overlay.find_child("SupplyWindow",true,false)
 var invoice=window.detail.find_child("CargoInvoice_farmer",true,false)
 verify_item_debug(invoice!=null,"Reopening the crate must retain the paid wagon and offer its manifest from our shop")
 await ui_click(invoice.get_global_transform_with_canvas()*(invoice.size*.5))
 receive=window.detail.find_child("CargoReceive",true,false)
 verify_item_debug(not receive.disabled,"A due wagon must become available to unload")
 await ui_click(receive.get_global_transform_with_canvas()*(receive.size*.5))
 verify_item_debug(game.orders.is_empty() and int(game.materials.vegetable)==original_vegetables+2 and int(game.materials.root)==original_roots+1 and game.coins==991,"Unloading must transfer exactly the selected cargo without charging again")
 marker=window.map.hotspots.smith
 await ui_click(marker.get_global_transform_with_canvas()*(marker.size*.5))
 for key in ["item:axe","item:dagger"]:
  plus=window.readouts[key].plus
  await ui_click(plus.get_global_transform_with_canvas()*(plus.size*.5))
 send=window.send
 await ui_click(send.get_global_transform_with_canvas()*(send.size*.5))
 verify_item_debug(game.orders.size()==1 and game.coins==922,"The smith must dispatch only the two selected resale items plus its single carriage fee")
 due=int(game.orders[0].ready_day)
 close_modal();game.day=due;refresh()
 await get_tree().process_frame
 open_supplies()
 window=overlay.find_child("SupplyWindow",true,false)
 invoice=window.detail.find_child("CargoInvoice_smith",true,false)
 await ui_click(invoice.get_global_transform_with_canvas()*(invoice.size*.5))
 receive=window.detail.find_child("CargoReceive",true,false)
 await ui_click(receive.get_global_transform_with_canvas()*(receive.size*.5))
 await get_tree().process_frame
 verify_item_debug(game.stock.size()==2 and game.orders.is_empty() and shelf_place.bodies.size()+alcove_place.bodies.size()==2,"Unloaded resale goods must appear as real draggable bodies in the actual storage")
 await snapshot("supply-map-unloaded-screen")
 marker=window.map.hotspots.caravan
 await ui_click(marker.get_global_transform_with_canvas()*(marker.size*.5))
 plus=window.readouts["item:ring"].plus
 await ui_click(plus.get_global_transform_with_canvas()*(plus.size*.5))
 verify_item_debug(window.send.disabled and window.notice.text.contains("договор"),"The distant caravan must preview its cargo while honouring the existing second trade contract")
 await snapshot("supply-map-distant-contract-screen")
 marker=window.map.get_node("MapLabel_mine")
 await ui_click(marker.get_global_transform_with_canvas()*(marker.size*.5))
 verify_item_debug(window.selected=="mine" and window.readouts.has("material:salt") and window.readouts.size()==1,"Clicking the mine must select its actual salt output rather than another place's catalog")
 await snapshot("supply-map-salt-mine-screen")
 close_modal()
 game=before;dialogue=old_dialogue;closed=old_closed;selected_trade_uid=""
 refresh()
 print("SUPPLY_MAP_UI_OK: physical crate, painted map,10 sources and shop, real building clicks, selected quantities, exact invoice, paid travel, persistent manifests, raw unloading and two physical resale items")

func check_town_ui():
 var before=game
 var old_dialogue=dialogue
 var old_closed=closed
 close_modal()
 close_book()
 set_trade_log_visible(false)
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 game=Economy.new(813)
 game.start()
 closed=false
 selected_trade_uid=""
 refresh()
 rep_tab="citizens"
 open_reputation()
 await get_tree().process_frame
 var acquaintances=overlay.find_child("CitizenBook",true,false)
 verify_item_debug(acquaintances.cards.is_empty(),"The real acquaintance window must start empty, never reveal all one hundred residents")
 await snapshot("town-empty-acquaintances-screen")
 close_modal()
 open_shop_window()
 await get_tree().process_frame
 await get_tree().process_frame
 dialogue=game.visitor_words()
 refresh()
 open_reputation()
 await get_tree().process_frame
 acquaintances=overlay.find_child("CitizenBook",true,false)
 verify_item_debug(acquaintances.cards.size()==1 and acquaintances.cards.has(game.citizen(int(game.visitor.person)).id),"A real first visit must reveal exactly that one citizen")
 await snapshot("town-first-acquaintance-screen")
 close_modal()
 var story:Dictionary=game.town.stories[0]
 game.town.stories=[story]
 story.due=game.day
 game.visitor={}
 game.next_visitor()
 dialogue=""
 refresh()
 await get_tree().process_frame
 var reply=stage.find_child("StoryChoice_fund",true,false)
 verify_item_debug(reply!=null and game.visitor.type=="story" and stage.get_node_or_null("InspectionPanel")==null,"An actual story visitor must speak through the shop dialogue and offer real choices")
 var coins_before=game.coins
 await snapshot("town-family-story-screen")
 await ui_click(reply.get_global_transform_with_canvas()*(reply.size*.5))
 verify_item_debug(game.coins<coins_before and story.step==1 and story.choices.size()==1,"A real story reply must spend the actual promised money and advance the saved story")
 game.town.events=[]
 game.town.stories=[]
 Economy.Town.force_event(game.town,"civil_war",game.day+1)
 game.day+=1
 Economy.Town.tick(game.town,game.day)
 game.stock=[game.clean_item("dagger"),game.clean_item("axe")]
 game.visitor={}
 game.served=0
 game.next_visitor()
 dialogue=""
 refresh()
 # Wait for the actual animated arrival and its deferred button rebuild.
 # A wall-clock delay can expire during a slow high-resolution frame.
 for frame in range(300):
  await get_tree().process_frame
  if customer_ready(): break
 verify_item_debug(customer_ready(),"The named war representative must finish arriving before the donation can be clicked")
 await get_tree().process_frame
 verify_item_debug(stage.get_node("LivingTownStreet").scene=="war","Civil war must change the view behind the real shop window")
 await snapshot("town-civil-war-screen")
 reply=stage.find_child("StoryChoice_militia",true,false)
 verify_item_debug(reply!=null,"The war must allow militia, government or neutral responses")
 await ui_click(reply.get_global_transform_with_canvas()*(reply.size*.5))
 if not (game.stock.is_empty() and game.reputation.noble<=-30 and game.town.civil_side=="militia"):
  print("TOWN_WAR_CLICK_DIAGNOSTIC: ",JSON.stringify({"stock":game.stock.map(func(i): return i.id),"noble":game.reputation.noble,"side":game.town.civil_side,"phase":customer_phase,"ready":customer_ready(),"visitor":game.visitor,"dialogue":dialogue}))
  await snapshot("town-war-click-diagnostic-screen")
 verify_item_debug(game.stock.is_empty() and game.reputation.noble<=-30 and game.town.civil_side=="militia","The real militia button must consume the actual goods and produce opposing faction reactions")
 toggle_graphics_debug()
 var toggle=debug_panel.get_node("TownDebugToggle")
 await ui_click(toggle.get_global_transform_with_canvas()*(toggle.size*.5))
 verify_item_debug(is_instance_valid(town_debug_panel) and town_debug_panel.output.text.contains(game.town.residents[99].name),"F8 must expose all citizens including undiscovered residents in a separate debug window")
 toggle_graphics_debug()
 await snapshot("town-debug-residents-screen")
 var tab=town_debug_panel.find_child("TownTab_schedule",true,false)
 await ui_click(tab.get_global_transform_with_canvas()*(tab.size*.5))
 verify_item_debug(town_debug_panel.output.text.contains("Гражданская война"),"The hidden schedule and war decision must be inspectable in F8")
 await snapshot("town-debug-schedule-screen")
 tab=town_debug_panel.find_child("TownTab_catalog",true,false)
 await ui_click(tab.get_global_transform_with_canvas()*(tab.size*.5))
 verify_item_debug(town_debug_panel.output.text.contains("150 семейных") and town_debug_panel.output.text.contains("100 городских"),"F8 must expose the complete expanded authored content bank")
 town_debug_panel.query.text="Сундук с двумя замками"
 town_debug_panel.update_text(true)
 verify_item_debug(town_debug_panel.output.text.contains("broken_dowry") and not town_debug_panel.output.text.contains("[rings]"),"The full content bank must filter by a specific authored story")
 await snapshot("town-expanded-story-catalog-screen")
 town_debug_panel.query.text=""
 tab=town_debug_panel.find_child("TownTab_portraits",true,false)
 await ui_click(tab.get_global_transform_with_canvas()*(tab.size*.5))
 verify_item_debug(town_debug_panel.gallery.visible and not town_debug_panel.output.visible and town_debug_panel.gallery_grid.get_child_count()==game.people().size(),"The F8 portrait gallery must show the real cast with names and original painted portraits")
 await snapshot("town-painted-portrait-gallery-screen")
 town_debug_panel.query.text=game.citizen(0).name
 town_debug_panel.update_text(true)
 verify_item_debug(town_debug_panel.gallery_grid.get_child_count()==1,"The portrait gallery must search actual citizens rather than reveal duplicates")
 set_town_debug_visible(false)
 # Actual painted assets must differ, with no recolour shader on either view.
 var candidates:Array=[0,1,6,18]
 var hashes:Dictionary={}
 game.visitor={"type":"inspection","person":0,"patience":3}
 for index in candidates.slice(0,4):
  game.visitor.person=index
  dialogue=""
  refresh()
  await get_tree().process_frame
  await get_tree().process_frame
  verify_item_debug(portrait.material==null and portrait.source_texture.atlas.resource_path.begins_with("res://assets/detail/residents-v2/"),"Customers must render original painted portraits without any recolour material")
  var image=get_viewport().get_texture().get_image()
  var region=portrait.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,portrait.size)
  hashes[hash(image.get_region(Rect2i(region)).get_data())]=true
 verify_item_debug(hashes.size()==candidates.size(),"Different citizens must use visibly different hand-painted people")
 game.visitor={}
 game.served=game.capacity
 var street_script=preload("res://scripts/town_street.gd")
 for scene_name in street_script.PLATES:
  game.town.scene=scene_name
  game.town.weather="rain" if scene_name=="late_rain" else ""
  dialogue=""
  refresh()
  await get_tree().process_frame
  await get_tree().process_frame
  var street=stage.get_node("LivingTownStreet")
  verify_item_debug(is_instance_valid(street.texture) and street.texture.texture.atlas.resource_path.contains("town-"+str(street_script.PLATES[scene_name][0])+"-v3.png"),"Each new city setting must load the correct imported art in the actual game: "+scene_name)
  if scene_name in ["late_rain","market_boom","council_day","river_flood"]:
   await get_tree().create_timer(1.5).timeout
   await snapshot("town-expanded-"+scene_name+"-screen")
 game.town.weather=""
 for scene_name in ["festival","plague","famine","burned","ghost"]:
  game.town.scene=scene_name
  dialogue=""
  refresh()
  await get_tree().create_timer(1.5).timeout
  await snapshot("town-"+scene_name+"-screen")
 game=before
 dialogue=old_dialogue
 closed=old_closed
 selected_trade_uid=""
 refresh()
 print("TOWN_UI_OK: met-only acquaintances, family choices, real war donations, searchable150/100 catalog, painted citizen gallery, distinct originals,24 new imported street views and five crisis backgrounds")

func haggle_ui_fixture(seed_value: int) -> Economy:
 var value=cash_ui_fixture(true)
 for field in ["offer","initial_offer","limit","limit_base"]:
  var amount=29 if field in ["offer","initial_offer"] else 23
  value.visitor[field]=amount
  value.visitor.offers[0][field]=amount
 value.rng.seed=seed_value
 return value

func check_haggle_ui():
 var before=game
 var old_dialogue=dialogue
 var old_payment=payment_interactions
 var old_closed=closed
 var old_log=visual_settings.show_trade_log
 close_modal()
 close_book()
 set_trade_log_visible(false)
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 var chosen=0
 for candidate in range(1,1000):
  var probe=haggle_ui_fixture(candidate)
  if probe.negotiate(20).ok or probe.visitor.offer!=25: continue
  if not probe.negotiate(21).ok and probe.visitor.offer==23:
   chosen=candidate
   break
 verify_item_debug(chosen>0,"The dialogue fixture must cover the proposed 29→25→23 sequence")
 game=haggle_ui_fixture(chosen)
 payment_interactions=false
 closed=false
 selected_trade_uid=game.visitor.item.uid
 dialogue=game.selected_offer_words()
 refresh()
 await get_tree().process_frame
 price_picker.value=20
 var submit=stage.find_child("NegotiatePrice",true,false)
 await ui_click(submit.get_global_transform_with_canvas()*(submit.size*.5))
 verify_item_debug(game.visitor.offer==25 and game.personal_relation(0)==0 and price_picker.minimum==21,"An ordinary opening must receive a real counteroffer with no loss and update the price control's next minimum")
 var down=price_picker.get_node("Minus50")
 await ui_click(down.get_global_transform_with_canvas()*(down.size*.5))
 verify_item_debug(price_picker.value==21 and price_picker.get_node("Minus1").disabled,"Large minus steps must stop at twenty-one instead of repeating twenty")
 submit=stage.find_child("NegotiatePrice",true,false)
 await ui_click(submit.get_global_transform_with_canvas()*(submit.size*.5))
 verify_item_debug(game.visitor.offer==23 and game.personal_relation(0)==0 and price_picker.minimum==22,"The next reciprocal concession must remain friendly and require twenty-two next")
 await snapshot("living-haggle-screen")
 game=before
 dialogue=old_dialogue
 payment_interactions=old_payment
 closed=old_closed
 selected_trade_uid=""
 refresh()
 set_trade_log_visible(old_log)
 print("HAGGLE_UI_OK: actual counteroffer buttons, 29→20→25→21→23, friendly mutual concessions and progressive bounds")

func cash_ui_fixture(seller: bool) -> Economy:
 var value=Economy.new(83)
 value.start()
 value.trading_open=true
 var item=value.clean_item("dagger")
 if seller:
  value.visitor={"type":"seller","person":0,"offers":[{"item":item,"offer":40,"initial_offer":40,"limit":20,"limit_base":20,"patience":3,"turns":0}]}
  value.select_offer(item.uid)
 else:
  item.location="counter"
  value.stock=[item]
  value.visitor={"type":"buyer","person":1,"requests":[value.buyer_request(item.id,1,1)],"bargaining_visit":{"budget":200,"spent":0,"urgent":false,"urgency_points":0.0}}
  value.select_buyer_stock(item.uid)
 return value

func cash_mouse(point: Vector2,pressed: bool):
 var motion=InputEventMouseMotion.new()
 motion.position=point
 motion.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 get_viewport().push_input(motion,true)
 var event=InputEventMouseButton.new()
 event.position=point
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=pressed
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 get_viewport().push_input(event,true)
 await get_tree().process_frame

func cash_wheel(point: Vector2,up: bool,shift: bool=false):
 var event=InputEventMouseButton.new()
 event.position=point
 event.button_index=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
 event.pressed=true
 event.shift_pressed=shift
 get_viewport().push_input(event,true)
 await get_tree().process_frame

func check_cash_ui():
 var before=game
 var old_dialogue=dialogue
 var old_payment=payment_interactions
 var old_closed=closed
 var old_log=visual_settings.show_trade_log
 close_modal()
 close_book()
 set_trade_log_visible(false)
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 payment_interactions=true
 closed=false
 game=cash_ui_fixture(true)
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 var own_uid=str(game.stock[0].uid)
 open_stock(own_uid)
 verify_item_debug(is_instance_valid(overlay),"Owned goods must first open their own inspection")
 select_customer_offer(str(game.visitor.item.uid))
 await get_tree().process_frame
 verify_item_debug(not is_instance_valid(overlay) and stage.find_child("InspectionPanel",true,false)!=null,"Inspecting a customer's item must replace the owned inspection, never hide behind it")
 open_stock(own_uid)
 await get_tree().process_frame
 verify_item_debug(stage.find_child("InspectionPanel",true,false)==null and is_instance_valid(overlay),"Opening owned inspection must also remove the customer's inspection")
 select_customer_offer(str(game.visitor.item.uid))
 await get_tree().process_frame
 price_picker.value=40
 var submit=stage.find_child("NegotiatePrice",true,false)
 await ui_click(submit.get_global_transform_with_canvas()*(submit.size*.5))
 verify_item_debug(not game.pending_trade.is_empty() and stage.find_child("InspectionPanel",true,false)==null and game.coins==180,"Agreeing through the actual button must close inspection and wait for physical payment")
 var register_point=cash_register.get_global_transform_with_canvas()*(cash_register.size*.5)
 var motion=InputEventMouseMotion.new()
 motion.position=register_point
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 await get_tree().process_frame
 verify_item_debug(cash_register.quantity==1 and cash_register.amount.visible,"Cashbox hover must start with one visible coin beside the cursor")
 await cash_wheel(register_point,true)
 verify_item_debug(cash_register.quantity==2,"The wheel must change cash withdrawal by one")
 await cash_wheel(register_point,true,true)
 verify_item_debug(cash_register.quantity==12,"Shift-wheel must change cash withdrawal by ten")
 await cash_wheel(register_point,false)
 verify_item_debug(cash_register.quantity==11,"The reverse wheel direction must subtract one")
 cash_register.quantity=40
 await cash_mouse(register_point,true)
 await get_tree().create_timer(.22).timeout
 verify_item_debug(not cash_register.held.is_empty() and is_instance_valid(cash_register.preview) and game.cash_box_coins()==140 and game.coins==180,"Holding the cashbox must animate a real reserved stack to the cursor")
 await snapshot("cash-withdrawal-screen")
 var destination=counter_place.get_global_transform_with_canvas()*(counter_place.size*Vector2(.60,.80))
 await cash_mouse(destination,false)
 verify_item_debug(cash_register.held.is_empty() and game.cash_piles.size()==1 and counter_place.bodies.has(game.cash_piles[0].uid),"Releasing money over the counter must create a real physical coin pile")
 await get_tree().create_timer(1.9).timeout
 verify_item_debug(game.pending_trade.is_empty() and game.coins==140 and game.cash_piles.is_empty() and game.stock.size()==3,"The seller must take the dropped payment and transfer ownership once")
 await snapshot("cash-purchase-complete-screen")
 game=cash_ui_fixture(false)
 selected_trade_uid=str(game.visitor.item.uid)
 dialogue=game.selected_offer_words()
 refresh()
 await get_tree().process_frame
 await get_tree().process_frame
 var price=int(game.visitor.offer)
 submit=stage.find_child("NegotiatePrice",true,false)
 await ui_click(submit.get_global_transform_with_canvas()*(submit.size*.5))
 verify_item_debug(game.cash_piles.size()==1 and game.coins==180 and stage.find_child("InspectionPanel",true,false)==null,"An agreeing buyer must leave actual payment on the counter without early credit")
 await get_tree().create_timer(.5).timeout
 await snapshot("cash-client-payment-screen")
 var uid=str(game.cash_piles[0].uid)
 var body=counter_place.bodies[uid]
 body.freeze=true
 var pickup=opaque_item_point(counter_place,body)
 await cash_mouse(pickup,true)
 verify_item_debug(not cash_register.held.is_empty(),"The client's physical coin stack must be picked up with the mouse")
 await cash_mouse(register_point,false)
 verify_item_debug(cash_register.held.get("phase","")=="deposit" and game.coins==180,"Cash must animate into the box before credit is granted")
 await get_tree().create_timer(.35).timeout
 verify_item_debug(game.pending_trade.is_empty() and game.cash_piles.is_empty() and game.coins==180+price and game.stock.is_empty(),"Completing the deposit must credit the price and hand over the sold item exactly once")
 await snapshot("cash-sale-complete-screen")
 game=before
 dialogue=old_dialogue
 payment_interactions=old_payment
 closed=old_closed
 selected_trade_uid=""
 refresh()
 set_trade_log_visible(old_log)
 print("CASH_UI_OK: single inspection, real price button, hover quantity, wheel and Shift, animated withdrawal, physical payment, buyer stack pickup and animated deposit")

func check_trade_log_ui():
 var before=game
 var old_dialogue=dialogue
 var old_toggle=visual_settings.show_trade_log
 close_modal()
 close_book()
 set_trade_log_visible(false)
 if is_instance_valid(debug_panel): toggle_graphics_debug()
 game=Economy.new(843)
 game.start(true)
 game.coins=1000
 selected_trade_uid=game.visitor.item.uid
 dialogue=game.selected_offer_words()
 refresh()
 await get_tree().process_frame
 toggle_graphics_debug()
 var toggle=debug_panel.get_node("TradeLogToggle")
 await ui_click(toggle.get_global_transform_with_canvas()*(toggle.size*.5))
 verify_item_debug(is_instance_valid(trade_log_panel) and visual_settings.show_trade_log,"F8 must expose a working trade journal checkbox")
 await snapshot("trade-log-f8-screen")
 toggle_graphics_debug()
 verify_item_debug(is_instance_valid(trade_log_panel) and not is_instance_valid(overlay),"Closing F8 must leave the live journal open without blocking the shop")
 var handle=trade_log_panel.get_child(0).get_child(0)
 var start=handle.get_global_transform_with_canvas()*Vector2(100,30)
 var destination=get_global_transform_with_canvas()*Vector2(130,200)
 var down=InputEventMouseButton.new()
 down.button_index=MOUSE_BUTTON_LEFT
 down.pressed=true
 down.position=start
 get_viewport().push_input(down,true)
 var motion=InputEventMouseMotion.new()
 motion.position=destination
 motion.relative=destination-start
 motion.button_mask=MOUSE_BUTTON_MASK_LEFT
 get_viewport().push_input(motion,true)
 var up=InputEventMouseButton.new()
 up.button_index=MOUSE_BUTTON_LEFT
 up.position=destination
 get_viewport().push_input(up,true)
 await get_tree().process_frame
 verify_item_debug(trade_log_panel.position.x<100,"The diagnostic window must really drag by its title")
 var first=int(game.visitor.initial_offer)
 var original_coins=game.coins
 price_picker.value=1
 var offer=stage.find_child("NegotiatePrice",true,false)
 await ui_click(offer.get_global_transform_with_canvas()*(offer.size*.5))
 await get_tree().process_frame
 verify_item_debug(trade_log_panel.plain_text.contains("Цена отклонена") and trade_log_panel.plain_text.contains("Штраф за отказ") and trade_log_panel.plain_text.contains("п.п."),"Live rejected bids must show class modifiers and the exact penalty")
 price_picker.value=first
 offer=stage.find_child("NegotiatePrice",true,false)
 await ui_click(offer.get_global_transform_with_canvas()*(offer.size*.5))
 await get_tree().process_frame
 verify_item_debug(game.coins==original_coins-first and trade_log_panel.plain_text.contains("Сделка принята") and trade_log_panel.plain_text.contains("Множитель") and trade_log_panel.plain_text.contains("Итог по этой вещи"),"The same independent window must update with the completed purchase and net standing")
 await snapshot("trade-log-live-screen")
 var journal_size=game.trade_log.size()
 var close=trade_log_panel.find_child("CloseTradeLog",true,false)
 await ui_click(close.get_global_transform_with_canvas()*(close.size*.5))
 verify_item_debug(not is_instance_valid(trade_log_panel) and not visual_settings.show_trade_log,"Closing the journal must uncheck its persistent preference")
 toggle_graphics_debug()
 toggle=debug_panel.get_node("TradeLogToggle")
 verify_item_debug(not toggle.button_pressed,"F8 must reflect the journal's close button")
 await ui_click(toggle.get_global_transform_with_canvas()*(toggle.size*.5))
 verify_item_debug(game.trade_log.size()==journal_size and trade_log_panel.plain_text.contains("Сделка принята"),"Reopening the journal must retain all recorded trades")
 toggle_graphics_debug()
 var coins=game.coins
 var relations=game.personal_relations.duplicate(true)
 var clear=trade_log_panel.find_child("ClearTradeLog",true,false)
 await ui_click(clear.get_global_transform_with_canvas()*(clear.size*.5))
 verify_item_debug(game.trade_log.is_empty() and game.coins==coins and game.personal_relations==relations,"Clearing diagnostics must leave money and relationships unchanged")
 set_trade_log_visible(false)
 game=before
 dialogue=old_dialogue
 selected_trade_uid=""
 refresh()
 set_trade_log_visible(old_toggle)
 print("TRADE_LOG_UI_OK: F8 checkbox, independent live journal, real dragging, rejection and acceptance formulas, retained history and harmless clearing")

func check_personal_relations_ui():
 var before_game=game
 var old_tab=rep_tab
 var old_dialogue=dialogue
 game=Economy.new(236)
 game.start(true)
 var item=game.clean_item("dagger")
 item.location="counter"
 game.stock=[item]
 var request=game.buyer_request("dagger",1,1)
 request.erase("bargaining")
 request.erase("authenticity")
 request.offer_rate=roundi(40.0/game.price(item)*10000)
 request.initial_rate=request.offer_rate
 request.limit_rate=roundi(60.0/game.price(item)*10000)
 game.visitor={"type":"buyer","person":1,"requests":[request]}
 game.select_buyer_stock(item.uid)
 if game.visitor.get("presentation_pending",false): game.present_item(not game.visitor.item.fake)
 selected_trade_uid=item.uid
 dialogue=game.selected_offer_words()
 refresh()
 price_picker.value=90
 var offer=stage.find_child("NegotiatePrice",true,false)
 await ui_click(offer.get_global_transform_with_canvas()*(offer.size*.5))
 var loss=preload("res://scripts/trade_relations.gd").failed_loss(40)
 verify_item_debug(is_equal_approx(game.personal_relation(1),loss) and stage.has_node("InspectionPanel"),"A refused bid must reduce personal standing while leaving the price controls usable")
 price_picker.value=50
 offer=stage.find_child("NegotiatePrice",true,false)
 await ui_click(offer.get_global_transform_with_canvas()*(offer.size*.5))
 verify_item_debug(is_equal_approx(game.personal_relation(1),loss+.28125),"A conceded sale must apply the squared bonus against the first40 quote")
 game.change_personal_relation(0,.28125)
 game.change_personal_relation(13,35.125)
 game.remember_visit(1)
 game.remember_visit(13)
 rep_tab="citizens"
 open_reputation()
 var book=overlay.find_child("CitizenBook",true,false)
 verify_item_debug(book!=null and book.cards.size()==3,"The heraldry board must show only the three personally encountered citizens")
 verify_item_debug(book.cards.marfa.get_node("PersonalValue").text=="+0.28","Fractional standing must be readable to hundredths")
 verify_item_debug(book.cards.oswald.get_node("Status").text=="оруженосец","Each citizen must have their own name and social role")
 await snapshot("personal-relations-screen")
 book.populate(game.citizen(13).name)
 verify_item_debug(book.cards.size()==1 and book.cards.has("eleonora"),"The city list must search individual names and occupations")
 await snapshot("citizen-search-screen")
 var tab=overlay.find_child("FactionTab",true,false)
 await ui_click(tab.get_global_transform_with_canvas()*(tab.size*.5))
 verify_item_debug(rep_tab=="factions" and overlay.find_child("CitizenBook",true,false)==null,"Personal ties must remain separate from the old faction standings")
 close_modal()
 for person in [7,13]:
  game.visitor={"type":"seller","person":person,"offers":[]}
  dialogue=""
  selected_trade_uid=""
  refresh()
  await get_tree().process_frame
  verify_item_debug(portrait.source_texture.atlas.resource_path==preload("res://scripts/portrait_library.gd").ENTRIES[int(game.citizen(person).portrait_id)].asset,"Citizens must use their individually painted full-resolution portrait")
  await snapshot("citizen-%d-screen" % person)
 game=before_game
 rep_tab=old_tab
 dialogue=old_dialogue
 selected_trade_uid=""
 refresh()
 print("PERSONAL_RELATIONS_UI_OK: counteroffer controls stay open, exact original-price bonus,18 named profiles, fractional display, search, faction tab and unique portraits")

func wait_for_day_condition(condition: Callable,message: String):
 var deadline=Time.get_ticks_msec()+7000
 while not condition.call() and Time.get_ticks_msec()<deadline:
  await get_tree().process_frame
 verify_item_debug(condition.call(),message)

func check_day_flow():
 var before_game=game
 var before_flags=[customer_animations,speech_animations,automatic_customers,closed]
 var before_dialogue=dialogue
 game=Economy.new(12345)
 game.start()
 game.capacity=2
 customer_animations=true
 speech_animations=true
 automatic_customers=true
 closed=false
 dialogue=""
 selected_trade_uid=""
 close_modal()
 refresh()
 verify_item_debug(game.visitor.is_empty() and shutter_progress==0 and not stage.has_node("DialoguePaper") and not is_instance_valid(overlay),"The day must start with closed shutters, no clients and no forced popup")
 await snapshot("day-morning-shutters-screen")
 await get_tree().create_timer(.2).timeout
 verify_item_debug(game.visitor.is_empty(),"Waiting in a shuttered morning cannot bring a client")
 var doors=stage.get_node("WindowShutters")
 await ui_click(doors.get_global_transform_with_canvas()*(doors.size*.5))
 verify_item_debug(shutter_phase=="opening" and game.visitor.is_empty(),"Clicking the shutters must animate them before the first arrival")
 await get_tree().create_timer(.2).timeout
 await snapshot("day-shutters-opening-screen")
 await wait_for_day_condition(func(): return customer_ready(),"The first client must arrive after the shutters are open")
 verify_item_debug(game.trading_open and game.visitor.person==0,"The first morning must begin with the expected real first customer")
 game.refuse()
 dialogue="Загляну ещё."
 refresh()
 await wait_for_day_condition(func(): return customer_ready() and game.served==1,"An ordinary departure must automatically bring the next client")
 game.refuse()
 dialogue="До завтра."
 refresh()
 await wait_for_day_condition(func(): return customer_person<0 and stage.has_node("DialoguePaper") and speech_text.contains(game.evening_words()),"After the final guest exits, the shopkeeper must think that nobody else will come")
 finish_speech()
 await snapshot("day-evening-monologue-screen")
 await get_tree().create_timer(.3).timeout
 verify_item_debug(game.visitor.is_empty() and game.trading_open and not game.closed,"The final departure must not create another guest or close the day automatically")
 var coins=game.coins
 var fee=game.daily_fee()
 var bell=stage.get_node("WorldObject9")
 await ui_click(bell.get_global_transform_with_canvas()*(bell.size*.5))
 verify_item_debug(game.closed and not game.trading_open and closing_day,"The bell must begin closing without duplicate accounting")
 await get_tree().create_timer(.2).timeout
 await snapshot("day-shutters-closing-screen")
 await wait_for_day_condition(func(): return shutter_phase=="closed" and is_instance_valid(overlay),"The day report must appear after both shutters close")
 verify_item_debug(game.coins==coins-fee and shutter_progress==0,"Closing must charge one daily fee and leave the window shut")
 var next_morning=overlay.find_child("NextMorning",true,false)
 await ui_click(next_morning.get_global_transform_with_canvas()*(next_morning.size*.5))
 verify_item_debug(game.day==2 and not game.closed and not game.trading_open and game.visitor.is_empty() and shutter_progress==0,"Starting tomorrow must return to a quiet, closed-shutter morning")
 game=before_game
 customer_animations=before_flags[0]
 speech_animations=before_flags[1]
 automatic_customers=before_flags[2]
 closed=before_flags[3]
 dialogue=before_dialogue
 refresh()
 print("DAY_FLOW_OK: quiet morning, real shutter click, animated opening, automatic queue, final monologue, bell closing, single fee and next quiet morning")

func ui_click(point: Vector2):
 var motion=InputEventMouseMotion.new()
 motion.position=point
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 for pressed in [true,false]:
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=pressed
  click.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
  click.position=point
  get_viewport().push_input(click,true)
  await get_tree().process_frame

func check_buyer_requests():
 var before: Dictionary={}
 for key in ["visitor","stock","coins","income","served","ledger","reputation"]:
  var value=game.get(key)
  before[key]=value.duplicate(true) if value is Array or value is Dictionary else value
 var old_dialogue=dialogue
 var axe=game.clean_item("axe")
 var bottle=game.clean_item("bottle")
 var ring=game.clean_item("ring")
 game.stock=[axe,bottle,ring]
 game.ensure_layout()
 game.visitor={"type":"buyer","person":1,"requests":[game.buyer_request("axe",1,1),game.buyer_request("bottle",1,1),game.buyer_request("relic",1,1)]}
 game.visitor.bargaining_visit={"budget":500,"spent":0,"urgent":false,"urgency_points":0.0}
 selected_trade_uid=""
 dialogue=""
 refresh()
 await snapshot("buyer-requests-screen")
 var conversation=stage.get_node("DialoguePaper")
 var conversation_rect=conversation.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,conversation.size)
 var counter_rect=counter_place.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,counter_place.size)
 var portrait_rect=portrait.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,portrait.size)
 assert(conversation_rect.end.y<=portrait_rect.position.y,"Dialogue must sit above the customer's head")
 assert(not conversation_rect.intersects(counter_rect),"Dialogue and its response button must leave the whole physical counter available")
 assert(is_equal_approx(counter_place.size.y,335*world_stretch.y) and is_equal_approx(COUNTER_AREA.end.y,560),"The counter floor must run through the middle of the horizontal worktop")
 for index in [0,1]:
  var book=stage.get_node("WorldObject%d" % index)
  assert(not conversation_rect.intersects(book.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,book.size)),"Both books must remain beside the conversation, without overlapping it")
 assert(not stage.has_node("CounterGrid") and not stage.has_node("InspectionPanel"),"A buyer must arrive without any goods on the counter or automatic inspection")
 var examined=shelf_place.bodies[axe.uid]
 examined.freeze=true
 await ui_click(opaque_item_point(shelf_place,examined))
 assert(is_instance_valid(overlay) and selected_trade_uid.is_empty() and not stage.has_node("InspectionPanel"),"Clicking a shelf item must inspect it without opening the sale menu")
 close_modal()
 var starting_coins=game.coins
 var starting_served=game.served
 var expected_income=0
 for item in [axe,bottle]:
  await get_tree().process_frame
  await ui_move_physical(shelf_place,item.uid,counter_place,Vector2(counter_place.size.x*.55,counter_place.size.y*.45))
  assert(selected_trade_uid==item.uid and stage.has_node("InspectionPanel") and not is_instance_valid(overlay),"A sale menu may open only after the real item is put on the counter")
  var amount=int(game.visitor.limit)
  expected_income+=amount
  price_picker.value=amount
  var offer_button=stage.find_child("NegotiatePrice",true,false)
  await ui_click(offer_button.get_global_transform_with_canvas()*(offer_button.size*0.5))
  assert(not counter_place.bodies.has(item.uid) and not shelf_place.bodies.has(item.uid),"Selling must remove exactly the presented physical item")
  assert(game.visitor.get("type","")=="buyer" and game.served==starting_served,"Partial fulfillment must keep the customer at the window")
  assert(not game.visitor.has("item") and not stage.has_node("InspectionPanel"),"After a sale, the next item must wait for another physical presentation")
 assert(game.coins==starting_coins+expected_income and game.stock.size()==1 and game.stock[0].uid==ring.uid,"Only the two sold instances may leave inventory")
 assert(game.visitor.requests.size()==1 and game.visitor.requests[0].id=="relic","An unavailable requested item must remain pending")
 await snapshot("buyer-missing-request-screen")
 var decline=stage.get_node("DialoguePaper/BuyerDeclineResponse")
 await ui_click(decline.get_global_transform_with_canvas()*(decline.size*0.5))
 assert(game.visitor.is_empty() and game.served==starting_served+1 and game.coins==starting_coins+expected_income,"Declining the missing remainder must finish one visit and preserve completed sales")
 for key in before:
  game.set(key,before[key])
 dialogue=old_dialogue
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 print("BUYER_REQUESTS_UI_OK: no phantom goods, drag to present, two real sales remove their bodies, partial refusal")

func check_speech_and_calendar():
 var before_visitor=game.visitor.duplicate(true)
 var before_day=game.day
 var old_dialogue=dialogue
 var old_selected=selected_trade_uid
 var item: Dictionary=game.stock[0]
 game.visitor={"type":"buyer","person":4,"requests":[game.buyer_request(item.id,1,4)]}
 game.select_buyer_stock(item.uid)
 if game.visitor.get("presentation_pending",false): game.present_item(not game.visitor.item.fake)
 game.visitor.offer=26
 selected_trade_uid=item.uid
 dialogue=game.selected_offer_words()
 speech_animations=true
 speech_key=""
 refresh()
 assert(speech_label.text.contains("26") and speech_label.text.contains(Catalog.TRADE_REFERENCES[item.id]),"The client must speak the selected item's exact price")
 assert(speech_label.visible_characters==0,"A new utterance must start unrevealed")
 await get_tree().create_timer(0.20).timeout
 assert(speech_label.visible_characters>0 and speech_label.visible_characters<speech_text.length(),"Dialogue must reveal letters gradually")
 await snapshot("speech-typing-screen")
 var shown=speech_revealed
 refresh()
 assert(speech_revealed>=shown and speech_label.visible_characters>0,"Refreshing the same conversation must preserve reveal progress")
 var panel=stage.get_node("InspectionPanel")
 for label in panel.find_children("*","Label",true,false):
  assert(label.text!="ОСМОТР" and not label.text.begins_with("Предлагает:") and not label.text.begins_with("Просит:"),"Inspection must not repeat obvious headings or the spoken offer")
 for label in stage.find_children("*","Label",true,false):
  assert(not label.text.begins_with("ДЕНЬ ") and not label.text.contains("Гости ") and not label.text.begins_with("Нед. "),"The old date, guest and tribute HUD must be absent")
 var body=stage.get_node("DialoguePaper/DialogueBody")
 await ui_click(body.get_global_transform_with_canvas()*(body.size*0.5))
 assert(speech_label.visible_characters==-1,"Clicking the dialogue must reveal the rest without advancing the deal")
 price_picker.value=100
 var expected_price=100
 var previous_right=-INF
 for step in price_picker.step_buttons:
  var bounds=step.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,step.size)
  var picker_bounds=price_picker.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,price_picker.size)
  assert(picker_bounds.encloses(bounds) and bounds.position.x>=previous_right,"Price buttons must fit in one mirrored row without overlap")
  previous_right=bounds.end.x
  await ui_click(step.get_global_transform_with_canvas()*(step.size*0.5))
  expected_price+=preload("res://scripts/price_picker.gd").STEPS[price_picker.step_buttons.find(step)]
  assert(price_picker.value==expected_price,"Each price step must change the displayed amount by its own value")
 price_picker.value=1
 assert(price_picker.step_buttons[0].disabled and price_picker.step_buttons[3].disabled,"Price decreases must stop at one coin")
 price_picker.value=9999
 assert(price_picker.step_buttons[4].disabled and price_picker.step_buttons[7].disabled,"Price increases must stop at the upper limit")
 price_picker.value=26
 assert(panel.find_children("*","LineEdit",true,false).is_empty(),"Bargaining must use a number and buttons, without a text input")
 print("PRICE_PICKER_OK: mirrored eight-button row, exact step values, readable amount and safe bounds")
 await snapshot("spoken-price-screen")
 var calendar=stage.get_node("ShopCalendar")
 assert(calendar.day==game.day,"The shelf calendar must show the current day")
 await ui_click(calendar.get_global_transform_with_canvas()*(calendar.size*0.5))
 assert(is_instance_valid(overlay) and overlay.find_child("CalendarMonth",true,false)!=null,"The calendar must open an interactive month view")
 await snapshot("calendar-screen")
 close_modal()
 game.day=31
 refresh()
 assert(stage.get_node("ShopCalendar").day==31 and ShopCalendar.month_day(31)==1,"The calendar must advance into the next month")
 speech_animations=false
 game.day=before_day
 game.visitor=before_visitor
 dialogue=old_dialogue
 selected_trade_uid=old_selected
 refresh()
 await get_tree().process_frame
 print("SPEECH_CALENDAR_OK: exact spoken offer, gradual reveal, click completion, stable refresh, shelf date and no status HUD")

func check_native_display():
 if DisplayServer.get_name()=="headless":
  return
 var frame = get_viewport().get_texture().get_image()
 var window_size = DisplayServer.window_get_size()
 assert(frame.get_size()==window_size,"Framebuffer must match the physical window, never800x500")
 if test_window_size!=Vector2i.ZERO:
  assert(window_size==test_window_size,"Requested window size was not applied")
 if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
  assert(window_size==DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()),"Fullscreen must use the monitor's native resolution")
 assert(get_window().content_scale_mode==Window.CONTENT_SCALE_MODE_DISABLED,"No low-resolution frame stretching")
 assert(position==Vector2.ZERO and (layout_size*scale).is_equal_approx(Vector2(window_size)),"Scene must fill the full native framebuffer, without pillarboxes")
 var background=stage.get_node("ShopBackground").art
 var background_rect=background.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,background.size)
 assert(background_rect.encloses(Rect2(Vector2.ZERO,Vector2(window_size))),"Shop background must cover every edge of the display")
 assert(texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"Pixel sprites require nearest filtering")
 assert(body_font.antialiasing==TextServer.FONT_ANTIALIASING_NONE,"Pixel font must stay sharp")
 for letter in "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя0123456789":
  assert(body_font.has_char(letter.unicode_at(0)),"Russian text must use the selected font, not mixed fallback glyphs")
 var normal_width=body_font.get_string_size("Н",HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
 for letter in "ОПМ":
  assert(is_equal_approx(body_font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x,normal_width),"O must have a balanced letter width")
 print("NATIVE_DISPLAY_OK: %dx%d, no frame upscale, nearest sprites" % [frame.get_width(),frame.get_height()])

func check_shop_detail():
 var background=stage.get_node("ShopBackground")
 assert(background.source_texture.get_size()==Vector2(1536,1024),"Shop must use the original detailed background")
 for index in range(10):
  var prop=stage.get_node("WorldObject%d" % index).get_child(0)
  assert(prop.source_texture.atlas.get_size()==Vector2(1536,1152),"Interior props must use the native-detail atlas")
  assert(maxf(prop.source_texture.region.size.x,prop.source_texture.region.size.y)>128,"Props must not enlarge the old64px cutouts")
 var before=visual_settings.overrides.duplicate(true)
 visual_settings.set_pitch("shop",1)
 await snapshot("shop-detail-screen")
 var detailed_size=background.raster_size
 assert(background.screen_pitch==1,"Minimum pixelation must retain full-screen detail")
 visual_settings.set_pitch("shop",4)
 await snapshot("shop-pixelated-screen")
 assert(background.raster_size.x<detailed_size.x/3 and background.raster_size.y<detailed_size.y/3,"Pixelation must reduce the detailed source at runtime")
 check_density_nodes(self)
 visual_settings.overrides=before
 await get_tree().process_frame
 await get_tree().process_frame
 print("SHOP_DETAIL_OK: original1536x1024 background and native prop cutouts, adjustable runtime pixelation")

func check_book_density():
 var visitor_before=game.visitor.duplicate(true)
 var stock_before=game.stock.duplicate(true)
 var book=game.clean_item("book")
 game.visitor.item=book
 game.visitor.offers=[{"item":book,"offer":96,"limit":70,"patience":3,"turns":0}]
 game.layout_offers()
 game.stock=[game.clean_item("book")]
 game.ensure_layout()
 selected_trade_uid=book.uid
 refresh()
 await snapshot("book-density-screen")
 check_density_nodes(self)
 game.visitor=visitor_before
 game.stock=stock_before
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 print("BOOK_DENSITY_OK: world, inspection, counter, storage respect their chosen screen-pixel pitches")

func check_density_nodes(node: Node):
 if node.get_script()==preload("res://scripts/pixel_sprite.gd"):
  var pitch=visual_settings.pitch(node.pixel_group,int(get_viewport().get_meta("art_pixel_pitch")))
  assert(node.screen_pitch==pitch,"Sprite does not respect its independent pixel setting")
  var transform=node.art.get_global_transform_with_canvas()
  var expected_size=Vector2(node.raster_size)*pitch
  assert((node.art.size*transform.get_scale()).is_equal_approx(expected_size),"Art must use whole physical pixel blocks")
  assert((transform.origin/float(pitch)).is_equal_approx((transform.origin/float(pitch)).round()),"Art pixels must align to one shared screen grid")
 for child in node.get_children():
  check_density_nodes(child)

func check_all_inspection_views():
 var visitor_before=game.visitor.duplicate(true)
 var frames: Dictionary={}
 for definition in Catalog.all_items():
  var item=game.clean_item(definition.id)
  game.visitor.type="seller"
  game.visitor.item=item
  game.visitor.offer=definition.value
  game.visitor.offers=[{"item":item,"offer":definition.value,"limit":definition.value,"patience":3,"turns":0}]
  game.layout_offers()
  selected_trade_uid=item.uid
  refresh()
  await get_tree().process_frame
  await get_tree().process_frame
  var table=stage.get_node("InspectionPanel/LinenInspectionTable")
  var view=table.get_node("InspectionItem")
  assert(view.large and view.on_table and view.pixel_layer.contact_shadow,"Every item must use the overhead table")
  assert(view.pixel_layer.source_texture.region.size==Vector2(192,192),"Inspection must use the detailed view, not enlarge the inventory icon")
  var cloth_area=table.get_global_transform_with_canvas()*Rect2(table.size*0.12,table.size*0.76)
  var visible=view.picture.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,view.picture.size)
  frames[definition.id]={"zoom":table.camera_zoom,"length":table.relative_length,"item":view.size.x/table.size.x,"crop":table.surface_region,"surface":table.get_node("InspectionCloth").source_texture}
  assert(is_equal_approx(view.size.x/table.size.x,.70*table.relative_length*table.camera_zoom),"The item and cloth camera must use the same magnification: "+definition.id)
  if table.camera_zoom>1.01:
   assert(frames[definition.id].surface is AtlasTexture,"Magnified inspections must crop the detailed cloth, not enlarge only the item")
   assert(is_equal_approx(table.surface_region.size.x*table.camera_zoom,frames[definition.id].surface.atlas.get_width()),"Cloth crop must match the camera's magnification")
  if DisplayServer.get_name()!="headless":
   assert(cloth_area.encloses(visible.grow(2)),"Inspected item protrudes beyond the cloth: "+definition.id)
  if definition.id in ["axe","ring","coins","dagger","chalice","book","bottle","soup","mead"]:
   await snapshot("overhead-%s-screen" % definition.id)
 assert(frames.axe.zoom==1.0 and is_equal_approx(frames.axe.item,.70),"Keep the approved axe and cloth framing")
 assert(frames.ring.zoom>4.0 and frames.ring.length<frames.axe.length*.12 and frames.ring.item<frames.axe.item*.65,"A ring must stay physically small while receiving a closer camera")
 assert(frames.coins.zoom>frames.chalice.zoom and frames.salve.zoom>frames.axe.zoom,"Other small goods must also be examined closer")
 game.visitor=visitor_before
 selected_trade_uid=""
 refresh()
 await get_tree().process_frame
 print("ALL_OVERHEAD_VIEWS_OK: 28 items, proportional object sizes and shared cloth camera, intact silhouettes")

func opaque_item_point(place: Control,body: RigidBody2D,fraction: Vector2=Vector2(.5,.5)) -> Vector2:
 var image: Image=body.geometry.image
 var centre=Vector2(image.get_size())*.5
 var goal=Vector2(image.get_size())*fraction
 var closest=Vector2.ZERO
 var distance=INF
 for y in range(image.get_height()):
  for x in range(image.get_width()):
   if image.get_pixel(x,y).a>=.5 and Vector2(x,y).distance_squared_to(goal)<distance:
    closest=(Vector2(x+.5,y+.5)-centre)*body.geometry.factor
    distance=Vector2(x,y).distance_squared_to(goal)
 return place.get_global_transform_with_canvas()*(body.position+closest.rotated(body.rotation))

func ui_move_physical(source: Control,uid: String,target: Control,local: Vector2,turn: bool=false):
 var body=source.bodies[uid]
 body.freeze=true
 var start=opaque_item_point(source,body)
 var finish=target.get_global_transform_with_canvas()*local
 var motion=InputEventMouseMotion.new()
 motion.position=start
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 var press=InputEventMouseButton.new()
 press.button_index=MOUSE_BUTTON_LEFT
 press.pressed=true
 press.button_mask=MOUSE_BUTTON_MASK_LEFT
 press.position=start
 get_viewport().push_input(press,true)
 await get_tree().process_frame
 var move=InputEventMouseMotion.new()
 move.position=finish
 move.relative=finish-start
 move.button_mask=MOUSE_BUTTON_MASK_LEFT
 get_viewport().push_input(move,true)
 await get_tree().process_frame
 assert(not carried.is_empty(),"A physical item must follow a real mouse drag")
 if turn:
  var key=InputEventKey.new()
  key.keycode=KEY_R
  key.pressed=true
  get_viewport().push_input(key,true)
  await get_tree().process_frame
  assert(absf(carry_angle-float(carried.angle)-PI*.5)<.01,"R must rotate the held texture and collision shape together")
 var release=InputEventMouseButton.new()
 release.button_index=MOUSE_BUTTON_LEFT
 release.position=finish
 get_viewport().push_input(release,true)
 await get_tree().process_frame
 await get_tree().process_frame
 assert(carried.is_empty(),"Mouse release must restore physics and remove the carried preview")

func check_held_gravity(uid: String):
 var body=shelf_place.bodies[uid]
 body.freeze=true
 body.position=shelf_place.size*Vector2(.5,.2)
 body.rotation=0
 body.angular_velocity=0
 var start=opaque_item_point(shelf_place,body,Vector2(.05,.95))
 var grip=body.to_local(shelf_place.get_global_transform_with_canvas().affine_inverse()*start)
 body.rotation=-(Vector2(body.geometry.centre_of_mass)-grip).angle()
 start=opaque_item_point(shelf_place,body,Vector2(.05,.95))
 var finish=counter_place.get_global_transform_with_canvas()*(counter_place.size*Vector2(.55,.58))
 var motion=InputEventMouseMotion.new()
 motion.position=start
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 var press=InputEventMouseButton.new()
 press.button_index=MOUSE_BUTTON_LEFT
 press.button_mask=MOUSE_BUTTON_MASK_LEFT
 press.pressed=true
 press.position=start
 get_viewport().push_input(press,true)
 await get_tree().process_frame
 motion=InputEventMouseMotion.new()
 motion.position=finish
 motion.button_mask=MOUSE_BUTTON_MASK_LEFT
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 assert(not carried.is_empty(),"Picking up an axe by the handle must start a physical hold")
 var initial=carry_angle
 await get_tree().create_timer(2.1).timeout
 var transform=carry_preview.get_global_transform_with_canvas()
 var actual_pin=transform*(carry_preview.size*.5+Vector2(carried.grab))
 var actual_centre=transform*(carry_preview.size*.5+Vector2(body.geometry.centre_of_mass))
 assert(actual_pin.distance_to(carry_point)<.5,"The clicked point must stay exactly under the cursor throughout swinging")
 assert((actual_centre-actual_pin).normalized().dot(Vector2.DOWN)>.96 and absf(carry_angle-initial)>.5,"The horizontal axe must swing down and hang blade-first below its handle grip")
 await snapshot("held-axe-gravity-screen")
 var release=InputEventMouseButton.new()
 release.button_index=MOUSE_BUTTON_LEFT
 release.position=finish
 get_viewport().push_input(release,true)
 await get_tree().process_frame
 assert(carried.is_empty() and counter_place.bodies.has(uid) and not shelf_place.bodies.has(uid),"Releasing a swinging axe must restore its real body on the counter")
 assert(counter_place.bodies[uid].visible and not counter_place.bodies[uid].freeze,"Released goods must resume gravity and collisions")
 print("HELD_GRAVITY_UI_OK: real handle click, off-centre swing, exact cursor pin, blade down, physical release")

func check_alcove_storage():
 var before_game=game
 var old_selected=selected_trade_uid
 var old_bounds=visual_settings.show_physics_bounds
 game=Economy.new(386)
 game.start(true)
 var bow=game.clean_item("crossbow")
 var bottle=game.clean_item("bottle")
 var ring=game.clean_item("ring")
 bow.location="counter"
 bottle.location="counter"
 ring.location="alcove"
 ring.physics_x=.8
 ring.physics_y=.3
 game.stock=[bow,bottle,ring]
 game.visitor={}
 selected_trade_uid=""
 refresh()
 await get_tree().physics_frame
 await get_tree().process_frame
 verify_item_debug(alcove_place.walls.size()==4 and not is_instance_valid(alcove_place.middle),"The right recess must be a single full-height bay with four retaining walls")
 await ui_move_physical(counter_place,bow.uid,alcove_place,alcove_place.size*Vector2(.4,.32))
 verify_item_debug(bow.location=="alcove" and alcove_place.bodies.has(bow.uid) and not counter_place.bodies.has(bow.uid),"A real purchased item must transfer from the counter into the recess")
 var body=alcove_place.bodies[bow.uid]
 var start_y=body.position.y
 await get_tree().create_timer(.7).timeout
 verify_item_debug(body.position.y>start_y+8 and body.position.y<alcove_place.size.y,"Recess goods must fall and rest on its real floor")
 body.linear_velocity=Vector2(1800,0)
 body.sleeping=false
 await get_tree().create_timer(.35).timeout
 verify_item_debug(body.position.x>0 and body.position.x<alcove_place.size.x,"The recess side walls must keep thrown items inside")
 await ui_move_physical(counter_place,bottle.uid,alcove_place,alcove_place.size*Vector2(.7,.35))
 await ui_move_physical(alcove_place,bottle.uid,shelf_place,shelf_place.size*Vector2(.35,.7))
 verify_item_debug(bottle.location=="shelf" and shelf_place.bodies.has(bottle.uid),"Items must move from the recess back to the central shelves")
 await ui_move_physical(shelf_place,bottle.uid,alcove_place,alcove_place.size*Vector2(.72,.35))
 alcove_place.bodies[ring.uid].freeze=true
 # Keep the small test target clear of the persistent footer at the bay floor.
 alcove_place.bodies[ring.uid].position=alcove_place.size*Vector2(.65,.25)
 await ui_click(opaque_item_point(alcove_place,alcove_place.bodies[ring.uid]))
 verify_item_debug(is_instance_valid(overlay),"Clicking a stored recess item must still open inspection")
 close_modal()
 var batch=[game.clean_item("relic")]
 var placed=reserve_storage_batch(batch)
 verify_item_debug(placed and batch[0].location=="alcove","Production must use the tall recess when an item cannot fit the short central bays")
 game.stock.append_array(batch)
 synchronize_debug_goods()
 var impossible: Array=[]
 for i in range(12):
  impossible.append(game.clean_item("relic"))
 var rejected=not reserve_storage_batch(impossible)
 verify_item_debug(rejected and impossible.all(func(item): return not item.has("location")),"A batch that does not fit both storage areas must stay pending without partial moves")
 var path="user://alcove-roundtrip-test.json"
 var saved=game.save_to(path)
 var restored=Economy.new(1)
 var loaded=restored.load_from(path)
 verify_item_debug(saved and loaded and restored.stock.filter(func(item): return item.get("location","")=="alcove").size()==game.stock.size(),"Recess location and all possessions must survive saving and loading")
 DirAccess.remove_absolute(path)
 visual_settings.show_physics_bounds=true
 await snapshot("right-storage-screen")
 game=before_game
 selected_trade_uid=old_selected
 visual_settings.show_physics_bounds=old_bounds
 refresh()
 print("ALCOVE_STORAGE_OK: full-height art/bounds, gravity, walls, transfers, inspection, atomic production placement and save/load")

func check_repeated_drag():
 var before_game=game
 game=Economy.new(825)
 game.start(true)
 var ring=game.clean_item("ring")
 ring.location="alcove"
 ring.physics_x=.25
 ring.physics_y=.4
 ring.physics_angle=0.0
 ring.physics_spin=0.0
 game.stock=[ring]
 game.visitor={}
 selected_trade_uid=""
 refresh()
 await get_tree().physics_frame
 await get_tree().process_frame
 for fraction in [.75,.25,.72,.28,.68,.32]:
  var body=alcove_place.bodies[ring.uid]
  var start=opaque_item_point(alcove_place,body)
  var target=alcove_place.get_global_transform_with_canvas()*(alcove_place.size*Vector2(fraction,.45))
  var motion=InputEventMouseMotion.new()
  motion.position=start
  get_viewport().push_input(motion,true)
  await get_tree().process_frame
  var press=InputEventMouseButton.new()
  press.button_index=MOUSE_BUTTON_LEFT
  press.button_mask=MOUSE_BUTTON_MASK_LEFT
  press.pressed=true
  press.position=start
  get_viewport().push_input(press,true)
  await get_tree().process_frame
  motion=InputEventMouseMotion.new()
  motion.position=target
  motion.button_mask=MOUSE_BUTTON_MASK_LEFT
  get_viewport().push_input(motion,true)
  await get_tree().process_frame
  verify_item_debug(not carried.is_empty(),"A rapid next pickup must grab the newly dropped body")
  await get_tree().physics_frame
  await get_tree().physics_frame
  var expected=alcove_place.get_global_transform_with_canvas().affine_inverse()*target-Vector2(carried.grab).rotated(carry_angle)
  var release=InputEventMouseButton.new()
  release.button_index=MOUSE_BUTTON_LEFT
  release.position=target
  get_viewport().push_input(release,true)
  await get_tree().physics_frame
  await get_tree().process_frame
  await get_tree().physics_frame
  var distance=alcove_place.bodies[ring.uid].position.distance_to(expected)
  print("REPEAT_DRAG_DISTANCE: ",fraction," -> ",distance)
  verify_item_debug(distance<18,"Repeated drag must keep its new drop position instead of teleporting back")
 game=before_game
 refresh()
 print("REPEATED_DRAG_OK: six immediate consecutive pickup/drop cycles without a stale pose")

func check_physical_storage():
 var before_game=game
 var old_dialogue=dialogue
 var old_selected=selected_trade_uid
 game=Economy.new(941)
 game.start(true)
 game.stock=[]
 var axe=game.clean_item("axe")
 var ring=game.clean_item("ring")
 var book=game.clean_item("book")
 for item in [axe,ring,book]:
  item.location="shelf"
  item.physics_angle=.12
  item.physics_spin=1.2
  item.physics_x=.20 if item==axe else (.80 if item==ring else .50)
  item.physics_y=.20 if item!=book else .69
 game.stock=[axe,ring,book]
 game.visitor={}
 selected_trade_uid=""
 dialogue=""
 refresh()
 await get_tree().physics_frame
 var initial=shelf_place.bodies[axe.uid].position
 assert(is_instance_valid(shelf_place.middle) and shelf_place.middle.get_child(0).one_way_collision,"The central divider must be a one-way physical platform")
 await get_tree().create_timer(.9).timeout
 var axe_body=shelf_place.bodies[axe.uid]
 assert(axe_body.position.y>initial.y+2,"Shelf goods must really fall under gravity")
 assert(axe_body.position.y<shelf_place.size.y*.46,"The upper shelf platform must hold a falling item")
 var ring_body=shelf_place.bodies[ring.uid]
 ring_body.release_at(Vector2(shelf_place.size.x*.84,shelf_place.size.y*.70),0,Vector2(0,-450),0)
 await get_tree().create_timer(.22).timeout
 assert(ring_body.position.y<shelf_place.size.y*.46,"An item rising from below must pass through the divider")
 await get_tree().create_timer(.85).timeout
 assert(ring_body.position.y<shelf_place.size.y*.46 and absf(ring_body.linear_velocity.y)<20,"The same platform must catch the item from above")
 axe_body.linear_velocity=Vector2(1500,0)
 axe_body.sleeping=false
 await get_tree().create_timer(.35).timeout
 assert(axe_body.position.x>0 and axe_body.position.x<shelf_place.size.x,"Invisible side walls must retain thrown goods")
 var coins=game.clean_item("coins")
 coins.location="shelf"
 coins.physics_x=shelf_place.bodies[book.uid].position.x/shelf_place.size.x
 coins.physics_y=.58
 coins.physics_angle=0.0
 game.stock.append(coins)
 refresh()
 await get_tree().create_timer(.8).timeout
 assert(shelf_place.bodies[coins.uid].position.y<shelf_place.bodies[book.uid].position.y-8,"Falling goods must pile onto other texture contours instead of passing through them")
 await snapshot("physical-shelves-screen")
 # A seller's sold item stays physically on the counter, with ownership changed.
 var offered=game.clean_item("dagger")
 game.visitor={"type":"seller","person":0,"offers":[{"item":offered,"offer":30,"limit":20,"patience":3,"turns":0}]}
 game.layout_offers()
 game.select_offer(offered.uid)
 refresh()
 await get_tree().create_timer(.6).timeout
 var offered_body=counter_place.bodies[offered.uid]
 offered_body.linear_velocity=Vector2(-1200,0)
 offered_body.sleeping=false
 await get_tree().create_timer(.25).timeout
 assert(offered_body.position.x>0 and offered_body.position.x<counter_place.size.x,"The counter must also have invisible retaining walls")
 offered_body.freeze=true
 await ui_click(opaque_item_point(counter_place,offered_body))
 assert(selected_trade_uid==offered.uid and stage.has_node("InspectionPanel"),"Counter goods must remain clickable for inspection")
 price_picker.value=30
 await ui_click(stage.find_child("NegotiatePrice",true,false).get_global_rect().get_center())
 assert(game.visitor.is_empty() and counter_place.bodies.has(offered.uid) and not shelf_place.bodies.has(offered.uid),"A purchased item must stay on the counter until the player moves it")
 assert(counter_place.bodies[offered.uid].owned,"Buying must change ownership without changing the physical instance")
 await snapshot("physical-purchased-counter-screen")
 await ui_move_physical(counter_place,offered.uid,shelf_place,Vector2(shelf_place.size.x*.40,shelf_place.size.y*.65),true)
 assert(shelf_place.bodies.has(offered.uid) and not counter_place.bodies.has(offered.uid),"The player must be able to move purchased goods onto the actual shelves")
 var saved: Dictionary={}
 for item in game.stock:
  if item.uid==offered.uid:
   saved=item
 assert(saved.location=="shelf" and saved.has("physics_angle"),"Physical location and free angle must be part of the saved instance")
 var path="user://physics-ui-roundtrip.json"
 persist()
 assert(game.save_to(path),"Physical save must succeed")
 var restored=Economy.new(1)
 assert(restored.load_from(path),"Physical save must load")
 assert(restored.stock.size()==game.stock.size(),"Physics migration/save must preserve all possessions")
 for item in restored.stock:
  if item.uid==saved.uid:
   assert(item.location==saved.location and is_equal_approx(float(item.physics_angle),float(saved.physics_angle)),"Location and exact free angle must survive loading")
 DirAccess.remove_absolute(path)
 assert(Vector2(counter_place.viewport.size).is_equal_approx((counter_place.size*scale).round()),"Physics must render at native pixels, not upscale a low-resolution viewport")
 await check_held_gravity(axe.uid)
 game=before_game
 dialogue=old_dialogue
 selected_trade_uid=old_selected
 refresh()
 await get_tree().process_frame
 print("PHYSICAL_STORAGE_OK: gravity, rotation, exact alpha bodies, one-way platform, walls, click inspection, persistent counter purchase and cross-place drag/save")
