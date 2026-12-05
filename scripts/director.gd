extends RefCounted
## Scripted wave shapes with escalating sectors, independent of player upgrades.
const BIOMES = preload("res://scripts/biomes.gd")
const NAMES = BIOMES.NAMES
const PHASES = ["Разведка", "Эскадрилья", "Передышка", "Штурм", "Засада", "Страж"]
const PHASE_ENDS = [9.0, 20.0, 27.0, 42.0, 55.0]
const POOLS = [
	[["scout"],["scout","gunner","interceptor"],["scout"],["gunner","heavy","rammer"],["sniper","gunner","interceptor"]],
	[["scout","rammer"],["rammer","interceptor","gunner"],["scout"],["carrier","heavy","rammer"],["sniper","carrier","gunner"]],
	[["gunner","interceptor"],["sniper","heavy","interceptor"],["scout"],["heavy","carrier","gunner"],["sniper","heavy","carrier"]]
]
const EXTRA_POOLS = [
	[["scout","interceptor"],["gunner","interceptor"],["scout"],["heavy","sniper","gunner"],["heavy","interceptor","sniper"]],
	[["rammer","scout"],["carrier","gunner"],["scout"],["carrier","rammer","sniper"],["heavy","carrier","interceptor"]]
]
const TRANSITION_DURATION = 5.8
var switched = false
var death_pos = Vector2.ZERO
var death_variant = 0
var entry_pos = Vector2.ZERO
var sector_kills = 0
var quota = 22
var sector = 0
var difficulty=1
var clock = 0.0
var boss_at = 150.0
var phase = 0
var spawn_in = 0.7
var boss_active = false
var transition = 0.0
var bosses = 0

func reset(rng: RandomNumberGenerator = null) -> void:
	sector = 0
	sector_kills=0
	quota=22
	clock = 0.0
	boss_at=next_boss_time(rng) if rng!=null else 150.0
	phase = 0
	spawn_in = 0.7
	boss_active = false
	transition = 0.0
	bosses = 0
	switched = false

