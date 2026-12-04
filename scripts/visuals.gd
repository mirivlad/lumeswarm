extends RefCounted
## Low-cost layered textures plus bounded, procedural effects.
const NEBULA = preload("res://assets/backgrounds/nebula.png")
const CURRENTS = preload("res://assets/backgrounds/currents.png")
const GLOW = preload("res://assets/backgrounds/glow.png")
const LIVING = preload("res://assets/backgrounds/living.png")
const RUINS = preload("res://assets/backgrounds/ruins.png")
const ICE = preload("res://assets/backgrounds/ice.png")
const RIFT = preload("res://assets/backgrounds/rift.png")
const DAMAGE = preload("res://assets/backgrounds/damage.png")
const BIOMES = preload("res://scripts/biomes.gd")
const BACKGROUNDS = [preload("res://assets/backgrounds/nebula.png"),preload("res://assets/backgrounds/living.png"),preload("res://assets/backgrounds/ruins.png"),preload("res://assets/backgrounds/ice.png"),preload("res://assets/backgrounds/rift.png"),preload("res://assets/backgrounds/ash.png"),preload("res://assets/backgrounds/coral.png"),preload("res://assets/backgrounds/magnetar.png"),preload("res://assets/backgrounds/forge.png"),preload("res://assets/backgrounds/void.png"),preload("res://assets/backgrounds/storm.png"),preload("res://assets/backgrounds/garden.png"),preload("res://assets/backgrounds/ocean.png"),preload("res://assets/backgrounds/dust.png"),preload("res://assets/backgrounds/mirror.png"),preload("res://assets/backgrounds/hive.png"),preload("res://assets/backgrounds/aurora.png"),preload("res://assets/backgrounds/ember.png"),preload("res://assets/backgrounds/temple.png"),preload("res://assets/backgrounds/horizon.png")]
const SIZE = Vector2(480,854)
var impact = preload("res://scripts/impact_fx.gd").new()
var stars: Array[Vector4] = []
var rings: Array[Dictionary] = []
var trail: Array[Vector2] = []
var time = 0.0
var trail_clock = 0.0

func _init() -> void:
	var rand = RandomNumberGenerator.new()
	rand.seed = 87103
	for i in range(115):
		stars.append(Vector4(rand.randf_range(0,480),rand.randf_range(0,854),rand.randf_range(0.25,1.0),rand.randf_range(0,TAU)))

func reset() -> void:
	impact.reset()
	rings.clear()
	trail.clear()
	trail_clock = 0.0

func pulse(pos: Vector2, color: Color, radius: float, duration: float = 0.42) -> void:
	if rings.size() >= 28:
		rings.pop_front()
	rings.append({"p":pos,"c":color,"r":radius,"age":0.0,"duration":duration})

func advance(dt: float, pos: Vector2, running: bool) -> void:
	time += dt * (1.0 if running else 0.25)
	if not running:
		return
	impact.advance(dt)
	for i in range(rings.size()-1,-1,-1):
		rings[i].age += dt
		if rings[i].age >= rings[i].duration:
			rings.remove_at(i)
	for i in range(trail.size()):
		trail[i].y += dt * 235.0
	trail_clock += dt
	if trail_clock >= 0.025:
		trail_clock = 0.0
		trail.push_front(pos+Vector2(0,17))
		if trail.size() > 20:
			trail.pop_back()

func tiled(canvas: Node2D, tex: Texture2D, offset: Vector2, modulate_color: Color) -> void:
	var x = fposmod(offset.x,SIZE.x)
	var y = fposmod(offset.y,SIZE.y)
	for dx in [-1,0]:
		for dy in [-1,0]:
			canvas.draw_texture_rect(tex,Rect2(Vector2(x+dx*SIZE.x,y+dy*SIZE.y),SIZE),false,modulate_color)

