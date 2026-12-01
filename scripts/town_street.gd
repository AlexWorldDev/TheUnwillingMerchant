extends Control
var host:Control
var scene:String="normal"
var elapsed:float=0
var texture:TextureRect
var transition:float=0
var start_time:float=0
var animate:bool=true
const FRAMES={"festival":0,"war":1,"famine":2,"plague":3,"burned":4,"ghost":5,"rain":1}
const PLATES={
 "late_rain":["climate",0],"early_snow":["climate",1],"spring_thaw":["climate",2],"dry_heat":["climate",3],"locust_haze":["climate",4],"river_freeze":["climate",5],
 "market_boom":["trade",0],"shipyard_work":["trade",1],"road_repair":["trade",2],"new_houses":["trade",3],"granary_open":["trade",4],"empty_market":["trade",5],
 "procession":["politics",0],"council_day":["politics",1],"levy_muster":["politics",2],"mutiny_street":["politics",3],"night_watch":["politics",4],"guild_strike":["politics",5],
 "storm_damage":["disasters",0],"river_flood":["disasters",1],"landslide":["disasters",2],"rebuilding":["disasters",3],"fever_quarter":["disasters",4],"refugee_camp":["disasters",5]}
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 clip_contents=true
 animate=not "--ui-test" in OS.get_cmdline_user_args() or "--town-only" in OS.get_cmdline_user_args()
 var key=str(host.game.get_instance_id())+":"+scene
 if host.get_meta("town_scene_key","")!=key:
  host.set_meta("town_scene_key",key)
  host.set_meta("town_scene_start",host.time)
 start_time=float(host.get_meta("town_scene_start",0))
 if FRAMES.has(scene) or PLATES.has(scene):
  var atlas=AtlasTexture.new()
  atlas.atlas=load("res://assets/detail/town-%s-v3.png" % PLATES[scene][0]) if PLATES.has(scene) else load("res://assets/detail/town-states.png")
  var cell=atlas.atlas.get_size()/Vector2(3,2)
  var frame=int(PLATES[scene][1]) if PLATES.has(scene) else int(FRAMES[scene])
  atlas.region=Rect2(Vector2(frame%3,int(frame/3))*cell,cell)
  texture=TextureRect.new()
  texture.texture=atlas
  texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
  texture.size=size
  texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
  texture.modulate.a=0
  add_child(texture)
 draw.connect(paint)
func _process(delta:float):
 elapsed=host.time if animate else 0
 transition=minf(1,(host.time-start_time)*.7) if animate else 1
 if is_instance_valid(texture): texture.modulate.a=transition
 queue_redraw()
func paint():
 var weather:String=host.game.town.get("weather","")
 var fog=scene in ["plague","ghost","fever_quarter"] or weather in ["fog","smoke"]
 var rain=scene in ["rain","late_rain","river_flood"] or weather=="rain"
 var ash=scene=="burned" or weather=="ash"
 var snow=scene in ["famine","early_snow","river_freeze"] or weather=="snow"
 if fog:
  for n in range(6):
   var x=fposmod(elapsed*(6+n)+n*113,size.x+180)-90
   draw_circle(Vector2(x,size.y*(.30+n*.1)),80,Color(.62,.65,.62,.015+sin(elapsed+n)*.006))
 if rain or ash or snow:
  for n in range(42):
   var x=fposmod(n*67.3+elapsed*(19 if rain else 5),size.x)
   var y=fposmod(n*49.1+elapsed*(240 if rain else 18),size.y)
   if rain: draw_line(Vector2(x,y),Vector2(x-4,y+14),Color(.76,.84,.87,.35),1)
   else: draw_circle(Vector2(x,y),1 if ash else 1.6,Color(.85,.47,.16,.5) if ash else Color(.90,.92,.94,.6))
 if weather in ["leaves","dust","confetti"]:
  for n in range(25):
   var x=fposmod(n*83+elapsed*(12+n%5*3),size.x)
   var y=fposmod(n*47+elapsed*14+sin(elapsed+n)*12,size.y)
   var color=Color(.70,.45,.19,.4) if weather!="confetti" else [Color(.83,.47,.17,.6),Color(.65,.22,.27,.6),Color(.8,.73,.36,.6)][n%3]
   draw_line(Vector2(x,y),Vector2(x+3,y+2),color,1.5)
 if scene in ["war","levy_muster","council_day"]:
  for n in range(4):
   var x=size.x*(.20+n*.19)
   var base=Vector2(x,size.y*.20)
   var motion=sin(elapsed*2+n)*5
   draw_colored_polygon(PackedVector2Array([base,base+Vector2(0,35),base+Vector2(24+motion,30),base+Vector2(23,3)]),Color(.38,.10,.07,.65) if n%2==0 else Color(.12,.22,.38,.65))
 # Distant townspeople cross the lane, with fewer passers-by during crises.
 if scene not in ["ghost","burned","plague","fever_quarter"]:
  var traffic=mini(6,maxi(0,int(host.game.town.residents.filter(func(p): return p.alive and p.present).size()/25)))
  if scene in ["war","empty_market","night_watch"]: traffic=mini(2,traffic)
  for n in range(traffic):
   var x=fposmod(elapsed*(10+n*2)+n*157,size.x+30)-15
   var y=size.y*(.79+n*.025)
   var bob=sin(elapsed*5+n)*1.4
   var color=Color(.18+n*.03,.16+n*.025,.13+n*.03,.68)
   draw_circle(Vector2(x,y-12+bob),3.2,color)
   draw_colored_polygon(PackedVector2Array([Vector2(x-3,y-9+bob),Vector2(x+3,y-9+bob),Vector2(x+5,y+3),Vector2(x-5,y+3)]),color)
   draw_line(Vector2(x-2,y+3),Vector2(x-3+sin(elapsed*5)*2,y+9),color,2)
   draw_line(Vector2(x+2,y+3),Vector2(x+3-sin(elapsed*5)*2,y+9),color,2)
