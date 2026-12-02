extends Control
signal changed
signal feedback(text:String)
const model=preload("res://scripts/manual_crafting.gd")
const Art=preload("res://scripts/craft_art.gd")
const Body=preload("res://scripts/craft_body.gd")
const Motion=preload("res://scripts/held_item_motion.gd")
const P=preload("res://scripts/production.gd")
const WORLD=Vector2(1100,700)
const RETURN=Rect2(8,474,145,150)
const PLATE=Rect2(205,510,245,130)
const OUTLET=Rect2(977,385,117,170)
var host:Control
var station:String="kitchen"
var world:SubViewport
var display:TextureRect
var background:Texture2D
var bodies:Dictionary={}
var sources:Dictionary={}
var held:RigidBody2D
var motion:RefCounted
var pointer=Vector2.ZERO
var previous_tip=Vector2.ZERO
var elapsed=0.0
var persist_timer=0.0
var pumping=false
var pouring=false
var pour_time=0.0
var pour_target=Vector2.ZERO
var fx:Node2D
var source_ink:Node2D
var signature=""

func work() -> Dictionary: return model.state(host.game,station)
func vessel(): return bodies.get("vessel")
func fire_area() -> Rect2:
 return Rect2(800,343,265,15) if station=="kitchen" else Rect2(758,308,171,12)
func _ready():
 name="CraftTable"
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 mouse_exited.connect(func():
  for b in bodies.values(): b.highlight(false))
 background=load("res://assets/detail/craft-%s-v1.png" % station)
 world=SubViewport.new();world.world_2d=World2D.new();world.transparent_bg=true;world.disable_3d=true
 world.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 world.size=Vector2i((size*get_global_transform_with_canvas().get_scale().abs()).round())
 add_child(world)
 var ratio=Vector2(world.size)/WORLD
 world.canvas_transform=Transform2D(Vector2(ratio.x,0),Vector2(0,ratio.y),Vector2.ZERO)
 display=TextureRect.new();display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture=world.get_texture();display.size=size;display.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(display)
 wall(Rect2(-20,-200,20,920));wall(Rect2(1100,-200,20,920));wall(Rect2(0,630,1100,22))
 wall(fire_area())
 if station=="alchemy": wall(Rect2(990,508,103,10))
 var ink=Node2D.new();ink.draw.connect(func(): draw_backdrop(ink));world.add_child(ink)
 source_ink=Node2D.new();source_ink.z_index=12;source_ink.draw.connect(func(): draw_sources(source_ink));world.add_child(source_ink)
 fx=preload("res://scripts/craft_effects.gd").new();fx.bench=self;fx.z_index=3;world.add_child(fx)
 tree_exiting.connect(save_poses)
 synchronize()

func wall(area:Rect2):
 var body=StaticBody2D.new();body.collision_layer=2;body.collision_mask=1
 var collision=CollisionShape2D.new();var shape=RectangleShape2D.new();shape.size=area.size
 collision.shape=shape;collision.position=area.get_center();body.add_child(collision);world.add_child(body)

func draw_backdrop(ink:Node2D):
 ink.draw_texture_rect(background,Rect2(Vector2.ZERO,WORLD),false)
 ink.draw_texture_rect(host.prop_source(8).atlas,RETURN,false)
 if station=="kitchen": ink.draw_texture_rect(Art.texture("tools","plate"),Rect2(PLATE.position+Vector2(0,55),Vector2(245,75)),false)
 else:
  ink.draw_rect(Rect2(987,508,108,31),Color("704525"))
  ink.draw_line(Vector2(987,509),Vector2(1095,509),Color("b08046"),3)

func draw_sources(ink:Node2D):
 var d=model.recipe(host.game,station)
 sources.clear()
 var length=70+d.inputs.size()*160
 ink.draw_rect(Rect2(65,170,length,22),Color("714522"))
 ink.draw_line(Vector2(65,171),Vector2(65+length,171),Color("c19050"),3)
 ink.draw_line(Vector2(65,193),Vector2(65+length,193),Color("412a1c"),4)
 var i=0
 for id in d.inputs:
  var box=Rect2(87+i*160,82,90,88)
  sources[id]=box
  ink.draw_texture_rect(Art.texture("ingredients",id),box,false)
  ink.draw_string(host.body_font,box.position+Vector2(10,105),"×%d" % int(host.game.materials.get(id,0)),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("ebd1a3"))
  i+=1

