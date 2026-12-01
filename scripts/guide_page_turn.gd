extends Control
## The old leaf bends around the sewn fold; the new writing stays native-size.
var old_texture: Texture2D
var forward: bool = true
var cover: bool = false
var progress: float = 0.0:
 set(value):
  progress=value
  queue_redraw()

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw():
 var mid=size.x*0.5
 var top=28.0
 var height=size.y-56.0
 var width=mid-42.0
 if cover:
  var reach=cos(progress*PI)*mid
  var hinge=mid
  if reach<0:
   var edge=hinge+reach
   for i in range(10):
    draw_line(Vector2(edge+i,28),Vector2(edge+i,size.y-28),Color(.22,.10,.04,(1.0-progress)*.18*(1.0-float(i)/10.0)),2)
   return
  var rect=Rect2(hinge,7,maxf(1,reach),size.y-14)
  draw_rect(Rect2(rect.position+Vector2(6,8),rect.size),Color(0.03,0.015,0.008,0.25))
  draw_rect(rect,Color("59351f"))
  if rect.size.x>36:
   draw_rect(rect.grow(-12),Color("ab7a42"),false,2)
   draw_rect(rect.grow(-20),Color("754d2b"),false,1)
   var emblem=rect.get_center()
   var span=minf(50,rect.size.x*.16)
   draw_polyline(PackedVector2Array([emblem+Vector2(0,-55),emblem+Vector2(span,0),emblem+Vector2(0,55),emblem+Vector2(-span,0),emblem+Vector2(0,-55)]),Color("bc9457"),3)
  return
 if old_texture==null:
  return
 var cosine=cos(progress*PI)
 var direction=1.0 if forward else -1.0
 var stationary_left=35.0 if forward else mid+7.0
 var stationary_width=width if progress<=.5 else width*(1.0+cosine)
 if stationary_width>0:
  var x=stationary_left if forward else size.x-35.0-stationary_width
  _old_region(Rect2(x,top,stationary_width,height))
 if progress<.5:
  var hinge=mid+7.0*direction
  var front_left=mid+7.0 if forward else 35.0
  # Narrow strips follow the curl instead of scaling the whole open book.
  for i in range(32):
   var u0=float(i)/32.0
   var u1=float(i+1)/32.0
   var x0=hinge+direction*width*cosine*u0
   var x1=hinge+direction*width*cosine*u1
   var curl0=sin(progress*PI)*18*u0*u0
   var curl1=sin(progress*PI)*18*u1*u1
   var points=PackedVector2Array([Vector2(x0,top-curl0),Vector2(x1,top-curl1),Vector2(x1,top+height+curl1),Vector2(x0,top+height+curl0)])
   var source0=front_left+width*(u0 if forward else 1.0-u0)
   var source1=front_left+width*(u1 if forward else 1.0-u1)
   var uv=PackedVector2Array([Vector2(source0/size.x,top/size.y),Vector2(source1/size.x,top/size.y),Vector2(source1/size.x,(top+height)/size.y),Vector2(source0/size.x,(top+height)/size.y)])
   var shade=1.0-sin(progress*PI)*(.12+.23*u0)
   draw_polygon(points,PackedColorArray([Color(shade,shade,shade)]),uv,old_texture)
 else:
  # The reverse side unfurls over the old facing leaf, revealing new writing.
  var edge=mid-direction*width*(-cosine)
  for i in range(18):
   var alpha=sin(progress*PI)*.18*(1.0-float(i)/18.0)
   draw_line(Vector2(edge+direction*i,top),Vector2(edge+direction*i,top+height),Color(.20,.11,.04,alpha),2)
 var shadow=sin(progress*PI)*.25
 draw_rect(Rect2(mid-9,top,18,height),Color(.16,.08,.03,shadow))

func _old_region(rect: Rect2):
 var pixels=old_texture.get_size()/size
 draw_texture_rect_region(old_texture,rect,Rect2(rect.position*pixels,rect.size*pixels))
