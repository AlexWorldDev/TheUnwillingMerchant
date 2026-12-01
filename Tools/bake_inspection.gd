extends SceneTree
const CELL=192
func _initialize():
 DirAccess.make_dir_recursive_absolute("res://assets/pixel/inspection")
 var args=OS.get_cmdline_user_args()
 var manifest="res://Tools/InspectionSource/manifest.json"
 if not args.is_empty():
  manifest=args[0]
 elif not FileAccess.file_exists(manifest):
  manifest="res://Tools/PixelSource/manifest.json"
 var jobs=JSON.parse_string(FileAccess.get_file_as_string(manifest))
 for job in jobs:
  var source=Image.load_from_file(job.path)
  var original=Vector2i(source.get_size()/Vector2i(8,4))
  var output=Image.create(CELL*8,CELL*4,false,Image.FORMAT_RGBA8)
  for i in range(32):
   var cell=source.get_region(Rect2i(Vector2i(i%8,i/8)*original,original))
   cell.resize(CELL,CELL,Image.INTERPOLATE_NEAREST)
   cell.convert(Image.FORMAT_RGBA8)
   var data=cell.get_data()
   for alpha in range(3,data.size(),4):
    data[alpha]=255 if data[alpha]>=128 else 0
   cell.set_data(CELL,CELL,false,Image.FORMAT_RGBA8,data)
   var used=cell.get_used_rect()
   if used.size.x>=CELL or used.size.y>=CELL:
    print("PACKING_CHECK: ",job.id," state ",i," ",used)
   output.blit_rect(cell,Rect2i(0,0,CELL,CELL),Vector2i(i%8,i/8)*CELL)
  output.save_png("res://assets/pixel/inspection/%s.png" % job.id)
  print("INSPECTION_ATLAS: ",job.id)
 print("INSPECTION_ATLASES_READY: ",jobs.size())
 quit()
