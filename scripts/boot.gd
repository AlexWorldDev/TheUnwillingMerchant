extends Control
## Supplied animated opening, then a live menu with the same composition.
const SHOP_SCENE="res://scenes/shop.tscn"
const SAVE_PATH="user://sorochiy_dvor.json"
const TEST_SAVE_PATH="user://boot-flow-test.json"
const MENU_CONFIG="user://menu_settings.cfg"
const VisualSettings=preload("res://scripts/visual_settings.gd")
const GOLD=Color("ddb267")
const CREAM=Color("f4ead3")
const QUIET=Color("cec9bc")
const WORDS={
 "en":{"continue":"Continue","new":"New Game","settings":"Settings","quit":"Quit","fullscreen":"Fullscreen","volume":"Sound volume","pixels":"Pixel size","back":"Back","reset":"Defaults","replace":"Start a new story?","warning":"This will replace your current progress.","cancel":"Cancel","start":"Start","loading":"Opening the shop…","language":"Main-menu language"},
 "ru":{"continue":"Продолжить","new":"Новая игра","settings":"Настройки","quit":"Выход","fullscreen":"Полный экран","volume":"Громкость звука","pixels":"Размер пикселя","back":"Назад","reset":"По умолчанию","replace":"Начать новую историю?","warning":"Текущий прогресс будет заменён новым сохранением.","cancel":"Отмена","start":"Начать","loading":"Открываем лавку…","language":"Язык главного меню"}}
var phase: String="intro"
var language: String="en"
var volume: float=1.0
var fullscreen: bool=true
var windowed_size=Vector2i(1280,720)
var isolated: bool=false
var save_path: String=SAVE_PATH
var graphics=VisualSettings.new()
var ui_font: SystemFont
var regular: FontFile
var bold: FontFile
var background: TextureRect
var menu: Control
var content: Control
var video: TextureRect
var curtain: ColorRect
var dialog: Control
var buttons: Dictionary={}
var busy: bool=false
var has_save: bool=false
var load_started: bool=false
var load_progress: Array=[]
var elapsed: float=0.0

func _ready():
 var args=OS.get_cmdline_user_args()
 isolated="--boot-test" in args or "--ui-test" in args or "--manual-test" in args
 if "--boot-test" in args:
  save_path=TEST_SAVE_PATH
 for arg in args:
  if arg.begins_with("--test-window=") and isolated:
   var dimensions=arg.trim_prefix("--test-window=").split("x")
   get_window().mode=Window.MODE_WINDOWED
   windowed_size=Vector2i(int(dimensions[0]),int(dimensions[1]))
   get_window().size=windowed_size
 if ("--ui-test" in args or "--manual-test" in args) and not "--boot-test" in args:
  get_tree().change_scene_to_file.call_deferred(SHOP_SCENE)
  return
 get_window().title="The Unwilling Merchant"
 graphics.persistent=not isolated
 graphics.load_settings()
 load_menu_settings()
 if not isolated:
  set_fullscreen(fullscreen)
 ui_font=SystemFont.new()
 ui_font.font_names=PackedStringArray(["Segoe UI","Noto Sans"])
 regular=load("res://assets/georgia.ttf")
 bold=load("res://assets/georgiab.ttf")
 var theme_value=Theme.new()
 theme_value.default_font=ui_font
 theme_value.default_font_size=21
 theme=theme_value
 clip_contents=true
 mouse_filter=Control.MOUSE_FILTER_STOP
 menu=Control.new()
 menu.name="MainMenu"
 menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(menu)
 background=TextureRect.new()
 background.texture=load("res://assets/detail/shop-right-storage.png")
 background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 background.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 background.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 background.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var material=ShaderMaterial.new()
 material.shader=preload("res://scripts/menu_background.gdshader")
 background.material=material
 menu.add_child(background)
 build_menu()
 video=preload("res://scripts/intro_native.gd").new()
 video.host=self
 video.name="OpeningFilm"
 video.mouse_filter=Control.MOUSE_FILTER_IGNORE
 video.finished.connect(finish_intro)
 add_child(video)
 curtain=ColorRect.new()
 curtain.name="Transition"
 curtain.color=Color.BLACK
 curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
 curtain.modulate.a=0
 curtain.z_index=100
 add_child(curtain)
 resized.connect(fit_display)
 fit_display()
 load_started=ResourceLoader.load_threaded_request(SHOP_SCENE)==OK
 var skip=bool(get_tree().get_meta("skip_startup_intro",false))
 if get_tree().has_meta("skip_startup_intro"):
  get_tree().remove_meta("skip_startup_intro")
 if skip:
  phase="menu"
  video.hide()
  menu.modulate.a=1
 else:
  menu.modulate.a=0
  video.play()
 if "--boot-test" in args and not get_tree().root.has_node("BootFlowChecks"):
  var checks=preload("res://scripts/boot_checks.gd").new()
  checks.boot=self
  get_tree().root.add_child.call_deferred(checks)

