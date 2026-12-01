extends Control
## Native vector rendition of the reference mark; uniform card, no white corner fragments.
var font=SystemFont.new()

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 font.font_names=PackedStringArray(["Segoe UI"])
 font.font_weight=600
 resized.connect(queue_redraw)

func _draw():
 var unit=size/Vector2(168,168)
 var factor=minf(unit.x,unit.y)
 # Every edge uses the same uninterrupted background.
 var box=StyleBoxFlat.new()
 box.bg_color=Color("222832")
 box.set_corner_radius_all(roundi(27*factor))
 draw_style_box(box,Rect2(Vector2.ZERO,size))
 var offset=Vector2(0,9)*factor
 var scale_value=Vector2(168,149)*factor/Vector2(131,116)
 draw_set_transform(offset,0,scale_value)
 var gold=Color("e4b867")
 var teal=Color("298a91")
 draw_polyline(PackedVector2Array([Vector2(56,17),Vector2(47,22),Vector2(56,27)]),gold,1.5,true)
 draw_line(Vector2(65,14),Vector2(60,32),Color("90a9a0"),1.5,true)
 draw_polyline(PackedVector2Array([Vector2(72,18),Vector2(81,23),Vector2(71,28)]),Color("529a9a"),1.5,true)
 draw_polyline(PackedVector2Array([Vector2(23,70),Vector2(36,35),Vector2(43,35),Vector2(57,70),Vector2(51,70),Vector2(47,61),Vector2(31,61),Vector2(28,70),Vector2(23,70)]),gold,1.2,true)
 draw_polyline(PackedVector2Array([Vector2(33,56),Vector2(39.5,39),Vector2(46,56),Vector2(33,56)]),gold,1.2,true)
 draw_polyline(PackedVector2Array([Vector2(47,47),Vector2(53,70),Vector2(59,70),Vector2(64,54),Vector2(69,70),Vector2(75,70),Vector2(83,45),Vector2(77,45),Vector2(72,61),Vector2(67,47),Vector2(62,47),Vector2(56,62),Vector2(52,47)]),Color("79a19a"),1.2,true)
 var outer=Curve2D.new()
 outer.add_point(Vector2(74,44))
 outer.add_point(Vector2(74,35))
 outer.add_point(Vector2(86,35),Vector2(-6,0),Vector2(21,0))
 outer.add_point(Vector2(87,70),Vector2(20,0))
 outer.add_point(Vector2(79,70))
 draw_polyline(outer.tessellate(6,.6),teal,1.3,true)
 var inner=Curve2D.new()
 inner.add_point(Vector2(80,44))
 inner.add_point(Vector2(80,40))
 inner.add_point(Vector2(87,40),Vector2(-4,0),Vector2(14,0))
 inner.add_point(Vector2(87,65),Vector2(13,0))
 inner.add_point(Vector2(82,65))
 draw_polyline(inner.tessellate(6,.6),teal,1.3,true)
 draw_set_transform(Vector2.ZERO)
 var font_size=roundi(13.8*factor)
 var caption="AlexWorldDev"
 var width=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 draw_string(font,Vector2((size.x-width)*.5,128*factor),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("f4ead3"))
