extends RefCounted
## Scripted wave shapes with escalating sectors, independent of player upgrades.
const NAMES = ["ЗВЁЗДНАЯ ПУСТОШЬ", "ЖИВАЯ ТУМАННОСТЬ", "КЛАДБИЩЕ ЦИВИЛИЗАЦИЙ"]
const PHASES = ["Разведка", "Эскадрилья", "Передышка", "Штурм", "Засада", "Страж"]
const PHASE_ENDS = [9.0, 20.0, 27.0, 42.0, 55.0]
const POOLS = [
	[["scout"],["scout","gunner","interceptor"],["scout"],["gunner","heavy","rammer"],["sniper","gunner","interceptor"]],
	[["scout","rammer"],["rammer","interceptor","gunner"],["scout"],["carrier","heavy","rammer"],["sniper","carrier","gunner"]],
	[["gunner","interceptor"],["sniper","heavy","interceptor"],["scout"],["heavy","carrier","gunner"],["sniper","heavy","carrier"]]
]
var sector = 0
var clock = 0.0
var phase = 0
var spawn_in = 0.7
var boss_active = false
var transition = 0.0
var bosses = 0

func reset() -> void:
	sector = 0
	clock = 0.0
	phase = 0
	spawn_in = 0.7
	boss_active = false
	transition = 0.0
	bosses = 0

func biome() -> int:
	return sector % 3

# Fixed sector/phase budgets: never scale to the player's current build.
func enemy_budget() -> int:
	return [4,5,4,6,7,5][phase]+mini(sector,5)

func projectile_budget() -> int:
	return (25 if boss_active else [10,14,10,18,22,25][phase])+mini(sector*4,24)

func tick(game, dt: float) -> void:
	if transition > 0:
		transition = maxf(0,transition-dt)
		return
	if boss_active:
		return
	clock += dt
	var next_phase = 5
	for i in range(PHASE_ENDS.size()):
		if clock < PHASE_ENDS[i]:
			next_phase = i
			break
	if phase != next_phase:
		phase = next_phase
		spawn_in = 0.4
	if phase == 5:
		boss_active = true
		game.enemies.clear()
		game.hostile.clear()
		game.spawn_kind("boss",Vector2(240,-75))
		game.announce("БОСС: "+game.BOSS_NAMES[biome()],2.0)
		if not game.smoke:
			game.music.play_track("boss")
		return
	spawn_in -= dt
	if spawn_in > 0:
		return
	if game.enemies.size()>=enemy_budget():
		spawn_in=0.45
		return
	var pool = POOLS[biome()][phase]
	if sector==0:
		pool = [["scout"],["scout","gunner"],["scout"],["gunner","rammer","scout"],["gunner","heavy","interceptor","sniper"]][phase]
	var kind: String = pool[game.rng.randi_range(0,pool.size()-1)]
	var count = 1
	if phase == 1 and sector>0: count = 2
	elif phase == 3 and sector>0: count = 2
	elif phase == 4 and sector>0: count = 2
	var x = game.rng.randf_range(70,410)
	count = mini(count,enemy_budget()-game.enemies.size())
	for i in range(count):
		game.spawn_kind(kind,Vector2(clampf(x+(i-(count-1)*0.5)*56,25,455),-35-i*27))
	spawn_in = [1.05,1.15,2.1,1.12,1.0][phase] / (1.0+minf(sector*0.045,0.40))

func boss_defeated(game) -> void:
	if not boss_active: return
	boss_active = false
	bosses += 1
	sector += 1
	clock = 0.0
	phase = 0
	transition = 3.2
	spawn_in = 0.7
	game.hostile.clear()
	game.enemies.clear()
	game.hp = mini(game.max_hp,game.hp+2)
	game.announce("СЕКТОР %d • %s" % [sector+1,NAMES[biome()]],3.2)
	game.visuals.pulse(game.player,Color("#ffe6a1"),330,1.15)
	if not game.smoke:
		game.music.play_track("victory")
