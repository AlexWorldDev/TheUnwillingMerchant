extends Node
## Runs in its own test save and survives main-scene transitions.
var boot: Control

func _ready():
 name="BootFlowChecks"
 run.call_deferred()

func verify(condition: bool,message: String="Startup check failed"):
 if not condition:
  push_error(message)
  get_tree().quit(1)
  assert(condition,message)

func click(control: Control):
 var point=control.get_global_transform_with_canvas()*(control.size*.5)
 var motion=InputEventMouseMotion.new()
 motion.position=point
 get_viewport().push_input(motion,true)
 await get_tree().process_frame
 for pressed in [true,false]:
  var event=InputEventMouseButton.new()
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=pressed
  event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
  event.position=point
  get_viewport().push_input(event,true)
  await get_tree().process_frame

func shot(filename: String):
 await get_tree().process_frame
 await RenderingServer.frame_post_draw
 if DisplayServer.get_name()!="headless":
  var folder="res://tests" if OS.has_feature("editor") else "user://render-check"
  DirAccess.make_dir_recursive_absolute(folder)
  var result=get_viewport().get_texture().get_image().save_png(folder+"/"+filename+".png")
  verify(result==OK)

func wait_for_shop():
 var deadline=Time.get_ticks_msec()+15000
 while get_tree().current_scene==null or get_tree().current_scene.get_script().resource_path!="res://scripts/shop.gd":
  verify(Time.get_ticks_msec()<deadline,"The loading transition must finish")
  await get_tree().process_frame
 await get_tree().process_frame
 return get_tree().current_scene

func verify_confirmation_layout():
 await get_tree().process_frame
 await get_tree().process_frame
 var panel=boot.dialog
 var warning=panel.get_node("NewGameWarning")
 var safe_rect=Rect2(28,70,panel.size.x-56,160)
 verify(safe_rect.encloses(Rect2(warning.position,warning.size)),"New Game warning must keep its left/right margins inside the dialog")
 verify(is_equal_approx(warning.get_rect().get_center().x,panel.size.x*.5),"The confirmation paragraph must be centred on the panel")
 verify(warning.get_line_count()>=1 and warning.get_visible_line_count()>=warning.get_line_count(),"The complete warning must fit without clipping any lines")
 verify(boot.language!="ru" or warning.get_line_count()>1,"The long Russian warning must wrap instead of widening the panel")
 var screen_rect=panel.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,panel.size)
 verify(get_viewport().get_visible_rect().encloses(screen_rect),"The confirmation must fit the current window")
 for node_name in ["CancelNewGame","ConfirmStart"]:
  var button=panel.get_node(node_name)
  verify(Rect2(Vector2.ZERO,panel.size).encloses(button.get_rect()) and not button.get_rect().intersects(warning.get_rect()),"Confirmation actions must fit without overlapping the paragraph")
 await shot("new-game-confirm-"+boot.language+"-screen")