func body(key:String,role:String,texture:Texture2D,longest:float,pose:Dictionary,payload:Dictionary={}):
 var b=Body.new();b.key=key;b.role=role;b.data=Art.geometry(texture,longest,str(texture.get_instance_id()))
 b.payload=payload;b.rotation=float(pose.get("a",0))
 b.position=bounded(b,Vector2(float(pose.get("x",.5)),float(pose.get("y",.7)))*WORLD,b.rotation)
 world.add_child(b);bodies[key]=b
 return b

func bounded(b,point:Vector2,angle:float) -> Vector2:
 var half:Vector2=b.data.size*.5
 var extent=Vector2(absf(cos(angle))*half.x+absf(sin(angle))*half.y,absf(sin(angle))*half.x+absf(cos(angle))*half.y)
 return point.clamp(Vector2(extent.x+2,-150+extent.y),Vector2(WORLD.x-extent.x-2,629-extent.y))

func supported_release(b,point:Vector2,angle:float) -> Vector2:
 point=bounded(b,point,angle)
 var half:Vector2=b.data.size*.5
 var reach=absf(sin(angle))*half.x+absf(cos(angle))*half.y
 var platforms:Array=[fire_area()]
 if station=="alchemy": platforms.append(Rect2(990,508,103,10))
 # Frozen drags can cross a support. Resume collisions above it rather than
 # placing half the vessel through the solid top and letting it fall below.
 for area in platforms:
  if point.x>area.position.x and point.x<area.end.x and point.y-reach<area.position.y and point.y+reach>area.position.y:
   point.y=area.position.y-reach-1
 return point

func synchronize():
 var s=work()
 var desired:Dictionary={"vessel":true,"stir":true,"bellows":true}
 var d=model.recipe(host.game,station)
 if station=="alchemy" and not d.inputs.has("bottle"): desired.finisher=true
 for p in s.pieces: desired[str(p.uid)]=true
 for output in s.outputs: desired[str(output.item.uid)]=true
 for key in bodies.keys():
  if not desired.has(key):
   if held==bodies[key]: held=null
   world.remove_child(bodies[key]);bodies[key].queue_free();bodies.erase(key)
 if not bodies.has("vessel"): body("vessel","vessel",Art.texture("tools","bowl" if station=="kitchen" else "mortar"),255,s.poses.get("vessel",{"x":.47,"y":.73}))
 if not bodies.has("stir"): body("stir","tool",Art.texture("tools","spoon" if station=="kitchen" else "pestle"),177,s.poses.get("stir",{"x":.63,"y":.65,"a":.35}))
 if not bodies.has("bellows"): body("bellows","tool",Art.texture("tools","bellows"),150,s.poses.get("bellows",{"x":.90,"y":.79,"a":0}))
 var finisher="mold" if d.id=="candles" else "flask"
 if bodies.has("finisher") and bodies.finisher.payload.get("tool","")!=finisher:
  world.remove_child(bodies.finisher);bodies.finisher.queue_free();bodies.erase("finisher")
 if desired.has("finisher") and not bodies.has("finisher"):
  body("finisher","tool",Art.texture("tools",finisher),112,s.poses.get("finisher",{"x":.65,"y":.75}),{"tool":finisher})
 for p in s.pieces:
  if not bodies.has(str(p.uid)):
   var portions=0
   for id in d.inputs:
    if id!="bottle": portions+=int(d.inputs[id])
   body(str(p.uid),"portion",Art.texture("ingredients",p.id),83 if p.id=="bottle" else (45 if portions>3 else 57),p,p)
 for output in s.outputs:
  if not bodies.has(str(output.item.uid)):
   body(str(output.item.uid),"product",preload("res://scripts/pixel_sprites.gd").texture_for(output.item,true),105,output,output)
 source_ink.queue_redraw()

