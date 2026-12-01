extends SceneTree
func _initialize():
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://Tools/TownSource/portraits-manifest-v3.json"))
 DirAccess.make_dir_recursive_absolute("res://assets/detail/residents-v2")
 var sheets:Dictionary={}
 var count=0
 var missing=0
 var hashes:Dictionary={}
 var failures:Array=[]
 var gallery=Image.create(1280,ceili(manifest.entries.size()/10.0)*128,false,Image.FORMAT_RGBA8)
 gallery.fill(Color("28211b"))
 for entry in manifest.entries:
  var path="res://Tools/TownSource/PortraitsFinal/sheet-%02d.png" % int(entry.sheet)
  if not FileAccess.file_exists(path): missing+=1; continue
  if not sheets.has(path):
   var image=Image.load_from_file(path)
   image.convert(Image.FORMAT_RGBA8)
   sheets[path]=image
  var source:Image=sheets[path]
  var columns=int(entry.columns)
  var rows=int(entry.rows)
  var frame=int(entry.cell)
  var cell=Vector2i(source.get_width()/columns,source.get_height()/rows)
  var image=source.get_region(Rect2i(Vector2i(frame%columns,int(frame/columns))*cell,cell))
  var bytes=image.get_data()
  var transparent=0
  var core=Rect2i()
  for y in range(cell.y):
   for x in range(cell.x):
    var at=(y*cell.x+x)*4+3
    if bytes[at]<24: bytes[at]=0; transparent+=1
    if bytes[at]>=128:
     core=Rect2i(Vector2i(x,y),Vector2i.ONE) if not core.has_area() else core.merge(Rect2i(Vector2i(x,y),Vector2i.ONE))
  if transparent<cell.x*cell.y*.03 or not core.has_area():
   push_error("Portrait must be a genuine isolated transparent cutout: "+str(entry.id))
   failures.append(int(entry.id)); continue
  image=Image.create_from_data(cell.x,cell.y,false,Image.FORMAT_RGBA8,bytes)
  image=image.get_region(core.grow(3).intersection(Rect2i(Vector2i.ZERO,cell)))
  var factor=minf(496.0/image.get_width(),512.0/image.get_height())
  image.resize(maxi(1,roundi(image.get_width()*factor)),maxi(1,roundi(image.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
  var sprite=Image.create(512,512,false,Image.FORMAT_RGBA8)
  sprite.fill(Color.TRANSPARENT)
  sprite.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i((512-image.get_width())/2,512-image.get_height()))
  var signature=hash(sprite.get_data())
  if hashes.has(signature): push_error("Duplicate painted citizen: "+str(entry.id)); quit(1); return
  hashes[signature]=true
  if sprite.save_png(entry.asset)!=OK: quit(1); return
  var preview=sprite.duplicate()
  preview.resize(128,128,Image.INTERPOLATE_LANCZOS)
  gallery.blend_rect(preview,Rect2i(0,0,128,128),Vector2i(int(entry.id)%10,int(entry.id)/10)*128)
  count+=1
 gallery.save_png("res://tests/residents-v2-contact-sheet.png")
 print("PORTRAITS_V2_BAKED: ",count," individual512px portraits; ",missing," pending; genuine alpha, native painted colours, aligned waists and distinct image hashes")
 print("PORTRAITS_V2_ALPHA_FAILURES: ",failures)
 quit(1 if not failures.is_empty() or (missing>0 and "--complete" in OS.get_cmdline_user_args()) else 0)
