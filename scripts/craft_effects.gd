extends Node2D
var bench:Control
func _process(_delta): queue_redraw()
func _draw():
 if not is_instance_valid(bench): return
 var s=bench.work()
 var time=bench.elapsed
 var heat=bench.fire_area()
 for n in range(7):
  var x=heat.position.x+heat.size.x*(n+.5)/7
  var base=heat.position.y+28
  var height=8+sin(time*6+n*1.7)*3+(5 if bench.pumping else 0)
  draw_circle(Vector2(x,base),height,Color(1,.40,.04,.06))
 var vessel=bench.vessel()
 if not is_instance_valid(vessel): return
 if bench.pouring:
  var outlet=Vector2(1045,390)
  var liquid=Color("756649") if s.recipe=="candles" else Color("759b55")
  if s.recipe=="ink": liquid=Color("3e354c")
  draw_line(outlet,bench.pour_target,Color(liquid,.6),3)
  for n in range(7):
   var position=outlet.lerp(bench.pour_target,fposmod(time*1.8+n*.17,1))
   draw_circle(position,2,liquid.lightened(.25))
 if not s.committed.is_empty() or not bench.model.contents(bench.host.game,bench.station).is_empty():
  var size:Vector2=vessel.data.size
  var centre=vessel.position+Vector2(0,-size.y*.20).rotated(vessel.rotation)
  var color=Color("b98a4d") if bench.station=="kitchen" else Color("5b874e")
  if s.recipe in ["bread","pie","cheese"]: color=Color("d9bf81")
  if s.recipe=="ink": color=Color("433c57")
  if s.recipe=="perfume": color=Color("b99baf")
  color.a=.45+float(s.mix)*.5
  var points=PackedVector2Array()
  for i in range(36):
   var angle=TAU*i/36
   var offset=Vector2(cos(angle)*size.x*.31,sin(angle)*size.y*.10+sin(angle*3+time*4)*2)
   points.append(centre+offset.rotated(vessel.rotation))
  draw_colored_polygon(points,color.darkened(.19))
  for layer in range(8,0,-1):
   var inner=PackedVector2Array()
   var factor=float(layer)/9
   for point in points: inner.append(centre+(point-centre)*factor+Vector2(-3,-1))
   draw_colored_polygon(inner,color.lightened(.035*(9-layer)))
  for n in range(14):
   var angle=n*2.399+time*(.6 if bench.held!=null and bench.held.key=="stir" else .08)
   var radius=.10+fposmod(n*.137,.85)
   var at=centre+Vector2(cos(angle)*size.x*.28*radius,sin(angle)*size.y*.08*radius).rotated(vessel.rotation)
   draw_line(at,at+Vector2(4,1),Color(.86,.78,.51,.16),1)
  if bench.on_fire() and s.phase in ["heating","ready"]:
   for n in range(10):
    var age=fposmod(time*.24+n*.137,1)
    var point=centre+Vector2(sin(age*6+n)*16+(n%4-1.5)*15,-age*110-15)
    draw_circle(point,4+age*9,Color(.83,.81,.72,(1-age)*.11))
   for n in range(5):
    var pos=centre+Vector2(sin(time*2+n*4)*size.x*.22,cos(time*3+n)*size.y*.05)
    draw_arc(pos,2+fposmod(time+n,1)*4,0,TAU,12,Color(1,.9,.65,.25),1)
 if s.phase=="ready":
  draw_arc(vessel.position+Vector2(0,-vessel.data.size.y*.2),vessel.data.size.x*.27,PI*.95,PI*2.05,24,Color(.92,.75,.38,.3+sin(time*3)*.12),2)
 if bench.host.visual_settings.show_physics_bounds: draw_physics()

func draw_physics():
 for body in bench.world.get_children():
  if not body is PhysicsBody2D: continue
  var color=Color(.2,.85,1,.9) if body is StaticBody2D else Color(.4,1,.55,.85)
  for collision in body.get_children():
   var points=PackedVector2Array()
   var transform=body.transform*collision.transform if collision is Node2D else Transform2D.IDENTITY
   if collision is CollisionShape2D and collision.shape is RectangleShape2D:
    var half=collision.shape.size*.5
    for corner in [Vector2(-half.x,-half.y),Vector2(half.x,-half.y),half,Vector2(-half.x,half.y)]: points.append(transform*corner)
   elif collision is CollisionPolygon2D:
    for point in collision.polygon: points.append(transform*point)
   if points.size()>2:
    points.append(points[0]);draw_polyline(points,color,1)
