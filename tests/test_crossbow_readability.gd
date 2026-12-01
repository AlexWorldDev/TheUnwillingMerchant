extends SceneTree
func _initialize():
 var image=load("res://assets/pixel/inspection/crossbow.png").get_image()
 if image.is_compressed():
  image.decompress()
 var failed=0
 for row in range(4):
  var clean=image.get_region(Rect2i(0,row*192,192,192))
  for bit in [1,2,4,7]:
   var worn=image.get_region(Rect2i(bit*192,row*192,192,192))
   var changed=0
   var opaque=0
   for y in range(192):
    for x in range(192):
     var a=clean.get_pixel(x,y)
     var b=worn.get_pixel(x,y)
     if maxf(a.a,b.a)<.5:
      continue
     opaque+=1
     if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.20 or absf(a.a-b.a)>.5:
      changed+=1
   var ratio=float(changed)/maxi(opaque,1)
   print("CROSSBOW_DAMAGE: row=%d mask=%d changed=%.3f" % [row,bit,ratio])
   if ratio<(.30 if bit==7 else .12):
    failed+=1
    push_error("Crossbow defect is too subtle compared with the intact drawing")
 print("CROSSBOW_READABILITY: ",failed," failures")
 quit(0 if failed==0 else 1)
