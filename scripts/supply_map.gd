extends Control
## The map is the selector: buildings, our shop and the wagons are interactive.
signal place_selected(id:String)
const R=preload("res://scripts/supply_routes.gd")
var host:Control
var selected:String=""
var hovered:String=""
var elapsed:float=0
var hotspots:Dictionary={}
var art:Texture2D
const ROADS={
 "market":[],"smith":[Vector2(.60,.45)],"weaver":[Vector2(.56,.56)],
 "farmer":[Vector2(.23,.61),Vector2(.23,.51),Vector2(.29,.48),Vector2(.35,.47),Vector2(.46,.44)],
 "herbalist":[Vector2(.23,.30),Vector2(.25,.38),Vector2(.23,.46),Vector2(.29,.48),Vector2(.35,.47),Vector2(.46,.44)],
 "apiary":[Vector2(.22,.48),Vector2(.29,.48),Vector2(.35,.47),Vector2(.46,.44)],
 "mill":[Vector2(.34,.62),Vector2(.42,.66),Vector2(.49,.66),Vector2(.52,.58)],
 "dairy":[Vector2(.40,.75),Vector2(.44,.70),Vector2(.49,.66),Vector2(.52,.58)],
 "mine":[Vector2(.82,.32),Vector2(.78,.36),Vector2(.77,.45),Vector2(.735,.48),Vector2(.70,.48),Vector2(.65,.45),Vector2(.60,.45)],
 "caravan":[Vector2(.80,.75),Vector2(.77,.66),Vector2(.79,.59),Vector2(.76,.53),Vector2(.735,.48),Vector2(.70,.48),Vector2(.65,.45),Vector2(.60,.45)]}

func _ready():
 name="SupplyMap"
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 art=load("res://assets/detail/supply-map-v1.png")
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 add_hotspot("shop",R.SHOP,"Сорочий двор",Vector2(-112,24))
 for p in R.PLACES:
  var offset=Vector2(-48,22)
  if p.id=="market": offset=Vector2(-118,-14)
  elif p.id=="smith": offset=Vector2(18,-15)
  add_hotspot(p.id,p.point,p.short,offset)
 draw.connect(paint_routes)

func add_hotspot(id:String,point:Vector2,title:String,offset:Vector2):
 var button=Button.new()
 button.name="MapPlace_"+id
 button.position=point*size-Vector2(29,27)
 button.size=Vector2(58,53)
 button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 for state in ["normal","hover","pressed","focus"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
 button.tooltip_text="Наша лавка" if id=="shop" else R.place(id).name
 button.mouse_entered.connect(func(): hovered=id; queue_redraw())
 button.mouse_exited.connect(func(): hovered=""; queue_redraw())
 button.pressed.connect(func(): selected=id; place_selected.emit(id); queue_redraw())
 add_child(button);hotspots[id]=button
 var label=Label.new()
 label.text=title
 label.position=point*size+offset
 var width=host.body_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+12
 label.size=Vector2(width,25)
 var tag=Panel.new()
 tag.name="MapLabel_"+id
 tag.position=label.position;tag.size=label.size
 tag.mouse_filter=Control.MOUSE_FILTER_STOP
 tag.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 tag.mouse_entered.connect(func(): hovered=id)
 tag.mouse_exited.connect(func(): hovered="")
 tag.gui_input.connect(func(event):
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
   selected=id;place_selected.emit(id);tag.accept_event())
 var paper=StyleBoxFlat.new()
 paper.bg_color=Color(.89,.78,.57,.91)
 paper.border_color=Color(.42,.29,.16,.65)
 paper.set_border_width_all(1)
 tag.add_theme_stylebox_override("panel",paper)
 add_child(tag)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size",15)
 label.add_theme_color_override("font_color",host.INK)
 label.add_theme_color_override("font_shadow_color",Color("f5dfb5"))
 label.add_theme_constant_override("shadow_offset_x",1)
 label.add_theme_constant_override("shadow_offset_y",1)
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(label)

func _process(delta:float):
 elapsed+=delta
 queue_redraw()

func route(id:String) -> PackedVector2Array:
 var points=PackedVector2Array([R.place(id).point*size])
 for point in ROADS.get(id,[]): points.append(point*size)
 points.append(R.SHOP*size)
 return points

func route_position(points:PackedVector2Array,progress:float) -> Vector2:
 var total=0.0
 for i in range(points.size()-1): total+=points[i].distance_to(points[i+1])
 var remaining=total*progress
 for i in range(points.size()-1):
  var length=points[i].distance_to(points[i+1])
  if remaining<=length: return points[i].lerp(points[i+1],remaining/maxf(1,length))
  remaining-=length
 return points[-1]

func paint_routes():
 if art!=null: draw_texture_rect(art,Rect2(Vector2.ZERO,size),false)
 for order in host.game.orders:
  var p=R.place(str(order.supplier))
  if p.is_empty(): continue
  var points=route(p.id)
  var ready=int(order.ready_day)<=host.game.day
  var color=Color("526640") if ready else Color("875b34")
  for i in range(points.size()-1):
   var length=points[i].distance_to(points[i+1])
   var count=maxi(1,int(length/12))
   for n in range(count):
    var t=(float(n)+fposmod(elapsed*.4,1))/count
    draw_line(points[i].lerp(points[i+1],t),points[i].lerp(points[i+1],minf(1,t+5/maxf(1,length))),Color(color,.65),2)
  var start=int(order.get("ordered_day",int(order.ready_day)-int(p.days)))
  var progress=1.0 if ready else clampf(float(host.game.day-start)/maxi(1,int(order.ready_day)-start),.03,.94)
  var location=route_position(points,progress)
  location.y+=sin(elapsed*3)*1.1 if not ready else 0
  draw_cart(location,color)
 if selected!="shop" and not selected.is_empty() and not host.game.orders.any(func(o): return str(o.supplier)==selected):
  var place=R.place(selected)
  if not place.is_empty(): draw_polyline(route(place.id),Color(.44,.28,.13,.35),2)
 for p in R.PLACES:
  var point:Vector2=p.point*size
  var active=hovered==p.id or selected==p.id
  draw_circle(point,10,Color("ead3a2"))
  draw_circle(point,10,Color("866039"),false,2)
  draw_circle(point,3,Color("6b3e24"))
  if active: draw_circle(point,22,Color("d9a94d"),false,2.5)
  if host.game.orders.any(func(o): return str(o.supplier)==p.id):
   draw_circle(point+Vector2(12,-10),5,Color("537147"))
 var shop=R.SHOP*size
 draw_circle(shop,12,Color("853f2f"))
 draw_line(shop+Vector2(-5,0),shop+Vector2(5,0),Color("efd093"),2)
 draw_line(shop+Vector2(0,-5),shop+Vector2(0,5),Color("efd093"),2)
 if hovered=="shop" or selected=="shop": draw_circle(shop,24,Color("d9a94d"),false,2.5)

func draw_cart(at:Vector2,color:Color):
 draw_circle(at+Vector2(-7,8),4,Color("4e3425"))
 draw_circle(at+Vector2(8,8),4,Color("4e3425"))
 draw_rect(Rect2(at-Vector2(13,6),Vector2(26,14)),Color("b38a4d"))
 draw_rect(Rect2(at-Vector2(13,6),Vector2(26,14)),color,false,2)
 draw_arc(at+Vector2(0,-5),13,PI,TAU,12,Color("ead5ad"),7)
 draw_line(at+Vector2(13,4),at+Vector2(23,1),color,2)
