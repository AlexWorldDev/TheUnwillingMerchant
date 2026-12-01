extends RigidBody2D
var item: Dictionary
var geometry: Dictionary
var art: Sprite2D
var held: bool = false
var owned: bool = false
var pose_pending: bool=false
var requested_pose=Transform2D.IDENTITY
var requested_velocity=Vector2.ZERO
var requested_spin: float=0.0

func _ready():
 gravity_scale=.85
 mass=maxf(.18,geometry.area/650.0)
 center_of_mass_mode=RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
 center_of_mass=geometry.centre_of_mass
 inertia=mass*geometry.gyration_squared
 linear_damp=1.4
 angular_damp=2.6
 continuous_cd=RigidBody2D.CCD_MODE_CAST_SHAPE
 max_contacts_reported=8
 contact_monitor=true
 collision_layer=1
 collision_mask=3
 var material=PhysicsMaterial.new()
 material.friction=.7
 material.bounce=.04
 physics_material_override=material
 art=Sprite2D.new()
 art.texture=geometry.texture
 art.scale=Vector2.ONE*geometry.factor
 art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var outline=ShaderMaterial.new()
 outline.shader=preload("res://scripts/alpha_outline.gdshader")
 art.material=outline
 add_child(art)
 var centre=Vector2(geometry.image.get_size())*.5
 for rect: Rect2i in geometry.spans:
  var collision=CollisionShape2D.new()
  var shape=RectangleShape2D.new()
  shape.size=Vector2(rect.size)*geometry.factor
  collision.shape=shape
  collision.position=(Vector2(rect.position)+Vector2(rect.size)*.5-centre)*geometry.factor
  add_child(collision)

func opaque_at(point: Vector2) -> bool:
 sync_pending_pose()
 var pixel=to_local(point)/geometry.factor+Vector2(geometry.image.get_size())*.5
 var x=floori(pixel.x)
 var y=floori(pixel.y)
 return x>=0 and y>=0 and x<geometry.image.get_width() and y<geometry.image.get_height() and geometry.image.get_pixel(x,y).a>=.35

func highlight(value: bool):
 if is_instance_valid(art):
  art.material.set_shader_parameter("highlighted",value)

func sync_pending_pose():
 if pose_pending:
  transform=requested_pose
  force_update_transform()

func release_at(point: Vector2,angle: float,velocity: Vector2,spin: float):
 # A render-node transform alone can be overwritten by the rigid body's last
 # frozen snapshot on the next physics tick. Commit the same pose in the
 # physics integration callback before that snapshot is copied back.
 requested_pose=Transform2D(angle,point)
 requested_velocity=velocity
 requested_spin=spin
 pose_pending=true
 held=false
 freeze=false
 visible=true
 collision_layer=1
 collision_mask=3
 sleeping=false
 sync_pending_pose()
 linear_velocity=velocity
 angular_velocity=spin
 reset_physics_interpolation()

func _integrate_forces(state: PhysicsDirectBodyState2D):
 if pose_pending and not held:
  state.transform=requested_pose
  state.linear_velocity=requested_velocity
  state.angular_velocity=requested_spin
  pose_pending=false

func keep_pose(area: Vector2):
 if held:
  return
 if pose_pending:
  item.physics_x=requested_pose.origin.x/area.x
  item.physics_y=requested_pose.origin.y/area.y
  item.physics_angle=requested_pose.get_rotation()
  item.physics_vx=requested_velocity.x/area.x
  item.physics_vy=requested_velocity.y/area.y
  item.physics_spin=requested_spin
  return
 item.physics_x=position.x/area.x
 item.physics_y=position.y/area.y
 item.physics_angle=rotation
 item.physics_vx=linear_velocity.x/area.x
 item.physics_vy=linear_velocity.y/area.y
 item.physics_spin=angular_velocity