func word(key: String) -> String:
 return WORDS[language][key]

func label(parent: Control,words: String,rect: Rect2,font_size: int,color: Color=CREAM,font: Font=null,wrap: bool=false) -> Label:
 var node=Label.new()
 # Wrapping must be set before text enters the tree. Otherwise its original
 # single-line minimum width can expand the rectangle beyond the dialog.
 node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
 node.text=words
 node.position=rect.position
 node.size=rect.size
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 node.add_theme_color_override("font_color",color)
 node.add_theme_font_size_override("font_size",font_size)
 if font!=null:
  node.add_theme_font_override("font",font)
 parent.add_child(node)
 return node

func flat_style(selected: bool=false,hover: bool=false) -> StyleBoxFlat:
 var style=StyleBoxFlat.new()
 style.bg_color=Color(GOLD,.085 if selected else (.055 if hover else 0.0))
 style.border_color=Color(GOLD,.37 if selected or hover else 0)
 style.set_border_width_all(1 if selected or hover else 0)
 style.set_corner_radius_all(3)
 return style

func action(parent: Control,caption: String,rect: Rect2,callback: Callable,selected: bool=false) -> Button:
 var button=Button.new()
 button.text=caption
 button.position=rect.position
 button.size=rect.size
 button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 button.add_theme_font_size_override("font_size",21)
 button.add_theme_color_override("font_color",GOLD if selected else QUIET)
 button.add_theme_color_override("font_hover_color",GOLD)
 button.add_theme_color_override("font_pressed_color",CREAM)
 button.add_theme_stylebox_override("normal",flat_style(selected))
 button.add_theme_stylebox_override("hover",flat_style(true,true))
 button.add_theme_stylebox_override("pressed",flat_style(true,true))
 button.add_theme_stylebox_override("focus",flat_style(false,true))
 button.pressed.connect(callback)
 parent.add_child(button)
 return button

func build_menu():
 if is_instance_valid(content):
  menu.remove_child(content)
  content.queue_free()
 buttons.clear()
 content=Control.new()
 content.name="MenuActions"
 content.size=Vector2(960,540)
 content.mouse_filter=Control.MOUSE_FILTER_IGNORE
 menu.add_child(content)
 has_save=valid_save()
 var presents=label(content,"A W D  P R E S E N T S",Rect2(141,69,288,22),8,Color("b1a07e"))
 presents.name="Presents"
 var title_group=Control.new()
 title_group.name="TitleCluster"
 title_group.position=Vector2(285,143)
 title_group.mouse_filter=Control.MOUSE_FILTER_IGNORE
 content.add_child(title_group)
 presents.reparent(title_group)
 presents.position=Vector2(141,69)-title_group.position
 label(title_group,"The Unwilling",Rect2(-204,-38,408,43),28,CREAM,regular)
 label(title_group,"Merchant",Rect2(-225,-10,450,80),60,GOLD,bold)
 var ornament=Control.new()
 ornament.set_script(preload("res://scripts/menu_ornament.gd"))
 ornament.position=Vector2(0,79)
 title_group.add_child(ornament)
 var entries=["continue","new","settings","quit"] if has_save else ["new","settings","quit"]
 for i in range(entries.size()):
  var key: String=entries[i]
  var y=(283+i*48) if has_save else (310+i*53)
  var callback: Callable
  match key:
   "continue": callback=func(): launch("continue")
   "new": callback=request_new_game
   "settings": callback=open_settings
   "quit": callback=quit_game
  var button=action(content,word(key),Rect2(141,y-22,288,44),callback,i==0)
  button.name="Menu_"+key
  buttons[key]=button
  if i==0:
   label(button,"›",Rect2(12,0,22,44),23,GOLD)
 var en=action(content,"ENGLISH",Rect2(206,473,80,30),func(): choose_language("en"))
 en.name="LanguageEnglish"
 en.add_theme_font_size_override("font_size",10)
 en.tooltip_text=word("language")
 label(content,"/",Rect2(283,473,12,30),10,Color("a7a191"))
 var ru=action(content,"РУССКИЙ",Rect2(294,473,78,30),func(): choose_language("ru"))
 ru.name="LanguageRussian"
 ru.add_theme_font_size_override("font_size",10)
 ru.tooltip_text=word("language")
 label(content,"AWD × Codex",Rect2(814,502,128,24),11,Color("9f9889"))
 if is_inside_tree():
  fit_display()