func local_pointer(screen:Vector2) -> Vector2:
 return get_global_transform_with_canvas().affine_inverse()*screen/size*WORLD

func pick(point:Vector2):
 var found=null
 for b in bodies.values():
  if b.opaque_at(point) and (found==null or b.z_index>=found.z_index): found=b
 return found

func begin_hold(b,at:Vector2):
 if b.pose_pending: b.transform=b.requested_pose;b.pose_pending=false
 held=b;b.held=true;b.freeze=true;b.collision_layer=0;b.collision_mask=0
 motion=Motion.new();motion.setup(b.data,b.to_local(at),b.rotation,b.angular_velocity,at)
 previous_tip=tip(b)

func tip(b) -> Vector2:
 return b.to_global(Vector2(0,b.data.size.y*.40))

func _gui_input(event:InputEvent):
 if event is InputEventMouseMotion:
  pointer=event.position/size*WORLD
  if held==null:
   var hover=pick(pointer)
   for b in bodies.values(): b.highlight(b==hover)
   tooltip_text=""
   for id in sources:
    if sources[id].has_point(pointer): tooltip_text=P.MATERIALS[id].name+" · осталось %d" % int(host.game.materials.get(id,0))
   if RETURN.has_point(pointer): tooltip_text="Убрать в лавку. Нетронутое сырьё можно вернуть."
   mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!=null or not tooltip_text.is_empty() else Control.CURSOR_ARROW
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  pointer=event.position/size*WORLD
  for id in sources:
   if not sources[id].has_point(pointer): continue
   var result=model.take(host.game,station,id,pointer/WORLD)
   if result.ok:
    synchronize();begin_hold(bodies[str(result.piece.uid)],pointer);changed.emit()
   else: feedback.emit(result.get("text",""))
   accept_event();return
  var candidate=pick(pointer)
  if candidate!=null: begin_hold(candidate,pointer);accept_event()

func _input(event:InputEvent):
 if not is_instance_valid(held): return
 if event is InputEventMouseMotion: pointer=local_pointer(event.position)
 elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
  motion.turn(PI*.5);get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
   pointer=local_pointer(event.position);release();get_viewport().set_input_as_handled()
  elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   motion.turn(-PI/12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else PI/12);get_viewport().set_input_as_handled()

func release():
 var b=held
 if b==null: return
 held=null
 b.release_at(supported_release(b,b.position,motion.angle),motion.angle,motion.release_velocity(),motion.angular_velocity)
 var result:Dictionary={}
 if RETURN.has_point(pointer):
  if b.role=="portion": result=model.return_piece(host.game,station,b.key)
  elif b.role=="product":
   result=model.store(host.game,station,b.key)
   if result.ok: host.refresh()
 elif b.key=="vessel" and station=="kitchen" and PLATE.has_point(b.position) and work().phase=="ready": result=model.finish(host.game,station,"plate")
 elif station=="alchemy" and OUTLET.has_point(b.position):
  if b.role=="portion" and b.payload.id=="bottle": b.payload.outlet=true
 if result.has("text") and not str(result.text).is_empty(): feedback.emit(str(result.text))
 synchronize();save_poses();changed.emit()

func on_fire() -> bool:
 var b=vessel()
 if not is_instance_valid(b) or b.held: return false
 var area=fire_area()
 var bottom=b.position.y+absf(cos(b.rotation))*b.data.size.y*.48+absf(sin(b.rotation))*b.data.size.x*.5
 return b.position.x>area.position.x and b.position.x<area.end.x and absf(bottom-area.position.y)<35 and absf(b.rotation)<.45

func save_poses():
 if host==null or not is_instance_valid(world): return
 var s=work()
 for key in bodies:
  var b=bodies[key]
  var pose={"x":b.position.x/WORLD.x,"y":b.position.y/WORLD.y,"a":b.rotation}
  if b.role in ["portion","product"]:
   for field in pose: b.payload[field]=pose[field]
  else: s.poses[key]=pose
 host.persist()

