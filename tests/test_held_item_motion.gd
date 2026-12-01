extends SceneTree
const Geometry=preload("res://scripts/physical_items.gd")
const Motion=preload("res://scripts/held_item_motion.gd")
var failed=0

func check(ok: bool,message: String):
 if not ok:
  failed+=1
  push_error(message)

func grip(data: Dictionary,fraction: Vector2) -> Vector2:
 var image: Image=data.image
 var goal=Vector2(image.get_size())*fraction
 var best=Vector2.ZERO
 var distance=INF
 for y in range(image.get_height()):
  for x in range(image.get_width()):
   var pixel=Vector2(x+.5,y+.5)
   if image.get_pixel(x,y).a>=.35 and pixel.distance_squared_to(goal)<distance:
    best=(pixel-Vector2(image.get_size())*.5)*data.factor
    distance=pixel.distance_squared_to(goal)
 return best

func _initialize():
 var data=Geometry.geometry({"id":"axe","defects":0,"fake":false,"royal":false})
 var anchor=Vector2(400,200)
 for fraction in [Vector2(.05,.95),Vector2(.95,.05)]:
  var point=grip(data,fraction)
  var lever: Vector2=data.centre_of_mass-point
  var motion=Motion.new()
  var initial=-lever.angle()
  motion.setup(data,point,initial,0,anchor)
  for frame in range(480):
   motion.step(1.0/120,anchor)
  var hanging=lever.rotated(motion.angle)
  check(hanging.normalized().dot(Vector2.DOWN)>.998,"Gripping either end of the axe must settle its mass below the pin")
  check(absf(motion.angle-initial)>.9,"A horizontal axe cannot stay rigidly horizontal when held off centre")
  check(absf(motion.angular_velocity)<.05,"Swinging must settle rather than spin forever")
 var centred=Motion.new()
 centred.setup(data,data.centre_of_mass,.47,0,anchor)
 for frame in range(240):
  centred.step(1.0/60,anchor)
 check(is_equal_approx(centred.angle,.47),"Gripping exactly at the mass centre must not create a false gravity torque")
 var handle=grip(data,Vector2(.05,.95))
 var lever: Vector2=data.centre_of_mass-handle
 var motion=Motion.new()
 motion.setup(data,handle,PI*.5-lever.angle(),0,anchor)
 for frame in range(24):
  var t=(frame+1)/120.0
  motion.step(1.0/120,anchor+Vector2(500*t*t,0))
 check(lever.rotated(motion.angle).x<-.5,"Accelerating the grip right must make the hanging mass lag left")
 var before=motion.angle
 motion.turn(PI*.5)
 motion.step(1.0/60,motion.pivot)
 check(is_equal_approx(motion.angle,before+PI*.5),"A deliberate R turn must remain controllable")
 for frame in range(240):
  motion.step(1.0/60,motion.pivot)
 check(lever.rotated(motion.angle).normalized().dot(Vector2.DOWN)>.998,"Gravity must resume after the hand turn")
 var low_rate=Motion.new()
 var high_rate=Motion.new()
 low_rate.setup(data,handle,-lever.angle(),0,anchor)
 high_rate.setup(data,handle,-lever.angle(),0,anchor)
 for frame in range(120):
  low_rate.step(1.0/30,anchor)
 for frame in range(480):
  high_rate.step(1.0/120,anchor)
 check(absf(low_rate.angle-high_rate.angle)<.01,"Holding physics must stay consistent across render rates")
 check(motion.release_velocity().is_finite(),"Releasing must produce a finite physical velocity")
 print("HELD_ITEM_MOTION: handle/head grips, gravity torque, damping, centre grip, pointer acceleration, manual rotation, render-rate independence; failures: ",failed)
 quit(0 if failed==0 else 1)