func run():
 var path=boot.TEST_SAVE_PATH
 if FileAccess.file_exists(path):
  DirAccess.remove_absolute(path)
 boot.build_menu()
 verify(not ProjectSettings.get_setting("application/boot_splash/show_image"),"The Godot boot image must be disabled")
 verify(boot.phase=="intro" and boot.video.is_playing(),"The supplied opening must play before any shop is instantiated")
 verify(boot.video.RENDER_FPS==60 and Engine.max_fps==60,"The native intro must update at 60 frames per second")
 verify(boot.video.shop.texture.get_size()==Vector2(1536,1024),"The intro must use the detailed original shop instead of enlarged GIF frames")
 verify(boot.video.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"The opening must scale smoothly without inheriting the shop pixel filter")
 verify(not boot.has_save and boot.buttons.size()==3,"An empty test profile starts with the three supplied menu actions")
 if "--boot-skip" in OS.get_cmdline_user_args():
  var skip=InputEventKey.new()
  skip.keycode=KEY_SPACE
  skip.pressed=true
  get_viewport().push_input(skip,true)
  await get_tree().create_timer(.6).timeout
  verify(boot.phase=="menu","Space must skip the film without starting the game")
 else:
  await get_tree().create_timer(2.7).timeout
  verify(boot.video.stream_position>1.5 and boot.video.presented_frames>30,"The native animation must actually advance and render")
  print("INTRO_NATIVE_RENDER: ",get_viewport().get_visible_rect().size,"; animation frames: ",boot.video.presented_frames,"; target: 60 fps; native fonts and vector logo")
  await shot("startup-credits-screen")
  await get_tree().create_timer(3.7).timeout
  await shot("startup-title-screen")
 var deadline=Time.get_ticks_msec()+14000
 while boot.phase!="menu":
  verify(Time.get_ticks_msec()<deadline,"The intro must naturally transition into the live menu")
  await get_tree().process_frame
 verify(not boot.video.is_playing() and not boot.video.visible,"The intro must stop instead of looping behind the menu")
 verify(get_tree().current_scene==boot,"The game must not start until a menu action is chosen")
 verify((boot.background.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,boot.background.size)).encloses(get_viewport().get_visible_rect()),"Menu artwork must fill the monitor without black side strips")
 await shot("main-menu-screen")
 await click(boot.content.get_node("LanguageRussian"))
 verify(boot.language=="ru" and boot.buttons.new.text=="Новая игра","The menu language control must work")
 await click(boot.buttons.settings)
 verify(is_instance_valid(boot.dialog) and boot.dialog.name=="MenuSettings","Settings must be an actual interactive window")
 var volume=boot.dialog.get_node("SoundVolume")
 volume.value=35
 verify(is_equal_approx(boot.volume,.35),"The sound slider must change the actual master volume")
 var pixels=boot.dialog.get_node("MenuPixels_shop")
 pixels.value=3
 verify(boot.graphics.pitch("shop",2)==3,"Menu pixel settings must use the same graphics settings as the shop")
 await shot("main-menu-settings-screen")
 boot.close_dialog()
 var model=preload("res://scripts/economy.gd").new(704)
 model.start()
 model.coins=777
 var fixture_saved=model.save_to(path)
 verify(fixture_saved,"The continue fixture must save to its separate test file")
 var contents=FileAccess.get_file_as_string(path)
 boot.build_menu()
 verify(boot.buttons.has("continue"),"A valid save must expose Continue")
 await click(boot.buttons["continue"])
 var shop=await wait_for_shop()
 verify(shop.game.coins==777 and shop.game.stock.size()==2,"Continue must restore the real save")
 verify(shop.visual_settings.pitch("shop",2)==3,"Graphics selected in the menu must reach the game")
 verify(FileAccess.get_file_as_string(path)==contents,"Startup tests must never rewrite even their continue fixture")
 await shot("menu-continue-game-screen")
 var escape=InputEventKey.new()
 escape.keycode=KEY_ESCAPE
 escape.pressed=true
 get_viewport().push_input(escape,true)
 await get_tree().process_frame
 var back=shop.find_child("ReturnToMainMenu",true,false)
 verify(back!=null,"The pause screen must offer a route back to the menu")
 await click(back)
 while get_tree().current_scene==null or get_tree().current_scene.get_script().resource_path!="res://scripts/boot.gd":
  await get_tree().process_frame
 boot=get_tree().current_scene
 verify(boot.phase=="menu" and not boot.video.is_playing(),"Returning from the shop must skip the startup film")
 for language in ["en","ru"]:
  boot.choose_language(language)
  await click(boot.buttons.new)
  verify(boot.dialog.name=="ConfirmNewGame","Existing progress must be kept until the New Game choice is confirmed")
  await verify_confirmation_layout()
  await click(boot.dialog.get_node("CancelNewGame"))
  verify(not is_instance_valid(boot.dialog) and FileAccess.get_file_as_string(path)==contents,"Cancelling New Game must preserve progress")
 print("NEW_GAME_CONFIRM_LAYOUT_OK: complete EN/RU paragraphs, centred with margins, visible actions, current window ",get_viewport().get_visible_rect().size)
 await click(boot.buttons.new)
 await click(boot.dialog.get_node("ConfirmStart"))
 shop=await wait_for_shop()
 verify(shop.game.coins==180 and shop.game.day==1 and shop.game.stock.size()==2,"New Game must start a fresh game rather than reload the save")
 verify(not shop.game.trading_open and shop.game.visitor.is_empty() and shop.shutter_progress==0,"A fresh story must begin quietly with closed shutters")
 verify(FileAccess.get_file_as_string(path)==contents,"Isolated new-game tests must not touch real or fixture saves")
 DirAccess.remove_absolute(path)
 print("BOOT_FLOW_OK: native 60 fps opening, menu transition, native live menu, language/settings, continue, guarded fresh game, pause return, no Godot splash")
 get_tree().quit()
