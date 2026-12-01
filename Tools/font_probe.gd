extends SceneTree
func _initialize():
 call_deferred("probe")
func probe():
 root.size=Vector2i(800,500)
 var canvas=Node2D.new()
 canvas.scale=Vector2.ONE*0.5
 root.add_child(canvas)
 var fonts=[]
 for name in ["unifont.otf","tiny5.ttf","dotgothic16.ttf"]:
  for oversampling in [0.5,1.0,2.0]:
   var f=load("res://assets/"+name).duplicate()
   f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
   f.oversampling=oversampling
   fonts.append({"font":f,"label":name+" "+str(oversampling)})
 canvas.draw.connect(func():
  canvas.draw_rect(Rect2(0,0,1600,1000),Color("dac18b"))
  for i in range(fonts.size()):
   for k in range(3):
    canvas.draw_string(fonts[i].font,Vector2(k*530+12,i*100+35),fonts[i].label+" размер "+str(20+k*4),HORIZONTAL_ALIGNMENT_LEFT,-1,20+k*4,Color("422b23"))
    canvas.draw_string(fonts[i].font,Vector2(k*530+12,i*100+72),"Гость: 87 мон. Кубок паломника",HORIZONTAL_ALIGNMENT_LEFT,-1,20+k*4,Color("422b23")))
 canvas.queue_redraw()
 await process_frame
 await process_frame
 root.get_texture().get_image().save_png("res://Tools/font-probe.png")
 quit()