func fit_display():
 if not is_instance_valid(menu):
  return
 var native=get_viewport_rect().size
 menu.size=native
 background.position=-native*.0125
 background.size=native*1.025
 var factor=minf(native.x/960.0,native.y/540.0)
 content.scale=Vector2.ONE*factor
 content.position=(native-content.size*factor)*.5
 ui_font.oversampling=factor
 regular.oversampling=factor
 bold.oversampling=factor
 if is_instance_valid(video):
  var cover=maxf(native.x/960.0,native.y/540.0)
  video.size=Vector2(960,540)*cover
  video.position=(native-video.size)*.5
 if is_instance_valid(curtain):
  curtain.size=native

func finish_intro():
 if phase!="intro" or busy:
  return
 busy=true
 phase="menu_transition"
 menu.modulate.a=0
 var tween=create_tween().set_parallel(true)
 tween.tween_property(menu,"modulate:a",1.0,.4)
 tween.tween_property(video,"modulate:a",0.0,.4)
 await tween.finished
 video.stop()
 video.hide()
 phase="menu"
 busy=false

func choose_language(value: String):
 if phase!="menu" or busy:
  return
 close_dialog()
 language=value
 save_menu_settings()
 build_menu()

func dialog_panel(title: String) -> Control:
 close_dialog()
 dialog=Panel.new()
 dialog.name="MenuDialog"
 dialog.position=Vector2(490,65)
 dialog.size=Vector2(420,430)
 dialog.clip_contents=true
 dialog.mouse_filter=Control.MOUSE_FILTER_STOP
 var style=StyleBoxFlat.new()
 style.bg_color=Color(.055,.045,.035,.97)
 style.border_color=Color(GOLD,.45)
 style.set_border_width_all(1)
 style.set_corner_radius_all(4)
 dialog.add_theme_stylebox_override("panel",style)
 content.add_child(dialog)
 label(dialog,title,Rect2(20,16,380,34),24,GOLD,regular)
 return dialog

func close_dialog():
 if is_instance_valid(dialog):
  dialog.get_parent().remove_child(dialog)
  dialog.queue_free()
 dialog=null

func open_settings():
 if phase!="menu" or busy:
  return
 var panel=dialog_panel(word("settings"))
 panel.name="MenuSettings"
 var screen=CheckBox.new()
 screen.name="Fullscreen"
 screen.text=word("fullscreen")
 screen.position=Vector2(22,62)
 screen.size=Vector2(376,30)
 screen.add_theme_font_size_override("font_size",17)
 screen.button_pressed=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
 screen.toggled.connect(func(value): set_fullscreen(value); save_menu_settings())
 panel.add_child(screen)
 label(panel,word("volume"),Rect2(22,100,183,26),16,QUIET).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var sound=HSlider.new()
 sound.name="SoundVolume"
 sound.position=Vector2(214,102)
 sound.size=Vector2(182,26)
 sound.min_value=0
 sound.max_value=100
 sound.value=volume*100
 sound.value_changed.connect(func(value): volume=value/100.0; apply_audio(); save_menu_settings())
 panel.add_child(sound)
 var names=["Лавка и интерьер","Столик и ткань","Предмет при осмотре","Покупатели","Полки и товары","Стойка и товары"] if language=="ru" else ["Shop and interior","Cloth","Inspected item","Visitors","Shelves and goods","Counter and goods"]
 for i in range(6):
  var group: String=VisualSettings.GROUPS[i]
  var y=148+i*34
  label(panel,names[i],Rect2(22,y,192,29),15,QUIET).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
  var slider=HSlider.new()
  slider.name="MenuPixels_"+group
  slider.position=Vector2(222,y+4)
  slider.size=Vector2(137,25)
  slider.min_value=1
  slider.max_value=8
  slider.step=1
  slider.value=graphics.pitch(group,2)
  panel.add_child(slider)
  var readout=label(panel,str(int(slider.value)),Rect2(366,y,31,27),16,GOLD)
  slider.value_changed.connect(func(value): graphics.set_pitch(group,int(value)); readout.text=str(int(value)); graphics.save_settings())
 action(panel,word("reset"),Rect2(22,377,178,35),func(): graphics.reset(); graphics.save_settings(); volume=1; apply_audio(); save_menu_settings(); open_settings())
 action(panel,word("back"),Rect2(220,377,178,35),close_dialog)

