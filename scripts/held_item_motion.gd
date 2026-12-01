extends RefCounted
## A rigid pendulum pinned at the exact clicked texture point.
## Area-weighted mass/inertia use the same opaque silhouette as collisions.
var angle: float=0
var angular_velocity: float=0
var grab: Vector2
var centre: Vector2
var pivot: Vector2
var pivot_velocity=Vector2.ZERO
var acceleration=Vector2.ZERO
var gyration_squared: float=1
var manual_hold: float=0
const GRAVITY=Vector2(0,833)
const DAMPING=2.8

func setup(geometry: Dictionary,point: Vector2,rotation: float,spin: float,anchor: Vector2):
 grab=point
 centre=geometry.centre_of_mass
 gyration_squared=geometry.gyration_squared
 angle=rotation
 angular_velocity=spin
 pivot=anchor
 pivot_velocity=Vector2.ZERO
 acceleration=Vector2.ZERO
 manual_hold=0

func turn(amount: float):
 angle+=amount
 angular_velocity=0
 # A short deliberate hand turn remains controllable with R/the wheel.
 manual_hold=.15

func step(delta: float,anchor: Vector2):
 if delta<=0:
  return
 var dt=minf(delta,.1)
 var velocity=((anchor-pivot)/delta).limit_length(1000)
 var pointer_acceleration=((velocity-pivot_velocity)/delta).limit_length(2400)
 acceleration=acceleration.lerp(pointer_acceleration,1-exp(-18*dt))
 pivot_velocity=velocity
 pivot=anchor
 if manual_hold>0:
  manual_hold=maxf(0,manual_hold-dt)
  return
 var lever=centre-grab
 var inertia_about_grip=maxf(.1,gyration_squared+lever.length_squared())
 var substeps=maxi(1,ceili(dt*120))
 var h=dt/substeps
 for i in range(substeps):
  var offset=lever.rotated(angle)
  var torque=offset.cross(GRAVITY-acceleration)
  angular_velocity=clampf((angular_velocity+torque/inertia_about_grip*h)*exp(-DAMPING*h),-18,18)
  angle+=angular_velocity*h

func release_velocity() -> Vector2:
 var offset=(centre-grab).rotated(angle)
 return (pivot_velocity+Vector2(-offset.y,offset.x)*angular_velocity).limit_length(1100)
