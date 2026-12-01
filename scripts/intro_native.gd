extends TextureRect
## The supplied storyboard recreated at the monitor's resolution and 60 Hz.
signal finished
const RENDER_FPS=60
const DURATION=9.7
var host: Control
var stream_position: float=0.0
var playing: bool=false
var presented_frames: int=0
var previous_fps: int=0
var ambient: ColorRect
var shop: TextureRect
var canvas: Control
var brand: Control
var left: Control
var right: Control
var cross: Label
var signature: Control
var title_cluster: Control
var menu_copy: Control
var tagline: Label
var dust: Control
var underline: Control
var logo: Control
var font=SystemFont.new()
var light=SystemFont.new()
var mono=SystemFont.new()
var particles: Array=[]

func story_ease(a: float,b: float,t: float) -> float:
 var p=clampf((t-a)/(b-a),0,1)
 return p*p*(3-2*p)

func _ready():
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 font.font_names=PackedStringArray(["Segoe UI"])
 light.font_names=PackedStringArray(["Segoe UI Light","Segoe UI"])
 light.font_weight=300
 mono.font_names=PackedStringArray(["Consolas"])
 ambient=ColorRect.new()
 var material_value=ShaderMaterial.new()
 material_value.shader=preload("res://scripts/intro_ambient.gdshader")
 ambient.material=material_value
 ambient.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(ambient)
 shop=TextureRect.new()
 shop.texture=host.background.texture
 shop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 shop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 shop.material=host.background.material
 shop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(shop)
 canvas=Control.new()
 canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(canvas)
 menu_copy=host.content.duplicate()
 canvas.add_child(menu_copy)
 menu_copy.scale=Vector2.ONE
 menu_copy.position=Vector2.ZERO
 menu_copy.get_node("TitleCluster").hide()
 ignore_mouse(menu_copy)
 title_cluster=host.content.get_node("TitleCluster").duplicate()
 canvas.add_child(title_cluster)
 ignore_mouse(title_cluster)
 tagline=caption(canvas,"EVERY COIN HAS A PRICE",Rect2(180,369,600,32),11,Color("b1a690"),font)
 brand=Control.new()
 canvas.add_child(brand)
 caption(brand,"A  G A M E  B Y",Rect2(250,85,460,30),11,Color("9ea39f"),font)
 left=Control.new()
 brand.add_child(left)
 logo=Control.new()
 logo.set_script(preload("res://scripts/awd_wordmark.gd"))
 logo.position=Vector2(239,150)
 logo.size=Vector2(168,168)
 left.add_child(logo)
 caption(left,"DEVELOPER",Rect2(213,332,220,28),10,Color("a89d88"),font)
 right=Control.new()
 brand.add_child(right)
 caption(right,">_",Rect2(533,177,220,54),38,Color("68ac9d"),mono)
 caption(right,"Codex",Rect2(503,226,280,74),45,Color("f4ead3"),light)
 caption(right,"DEVELOPMENT ASSISTANCE",Rect2(493,332,300,28),9,Color("94a8a2"),font)
 cross=caption(brand,"×",Rect2(452,210,56,60),34,host.GOLD,light)
 signature=Control.new()
 brand.add_child(signature)
 caption(signature,"AlexWorldDev × Codex",Rect2(230,416,500,32),14,Color("a7aea8"),font)
 underline=Control.new()
 signature.add_child(underline)
 underline.draw.connect(draw_underline)
 dust=Control.new()
 dust.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(dust)
 dust.draw.connect(draw_dust)
 var rng=RandomNumberGenerator.new()
 rng.seed=23
 for i in range(32):
  particles.append(Vector4(rng.randf_range(35,925),rng.randf_range(40,510),rng.randf_range(3,13),rng.randf_range(0,TAU)))
 resized.connect(layout)
 layout()
 set_process(false)

func caption(parent: Control,text_value: String,rect: Rect2,font_size: int,color: Color,typeface: Font) -> Label:
 return host.label(parent,text_value,rect,font_size,color,typeface)

func ignore_mouse(node: Node):
 if node is Control:
  node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 for child in node.get_children():
  ignore_mouse(child)

func layout():
 var factor=size.x/960.0
 ambient.size=size
 canvas.scale=Vector2.ONE*factor
 font.oversampling=factor*1.3
 light.oversampling=factor*1.3
 mono.oversampling=factor*1.3
 # The title is 1/.77 times larger before it settles into the menu.
 # Rasterize its glyphs for that largest size instead of enlarging an atlas.
 host.regular.oversampling=factor/.77
 host.bold.oversampling=factor/.77
 host.ui_font.oversampling=factor/.77
 if is_instance_valid(logo):
  logo.font.oversampling=factor
 update_art()

func update_art():
 if not is_instance_valid(canvas):
  return
 var t=stream_position
 var zoom=1.0+.025*story_ease(7,9.7,t)
 shop.size=size*zoom
 shop.position=(size-shop.size)*.5
 shop.modulate.a=story_ease(7.1,9.25,t)
 brand.modulate.a=story_ease(.15,1,t)*(1-story_ease(3.75,4.45,t))
 left.modulate.a=story_ease(.15,1.05,t)
 right.modulate.a=story_ease(.9,1.7,t)
 cross.modulate.a=story_ease(.65,1.25,t)
 signature.modulate.a=story_ease(1.2,2.1,t)
 var p=story_ease(7.4,9.2,t)
 title_cluster.position=Vector2(480,219).lerp(Vector2(285,143),p)
 title_cluster.scale=Vector2.ONE*lerpf(1/.77,1,p)
 title_cluster.modulate.a=story_ease(4.3,5.25,t)
 tagline.modulate.a=story_ease(5.4,6.2,t)*(1-story_ease(7.25,8.1,t))
 menu_copy.modulate.a=story_ease(8.65,9.6,t)
 underline.queue_redraw()
 dust.queue_redraw()

func draw_underline():
 var extent=260*story_ease(1.2,2.1,stream_position)
 underline.draw_line(Vector2(480-extent,397),Vector2(480+extent,397),Color(host.GOLD,.39),1,true)
 var p=story_ease(1.65,2.8,stream_position)
 if p>0 and p<1:
  var x=220+520*p
  underline.draw_line(Vector2(x-18,397),Vector2(x+18,397),Color(host.CREAM,.86),2,true)

func draw_dust():
 var factor=size.x/960.0
 for particle in particles:
  var y=fposmod(particle.y-stream_position*particle.z,540)
  var x=particle.x+5*sin(stream_position*.65+particle.w)
  var alpha=(36+25*(.5+.5*sin(stream_position+particle.w)))/255.0
  dust.draw_circle(Vector2(x,y)*factor,.7*factor,Color(host.GOLD,alpha),true,-1,true)

func play():
 previous_fps=Engine.max_fps
 Engine.max_fps=RENDER_FPS
 stream_position=0
 playing=true
 presented_frames=0
 update_art()
 set_process(true)

func stop():
 if playing:
  Engine.max_fps=previous_fps
  var factor=size.x/960.0
  host.regular.oversampling=factor
  host.bold.oversampling=factor
  host.ui_font.oversampling=factor
 playing=false
 set_process(false)

func is_playing() -> bool:
 return playing

func _process(delta: float):
 stream_position+=delta
 presented_frames+=1
 update_art()
 if stream_position>=DURATION:
  stop()
  finished.emit()

func _exit_tree():
 stop()