func background(canvas: Node2D, pos: Vector2, biome: int = 0) -> void:
	var tex: Texture2D = BACKGROUNDS[biome]
	tiled(canvas,tex,Vector2((240-pos.x)*0.065,time*78),Color.WHITE)
	tiled(canvas,CURRENTS,Vector2((240-pos.x)*0.24,time*195),Color(BIOMES.COLORS[biome],0.65))
	for s in stars:
		var depth = s.z
		var point = Vector2(fposmod(s.x+(240-pos.x)*depth*0.26,480),fposmod(s.y+time*(70+depth*475),854))
		var brightness = (0.25+depth*0.5)*(0.88+0.12*sin(time*2+s.w))
		var c = Color(0.55,0.82,1,brightness)
		if depth > 0.66:
			canvas.draw_line(point,point-Vector2(0,14+depth*50),Color(c,brightness*0.52),1.0,true)
		canvas.draw_circle(point,0.5+depth*1.1,c)

	# Near objects make forward motion evident even on empty battlefields.
	for i in range(17):
		var depth = 0.55+float(i%4)*0.15
		var point=Vector2(fposmod(i*173.7+(240-pos.x)*depth*0.45,560)-40,fposmod(i*117.3+time*(270+depth*280),1000)-70)
		var r=13.0+float(i%5)*7
		var c=Color(BIOMES.COLORS[biome],0.20)
		var motif=BIOMES.MOTIFS[biome]
		match motif:
			"grid","crystal":
				var corners=PackedVector2Array([point+Vector2(-r,0),point+Vector2(0,-r*1.6),point+Vector2(r,0),point+Vector2(0,r*1.6),point+Vector2(-r,0)])
				canvas.draw_polyline(corners,c,2.0,true)
			"cell","rings":
				canvas.draw_arc(point,r,0,TAU,24,c,2.0,true)
				canvas.draw_arc(point,r*0.6,0,TAU,16,Color(c,0.08),1.0,true)
			_:
				canvas.draw_line(point,point-Vector2(0,r*2.7),c,2.0+depth,true)
				canvas.draw_circle(point,r*0.15,c)

func glow(canvas: Node2D,pos: Vector2,radius: float,c: Color) -> void:
	canvas.draw_texture_rect(GLOW,Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),false,c)

func underlay(canvas: Node2D) -> void:
	for i in range(trail.size()-1,-1,-1):
		var a = 1.0-float(i)/20.0
		glow(canvas,trail[i],10.0+12.0*a,Color(0.15,0.85,1,a*0.48))
		if i > 0:
			canvas.draw_line(trail[i],trail[i-1],Color(0.3,0.9,1,a*0.3),1.5+3*a,true)

func engine(canvas: Node2D,pos: Vector2,scale_: float) -> void:
	if scale_<=0.01: return
	var p=pos+Vector2(0,19)*scale_
	var length=(54+8*sin(time*34)+6*sin(time*53))*scale_
	var w=7*scale_
	var tip=p+Vector2(0,length)
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-w*2,0),tip,p+Vector2(w*2,0)]),Color(0.10,0.65,1,0.16))
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-w,0),p+Vector2(0,length*0.72),p+Vector2(w,0)]),Color(0.23,0.92,1,0.75))
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-w*0.4,0),p+Vector2(0,length*0.36),p+Vector2(w*0.4,0)]),Color(0.9,1,1,0.95))
	glow(canvas,p,24*scale_,Color(0.15,0.85,1,0.65))

func overlay(canvas: Node2D) -> void:
	impact.draw(canvas)
	for ring in rings:
		var t = clampf(ring.age/ring.duration,0,1)
		var a = 1.0-t
		var r = maxf(2,ring.r*(1.0-pow(1-t,2)))
		glow(canvas,ring.p,r*0.8,Color(ring.c,a*0.18))
		canvas.draw_arc(ring.p,r,0,TAU,32,Color(ring.c,a*0.7),1.0+a*2.0,true)
		if t < 0.22:
			glow(canvas,ring.p,ring.r*0.5,Color(1,1,1,(1-t/0.22)*0.65))

func damage_overlay(canvas: Node2D, hit: float, health: float) -> void:
	var critical = (0.25+0.16*sin(time*6)) if health<=0.35 else 0.0
	var strength = maxf(critical,clampf(hit/0.65,0,1)*0.95)
	if strength > 0:
		canvas.draw_texture_rect(DAMAGE,Rect2(Vector2.ZERO,SIZE),false,Color(1,1,1,strength))
		if hit>0.40:
			canvas.draw_rect(Rect2(Vector2.ZERO,SIZE),Color(1,0.08,0.14,(hit-0.40)*0.48))