func next_boss_time(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(120.0,180.0)

# Legacy save metadata; no longer used for boss entry.
func next_quota(index: int, rng: RandomNumberGenerator) -> int:
	if index<8: return 22+index*2
	# Unbounded trend, with modest random variation after the introductory sectors.
	var base=22+index*2
	var spread=5+int((index-8)/5.0)
	return maxi(22,base+rng.randi_range(-spread,spread))

func record_kill() -> void:
	if not boss_active and transition<=0: sector_kills+=1

func biome() -> int:
	return sector % NAMES.size()

# Fixed sector/phase budgets: never scale to the player's current build.
func enemy_budget() -> int:
	if difficulty==0: return mini(90,[5,6,4,7,8,6][phase]+maxi(mini(sector,5),int(sector*0.75)))
	if difficulty==2: return mini(90,([5,6,4,9,10,10] if sector==0 else [6,9,4,12,14,10])[phase]+maxi(mini(sector,5),int(sector*0.75)))
	return mini(90,([5,6,4,9,10,10] if sector==0 else [6,9,4,12,14,10])[phase]+maxi(mini(sector,5),int(sector*0.75)))

func projectile_budget() -> int:
	if difficulty==0: return (25 if boss_active else [11,15,10,19,23,25][phase])+mini(sector*4,24)+mini(maxi(0,sector-6)*2,110)
	if difficulty==2: return (36 if boss_active else ([11,14,10,20,23,36] if sector==0 else [11,19,10,27,32,36])[phase])+mini(sector*4,24)+mini(maxi(0,sector-6)*2,110)
	return roundi(((36 if boss_active else ([11,14,10,20,23,36] if sector==0 else [11,19,10,27,32,36])[phase])+mini(sector*4,24)+mini(maxi(0,sector-6)*2,110))*0.8)

func tick(game, dt: float) -> void:
	if transition > 0:
		transition = maxf(0,transition-dt)
		game.transition_step(dt,TRANSITION_DURATION-transition)
		if transition<=1.35 and not switched:
			switched=true
			sector += 1
			sector_kills=0
			quota=next_quota(sector,game.rng)
			boss_at=next_boss_time(game.rng)
			clock=0
			phase=0
			spawn_in=0.9
			game.player=Vector2(240,270)
			game.target=game.player
			game.visuals.reset()
		if transition<=0:
			game.player=Vector2(240,650)
			game.target=game.player
			game.touch_id=-1
			game.mouse_held=false
			game.hp=mini(game.max_hp,game.hp+2)
			game.invuln=1.5
			game.announce("СЕКТОР %d • %s" % [sector+1,NAMES[biome()]],2.5)
		return
	if boss_active:
		return
	clock += dt
	if clock>=boss_at:
		phase=5
		boss_active=true
		game.spawn_kind("boss",Vector2(240,-75))
		game.announce("БОСС: "+game.BOSS_NAMES[biome()],2.0)
		if not game.smoke: game.music.begin_boss()
		return
	# Repeating wave schedule, independent of the sector deadline.
	var next_phase=4
	var cycle=fposmod(clock,55.0)
	for i in range(PHASE_ENDS.size()):
		if cycle<PHASE_ENDS[i]:
			next_phase=i
			break
	if phase!=next_phase:
		phase=next_phase
		spawn_in=0.4
	spawn_in -= dt
	if spawn_in > 0:
		return
	if game.enemies.size()>=enemy_budget():
		spawn_in=0.45
		return
	var pool = (POOLS+EXTRA_POOLS)[biome()%5][phase]
	if sector==0:
		pool = [["scout"],["scout","gunner"],["scout"],["gunner","rammer","scout"],["gunner","heavy","interceptor","sniper"]][phase]
	if biome()>=5 and phase!=2:
		var preferred = ["heavy","carrier","sniper","rammer","interceptor"][(biome()+phase)%5]
		pool=pool.duplicate()
		pool.append(preferred)
	var kind: String = pool[game.rng.randi_range(0,pool.size()-1)]
	var count = 1
	if difficulty==0:
		if phase == 1 and (sector>0 or game.rng.randf()<0.35): count = 2
		elif phase == 3 and sector>0: count = 2
		elif phase == 4 and sector>0: count = 2
	else:
		if phase == 1: count = 3
		elif phase == 3: count = 4
		elif phase == 4: count = 4
		if sector==0: count=mini(count,2 if phase==1 else 3)
	if phase!=2: count+=int(sector/4.0)
	else: count+=int(sector/12.0)
	# Keep individual formations within the playfield, distribute large waves in rows.
	var x = game.rng.randf_range(70,410)
	count = mini(count,enemy_budget()-game.enemies.size())
	for i in range(count):
		# Mixed formations: lead armor, ranged support, then a flank attacker.
		if difficulty!=0 and phase in [1,3,4] and i>0:
			var mixed=pool.duplicate()
			if phase>=3: mixed.append_array(["rammer","gunner","interceptor"])
			kind=mixed[game.rng.randi_range(0,mixed.size()-1)]
			if i==1 and phase==3: kind="gunner"
			if i==2 and phase>=3: kind="rammer"
		if difficulty!=0 and i==0 and phase==3 and sector>0: kind="heavy"
		var trait_ = ""
		if sector>=1 and game.rng.randf()<minf(0.35,0.12+sector*0.045):
			var options = ["shielded","swift"] if kind in ["scout","rammer","sniper"] else ["shielded","swift","burst"]
			trait_=options[game.rng.randi_range(0,options.size()-1)]
		var row=int(i/7.0)
		var columns=mini(7,count-row*7)
		var col=i%7
		var px=clampf(x+(col-(columns-1)*0.5)*56,25,455) if count<=5 else 35+col*410.0/maxi(1,columns-1)
		game.spawn_kind(kind,Vector2(px,-35-i*27 if count<=5 else -35-row*75-col*12),trait_)
	var intervals=[1.0,1.08,2.1,1.04,0.94] if difficulty==0 else ([1.0,2.0,2.5,2.55,2.25] if sector==0 else [1.0,1.65,2.5,1.85,1.55])
	spawn_in = intervals[phase]*(1.15 if difficulty==1 else 1.0)/(1.0+minf(sector*0.045,0.40))

func boss_defeated(game, wreck: Dictionary) -> void:
	if not boss_active: return
	boss_active=false
	bosses+=1
	transition=TRANSITION_DURATION
	switched=false
	death_pos=wreck.p
	death_variant=wreck.variant
	entry_pos=game.player
	game.begin_transition(wreck)
	if not game.smoke: game.music.end_boss()
