extends SceneTree
func _initialize():
 var path="C:/Users/admin/.codex/generated_images/01a20d2c-a745-7610-9a60-c85437a59b94/exec-d3d876a4-f2e6-4630-bff2-a358d5f14239.png"
 if not OS.get_cmdline_user_args().is_empty(): path=OS.get_cmdline_user_args()[0]
 var i=Image.load_from_file(path)
 i.convert(Image.FORMAT_RGBA8)
 var empty=0
 var opaque=0
 var data=i.get_data()
 for n in range(3,data.size(),4):
  if data[n]<10: empty+=1
  if data[n]>245: opaque+=1
 print("PORTRAIT_ALPHA ",i.get_size()," corner ",i.get_pixel(0,0)," transparent ",empty," opaque ",opaque," used ",i.get_used_rect())
 quit()
