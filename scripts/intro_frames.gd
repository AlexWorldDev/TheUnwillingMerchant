extends TextureRect
## Lossless 2×2 frame pages: the supplied GIF's pixels, without a video codec.
signal finished
const FPS=20.0
const FRAME_COUNT=194
const FRAME_SIZE=Vector2(960,540)
var stream_position: float=0.0
var playing: bool=false
var current_frame: int=-1
var pages: Dictionary={}
var pending: Dictionary={}
var frame_texture=AtlasTexture.new()

func _init():
 expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 stretch_mode=TextureRect.STRETCH_SCALE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 frame_texture.filter_clip=true
 texture=frame_texture
 set_process(false)

func page_path(index: int) -> String:
 return "res://assets/intro/frames/page_%03d.png" % (index+1)

func collect_pages():
 for index in pending.keys():
  if ResourceLoader.load_threaded_get_status(page_path(index))!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   pages[index]=ResourceLoader.load_threaded_get(page_path(index))
   pending.erase(index)

func request_page(index: int):
 if index>=ceili(FRAME_COUNT/4.0) or pages.has(index) or pending.has(index):
  return
 if ResourceLoader.load_threaded_request(page_path(index),"Texture2D")==OK:
  pending[index]=true

func show_frame(index: int):
 var page=index/4
 collect_pages()
 if not pages.has(page):
  pages[page]=ResourceLoader.load_threaded_get(page_path(page)) if pending.has(page) else load(page_path(page))
  pending.erase(page)
 frame_texture.atlas=pages[page]
 var cell=index%4
 frame_texture.region=Rect2(Vector2(cell%2,cell/2)*FRAME_SIZE,FRAME_SIZE)
 current_frame=index
 for old in pages.keys():
  if old<page or old>page+2:
   pages.erase(old)
 request_page(page+1)
 request_page(page+2)

func play():
 stream_position=0
 playing=true
 show_frame(0)
 set_process(true)

func stop():
 playing=false
 set_process(not pending.is_empty())

func is_playing() -> bool:
 return playing

func get_video_texture() -> Texture2D:
 return texture

func _process(delta: float):
 collect_pages()
 if not playing:
  set_process(not pending.is_empty())
  return
 stream_position+=delta
 var index=floori(stream_position*FPS)
 if index>=FRAME_COUNT:
  playing=false
  finished.emit()
 elif index!=current_frame:
  show_frame(index)

func _exit_tree():
 for index in pending:
  ResourceLoader.load_threaded_get(page_path(index))
 pending.clear()
 pages.clear()
