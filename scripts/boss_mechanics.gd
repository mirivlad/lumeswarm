extends RefCounted
const BIOMES=preload("res://scripts/biomes.gd")
const GOLD=Color("#ffd079")
const LIMIT=12
var hazards: Array[Dictionary]=[]

func reset() -> void:
	hazards.clear()

func mode(e: Dictionary) -> String:
	return BIOMES.MODES[e.variant][e.stage]

func add(kind: String, p: Vector2, width: float, delay: float, duration: float, extra: Dictionary={}) -> void:
	if hazards.size()>=LIMIT: return
	var h={"kind":kind,"p":p,"r":width,"delay":delay,"life":duration,"hit":false,"activated":false}
	h.merge(extra,true)
	hazards.append(h)

func combo_modes(e: Dictionary,sector: int) -> Array:
	var main=mode(e)
	var result=[main]
	var count=1 if sector<19 else (2 if sector<29 else 3)
	# At most one movement/beam mechanic and one extra spatial trap.
	# Always include a projectile or support attack so warning zones do not cover the arena.
	var projectile=["fan","cross","lanes","spiral","summon","shield","repair"]
	var spatial=["mine","gravity","wall","sweep"]
	var pool=projectile.duplicate()
	if main in projectile: pool=spatial.duplicate()
	if count>=2:
		result.append(pool[(e.variant+e.stage+e.pattern)%pool.size()])
	if count>=3:
		var third=projectile.duplicate()
		for used in result: third.erase(used)
		result.append(third[(e.variant+e.stage+e.pattern+2)%third.size()])
	return result

func attack(g,e: Dictionary) -> void:
	var modes=combo_modes(e,g.director.sector)
	e.combo=modes
	# Extras share the same attack window; primary owns the beam/dash state.
	for i in range(1,modes.size()): perform(g,e,modes[i])
	perform(g,e,modes[0])
	if int(e.get("difficulty",1))==0:
		if modes[0]=="beam": return
		e.attacks+=1
		e.pattern+=1
		e.fire=2.35-e.stage*0.18
		g.visuals.pulse(e.p,BIOMES.COLORS[e.variant],55,0.35)
		g.visuals.impact.add("charge",e.p,70,BIOMES.COLORS[e.variant],0.45)
		return
	# The longest constituent attack owns the cycle completion time.
	var duration=0.35
	for m in modes:
		duration=maxf(duration,float({"beam":1.70,"dash":2.10,"mine":1.85,"gravity":2.55,"wall":1.75,"sweep":1.70,"shield":1.65}.get(m,0.35)))
	e.attack_pending=duration
	e.pattern+=1
	e.fire=1.15
	g.visuals.pulse(e.p,BIOMES.COLORS[e.variant],55,0.35)
	g.visuals.impact.add("charge",e.p,70,BIOMES.COLORS[e.variant],0.45)

func perform(g,e: Dictionary,m: String) -> void:
	var stage: int=e.stage
	var easy=int(e.get("difficulty",1))==0
	var aim: Vector2=e.p.direction_to(g.player)
	if m in ["fan","cross","lanes","spiral"]: g.sound("boss_volley")
	elif m in ["beam","dash","mine","wall","sweep","gravity"]: g.sound("boss_charge")
	elif m in ["shield","repair","summon"]: g.sound("boss_support")
	match m:
		"fan": g.spread(e.p+Vector2(0,35),aim,(5 if easy else 6)+stage*2,0.28 if easy else 0.26,175+stage*22 if easy else 190+stage*25+minf(g.director.sector*1.5,50))
		"cross":
			g.spread(e.p+Vector2(-45,20),aim.rotated(-0.45),4,0.23,200 if easy else 220+minf(g.director.sector*1.5,45))
			g.spread(e.p+Vector2(45,20),aim.rotated(0.45),4,0.23,200 if easy else 220+minf(g.director.sector*1.5,45))
		"summon":
			for i in range(2+int(stage==2)):
				if g.enemies.size()<g.director.enemy_budget():
					g.spawn_kind(["rammer","scout","gunner"][i],e.p+Vector2((i-0.5)*75,35))
			g.spread(e.p,Vector2.DOWN,3,0.36,170)
		"beam":
			e.aim=aim
			e.beam_origin=e.p
			e.warning=1.15
			return
		"lanes":
			for i in range(5):
				if i!=e.pattern%5: g.enemy_shot(Vector2(48+i*96,e.p.y+35),Vector2.DOWN,155+stage*18 if easy else 170+stage*20+minf(g.director.sector*1.5,45),7)
		"spiral":
			for i in range(4+stage):
				var angle=e.pattern*0.47+i*0.18
				g.enemy_shot(e.p,Vector2.from_angle(angle),180+stage*20 if easy else 195+stage*22+minf(g.director.sector*1.5,50),5)
				g.enemy_shot(e.p,Vector2.from_angle(angle+PI),180+stage*20 if easy else 195+stage*22+minf(g.director.sector*1.5,50),5)
		"mine":
			add("mine",g.player.clamp(Vector2(65,180),Vector2(415,790)),62+stage*8,1.05,0.45)
			if stage>=1: add("mine",Vector2(clampf(g.player.x+(-110 if e.pattern%2==0 else 110),65,415),clampf(g.player.y-70,180,790)),49,1.35,0.45)
		"gravity":
			add("gravity",g.player.clamp(Vector2(100,230),Vector2(380,760)),108,0.85,1.65)
			g.spread(e.p,aim,3,0.4,165)
		"dash":
			var lane=clampf(g.player.x,75,405)
			add("dash",Vector2(lane,180),48,1.2,0.7)
			e.dash_x=lane
			e.dash_wait=1.2
			e.dash_time=0.0
		"shield":
			e.guard=1.65
			g.visuals.pulse(e.p,Color("#9beeff"),120,0.7)
			g.spread(e.p,aim,4,0.32,175)
		"repair":
			if int(e.get("repaired_stage",-1))!=stage:
				e.repaired_stage=stage
				var ceiling=int(ceil(float(e.maxhp)*[1.0,0.66,0.33][stage]))
				e.hp=mini(ceiling,e.hp+int(e.maxhp*0.055))
				g.visuals.pulse(e.p,Color("#70ff9b"),125,0.8)
			g.spread(e.p,aim,3,0.32,180)
		"wall":
			var gap=clampf(g.player.x+(85 if e.pattern%2==0 else -85),100,380)
			add("wall",Vector2(gap,clampf(g.player.y,300,770)),60,1.3,0.4)
		"sweep":
			var lane=clampf(g.player.x,55,425)
			add("sweep",Vector2(lane,160),42+stage*5,1.15,0.5)