func request_new_game():
 if phase!="menu" or busy:
  return
 if not FileAccess.file_exists(save_path):
  launch("new")
  return
 var panel=dialog_panel(word("replace"))
 panel.name="ConfirmNewGame"
 var warning=label(panel,word("warning"),Rect2(28,91,364,108),19,QUIET,null,true)
 warning.name="NewGameWarning"
 warning.clip_text=true
 var cancel=action(panel,word("cancel"),Rect2(22,252,178,44),close_dialog)
 cancel.name="CancelNewGame"
 var start=action(panel,word("start"),Rect2(220,252,178,44),func(): launch("new"),true)
 start.name="ConfirmStart"

func launch(mode: String):
 if phase!="menu" or busy:
  return
 busy=true
 phase="loading"
 close_dialog()
 for button in buttons.values():
  button.disabled=true
 var text=label(content,word("loading"),Rect2(141,445,288,28),15,GOLD)
 text.name="LoadingNotice"
 var fade=create_tween()
 fade.tween_property(curtain,"modulate:a",1.0,.35)
 await fade.finished
 if load_started:
  while ResourceLoader.load_threaded_get_status(SHOP_SCENE,load_progress)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   await get_tree().process_frame
 var packed=ResourceLoader.load_threaded_get(SHOP_SCENE) if load_started else load(SHOP_SCENE)
 if packed==null:
  curtain.modulate.a=0
  busy=false
  phase="menu"
  build_menu()
  return
 get_tree().set_meta("game_launch_mode",mode)
 get_tree().set_meta("launch_graphics",{"overrides":graphics.overrides.duplicate(),"bounds":graphics.show_physics_bounds,"trade_log":graphics.show_trade_log})
 if isolated:
  get_tree().set_meta("boot_test_save_path",save_path)
 get_tree().change_scene_to_packed(packed)

func valid_save() -> bool:
 if not FileAccess.file_exists(save_path):
  return false
 var json=JSON.new()
 if json.parse(FileAccess.get_file_as_string(save_path))!=OK:
  return false
 return json.data is Dictionary and json.data.get("stock") is Array and json.data.get("reputation") is Dictionary

func set_fullscreen(value: bool):
 fullscreen=value
 if value:
  if get_window().mode==Window.MODE_WINDOWED:
   windowed_size=get_window().size
  get_window().mode=Window.MODE_EXCLUSIVE_FULLSCREEN
 else:
  get_window().mode=Window.MODE_WINDOWED
  get_window().size=windowed_size

func apply_audio():
 AudioServer.set_bus_mute(0,volume<=0)
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,volume)))

func load_menu_settings():
 if not isolated:
  var cfg=ConfigFile.new()
  if cfg.load(MENU_CONFIG)==OK:
   language=str(cfg.get_value("menu","language","en"))
   if not WORDS.has(language):
    language="en"
   volume=clampf(float(cfg.get_value("audio","volume",1.0)),0,1)
   fullscreen=bool(cfg.get_value("display","fullscreen",true))
 apply_audio()

func save_menu_settings():
 if isolated:
  return
 var cfg=ConfigFile.new()
 cfg.set_value("menu","language",language)
 cfg.set_value("audio","volume",volume)
 cfg.set_value("display","fullscreen",fullscreen)
 cfg.save(MENU_CONFIG)

func quit_game():
 if phase=="menu" and not busy:
  get_tree().quit()

func _input(event: InputEvent):
 if phase=="intro" and ((event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)):
  finish_intro()
  get_viewport().set_input_as_handled()
 elif phase=="menu" and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and is_instance_valid(dialog):
  close_dialog()
  get_viewport().set_input_as_handled()
