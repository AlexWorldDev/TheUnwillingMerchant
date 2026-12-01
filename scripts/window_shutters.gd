extends Control
signal activated
var openness: float=0.0
var can_open: bool=false
var left: TextureRect
var right: TextureRect
var last_state: Array=[]

func _ready():
 name="WindowShutters"
 clip_contents=true
 var source=preload("res://assets/detail/window-shutters.png")
 var half=source.get_width()*.5
 for index in range(2):
  var atlas=AtlasTexture.new()
  atlas.atlas=source
  atlas.region=Rect2(index*half,0,half,source.get_height())
  atlas.filter_clip=true
  var panel=TextureRect.new()
  panel.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  panel.texture=atlas
  panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(panel)
  if index==0: left=panel
  else: right=panel
 resized.connect(update_panels)
 update_panels()

func update_panels():
 if not is_instance_valid(left):
  return
 var width=size.x*.5*(1-clampf(openness,0,1))
 left.size=Vector2(width,size.y)
 right.size=Vector2(width,size.y)
 right.position=Vector2(size.x-width,0)
 left.visible=width>.25
 right.visible=width>.25
 mouse_filter=Control.MOUSE_FILTER_STOP if can_open else Control.MOUSE_FILTER_IGNORE
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if can_open else Control.CURSOR_ARROW
 tooltip_text="Открыть створки лавки" if can_open else ""

func _process(_delta: float):
 var state=[size,openness,can_open]
 if state!=last_state:
  last_state=state
  update_panels()

func _gui_input(event: InputEvent):
 if can_open and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  activated.emit()
  accept_event()
