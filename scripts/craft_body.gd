extends RigidBody2D
var key:String
var role:String
var data:Dictionary
var payload:Dictionary={}
var held:bool=false
var art:Sprite2D
var pose_pending=false
var requested_pose=Transform2D.IDENTITY
var requested_velocity=Vector2.ZERO
var requested_spin=0.0

func _ready():
 gravity_scale=.9
 mass=3.8 if role=="vessel" else (.6 if role=="product" else .3)
 linear_damp=1.4;angular_damp=2.8
 continuous_cd=RigidBody2D.CCD_MODE_CAST_SHAPE
 freeze_mode=RigidBody2D.FREEZE_MODE_KINEMATIC
 collision_layer=1;collision_mask=3
 var material=PhysicsMaterial.new();material.friction=.7;material.bounce=.035;physics_material_override=material
 art=Sprite2D.new();art.texture=data.texture;art.scale=Vector2.ONE*float(data.factor)
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 var outline=ShaderMaterial.new();outline.shader=preload("res://scripts/alpha_outline.gdshader");art.material=outline
 add_child(art)
 if role=="vessel":
  var s:Vector2=data.size
  rectangle(Vector2(s.x*.55,s.y*.11),Vector2(0,s.y*.42))
  rectangle(Vector2(s.x*.68,s.y*.08),Vector2(0,-s.y*.04))
  rectangle(Vector2(s.x*.08,s.y*.48),Vector2(-s.x*.37,-s.y*.21),-.15)
  rectangle(Vector2(s.x*.08,s.y*.48),Vector2(s.x*.37,-s.y*.21),.15)
  var lip=Sprite2D.new();lip.texture=data.texture;lip.region_enabled=true
  var full:Vector2=data.texture.get_size()
  lip.region_rect=Rect2(0,full.y*.58,full.x,full.y*.42)
  lip.position=Vector2(0,full.y*.29)*float(data.factor)
  lip.scale=Vector2.ONE*float(data.factor);lip.z_index=5
  add_child(lip)
 else:
  for polygon in data.polygons:
   var collision=CollisionPolygon2D.new();collision.polygon=polygon;add_child(collision)
  z_index=6 if role=="tool" else 2

func rectangle(size:Vector2,at:Vector2,angle:float=0):
 var node=CollisionShape2D.new();var shape=RectangleShape2D.new();shape.size=size
 node.shape=shape;node.position=at;node.rotation=angle;add_child(node)

func opaque_at(point:Vector2) -> bool:
 var pixel=to_local(point)/float(data.factor)+Vector2(data.image.get_size())*.5
 var i=Vector2i(pixel)
 return i.x>=0 and i.y>=0 and i.x<data.image.get_width() and i.y<data.image.get_height() and data.image.get_pixelv(i).a>.35

func highlight(value:bool):
 if is_instance_valid(art): art.material.set_shader_parameter("highlighted",value)

func release_at(point:Vector2,angle:float,velocity:Vector2,spin:float):
 requested_pose=Transform2D(angle,point);requested_velocity=velocity;requested_spin=spin;pose_pending=true
 held=false;freeze=false;collision_layer=1;collision_mask=3;sleeping=false

func _integrate_forces(state:PhysicsDirectBodyState2D):
 if pose_pending and not held:
  state.transform=requested_pose;state.linear_velocity=requested_velocity;state.angular_velocity=requested_spin
  pose_pending=false