func advance(g,dt: float) -> void:
	for i in range(hazards.size()-1,-1,-1):
		var h=hazards[i]
		var active_dt=maxf(0,dt-maxf(0,h.delay))
		h.delay-=dt
		if h.delay>0: continue
		if not h.activated:
			h.activated=true
			var c=Color("#b28aff") if h.kind=="gravity" else Color("#ff8050") if h.kind=="mine" or h.kind=="dash" else Color("#ff5eae")
			g.visuals.impact.add(h.kind,h.p,h.r,c,maxf(0.85,h.life+0.35))
			g.shake=maxf(g.shake,8.0 if h.kind=="gravity" else 12.0)
			g.sound("boss_beam" if h.kind in ["wall","sweep"] else "boss_gravity" if h.kind=="gravity" else "boss_impact")
		h.life-=active_dt
		if h.life<=0:
			hazards.remove_at(i)
			continue
		var d: Vector2=h.p-g.player
		var inside=false
		match h.kind:
			"mine": inside=d.length()<h.r
			"wall": inside=absf(d.y)<22 and absf(d.x)>h.r
			"dash","sweep": inside=absf(d.x)<h.r and g.player.y>=h.p.y
			"gravity":
				if d.length()<h.r:
					var pull=d.normalized()*minf(125.0,d.length()*2)*active_dt
					g.player=g.clamp_position(g.player+pull)
					g.target=g.clamp_position(g.target+pull)
					inside=d.length()<23
		if inside and not h.hit:
			h.hit=true
			g.hurt_player()
			if g.state!="run": return

func draw(canvas: Node2D) -> void:
	for h in hazards:
		var active=h.delay<=0
		var c=Color("#ff5e7d") if active else Color("#ffcf76")
		var alpha=0.07 if active else 0.15
		match h.kind:
			"mine","gravity":
				if h.kind=="gravity": c=Color("#d09dff")
				canvas.draw_circle(h.p,h.r,Color(c,alpha))
				canvas.draw_arc(h.p,h.r,0,TAU,48,Color(c,0.9),3,true)
				if h.kind=="gravity":
					for i in range(3): canvas.draw_arc(h.p,h.r*(0.25+i*0.22),canvas.world_time*2+i,canvas.world_time*2+i+PI*1.4,32,Color(c,0.65),2,true)
				else: canvas.draw_circle(h.p,5,c)
			"wall":
				for rect in [Rect2(0,h.p.y-22,maxf(0,h.p.x-h.r),44),Rect2(h.p.x+h.r,h.p.y-22,maxf(0,480-h.p.x-h.r),44)]:
					canvas.draw_rect(rect,Color(c,alpha))
					canvas.draw_rect(rect,Color(c,0.85),false,2)
			"dash","sweep":
				var rect=Rect2(h.p.x-h.r,h.p.y,h.r*2,854-h.p.y)
				canvas.draw_rect(rect,Color(c,alpha))
				canvas.draw_rect(rect,Color(c,0.85),false,2)