func _physics_process(delta:float):
 if not is_instance_valid(world): return
 elapsed+=delta
 if is_instance_valid(held):
  var anchor=pointer.clamp(Vector2(15,-50),Vector2(1085,620))
  motion.step(delta,anchor)
  held.rotation=motion.angle;held.position=bounded(held,anchor-motion.grab.rotated(motion.angle),motion.angle)
  held.force_update_transform()
 var b=vessel()
 if not is_instance_valid(b): return
 var s=work()
 var altered=false
 for p in s.pieces:
  if not bodies.has(str(p.uid)): continue
  var object=bodies[str(p.uid)]
  var local=b.to_local(object.position)
  var inside=p.id!="bottle" and not object.held and Rect2(Vector2(-b.data.size.x*.32,-b.data.size.y*.46),Vector2(b.data.size.x*.64,b.data.size.y*.55)).has_point(local)
  if inside!=bool(p.inside): p.inside=inside;altered=true
  var filling=PLATE if station=="kitchen" else OUTLET
  p.outlet=p.id=="bottle" and not object.held and filling.has_point(object.position)
 pumping=is_instance_valid(held) and held.key=="bellows" and fire_area().grow(110).has_point(pointer) and motion.pivot_velocity.length()>30
 if is_instance_valid(held) and held.key=="stir":
  var point=tip(held)
  var in_bowl=Rect2(Vector2(-b.data.size.x*.36,-b.data.size.y*.5),Vector2(b.data.size.x*.72,b.data.size.y*.65)).has_point(b.to_local(point))
  if in_bowl:
   var amount=0.0
   if station=="kitchen":
    var centre=b.to_global(Vector2(0,-b.data.size.y*.2))
    if point.distance_to(centre)>14 and previous_tip.distance_to(centre)>14:
     amount=absf(wrapf((point-centre).angle()-(previous_tip-centre).angle(),-PI,PI))/(TAU*2.5)
   else: amount=minf(40,point.distance_to(previous_tip))/900.0
   var progress=model.mix(host.game,station,amount)
   if progress.ok: altered=true
  previous_tip=point
 var phase:String=s.phase
 model.warm(host.game,station,delta*(1.8 if pumping else 1),on_fire(),not b.held and PLATE.has_point(b.position))
 if phase!=s.phase: altered=true
 pouring=false
 if station=="alchemy" and s.phase=="ready":
  var receiver=null
  for p in s.pieces:
   if p.id=="bottle" and p.outlet:
    receiver=bodies.get(str(p.uid))
    break
  if not model.recipe(host.game,station).inputs.has("bottle") and bodies.has("finisher"):
   var tool=bodies.finisher
   if not tool.held and OUTLET.has_point(tool.position): receiver=tool
  if is_instance_valid(receiver):
   pouring=true;pour_time+=delta;pour_target=receiver.to_global(Vector2(0,-receiver.data.size.y*.40))
   if pour_time>=1.1:
    var finished=model.finish(host.game,station,"mold" if s.recipe=="candles" else "flask")
    if finished.ok: feedback.emit(finished.text);altered=true;pour_time=0;pouring=false
 elif station=="kitchen" and s.phase=="ready" and not b.held and PLATE.has_point(b.position):
  var packages=s.pieces.filter(func(p): return p.id=="bottle" and p.outlet).size()
  if packages>=int(model.recipe(host.game,station).inputs.get("bottle",0)):
   var finished=model.finish(host.game,station,"plate")
   if finished.ok: feedback.emit(finished.text);altered=true
 if not pouring: pour_time=0
 if altered:
  synchronize();changed.emit()
 persist_timer+=delta
 if persist_timer>2:
  persist_timer=0;save_poses()

func _process(_delta):
 if not is_instance_valid(world): return
 var pixels=Vector2i((size*get_global_transform_with_canvas().get_scale().abs()).round())
 if world.size!=pixels:
  world.size=pixels
  display.size=size
  var ratio=Vector2(pixels)/WORLD
  world.canvas_transform=Transform2D(Vector2(ratio.x,0),Vector2(0,ratio.y),Vector2.ZERO)
