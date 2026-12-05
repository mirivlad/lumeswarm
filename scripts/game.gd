extends Node2D
## First playable vertical slice. Simulation coordinates match the logical viewport.

const SIZE = Vector2(480, 854)
const CYAN = Color("#70f8e6")
const GOLD = Color("#ffd079")
const PURPLE = Color("#cba0ff")
const RED = Color("#ff667f")
const LIMIT_ENEMIES = 96
const LIMIT_BULLETS = 240
const LIMIT_PARTICLES = 480
const LIMIT_HOSTILE = 220
const ENEMY_DATA = {
	"scout": [2,12.0,105.0,0.0,1],
	"gunner": [5,17.0,72.0,3.0,3],
	"rammer": [3,14.0,120.0,0.0,2],
	"interceptor": [4,14.0,120.0,2.8,2],
	"heavy": [15,25.0,52.0,3.8,5],
	"carrier": [19,28.0,45.0,5.0,6],
	"sniper": [8,18.0,68.0,4.0,4],
	"boss": [220,67.0,65.0,1.6,28],
}
const RESISTANCE = {"scout":1.5,"gunner":2.0,"rammer":2.5,"interceptor":1.8,"heavy":2.2,"carrier":2.5,"sniper":1.8,"boss":2.0}
const ENEMY_COLORS = {"scout":Color("#ff839c"),"gunner":Color("#ffb85a"),"rammer":Color("#f052ba"),"interceptor":Color("#ff754b"),"heavy":Color("#b695ff"),"carrier":Color("#83f3bd"),"sniper":Color("#f7d9ff"),"boss":Color("#ff78b9")}
var director = preload("res://scripts/director.gd").new()
var hostile: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var damage_flash = 0.0
var banner = ""
var banner_time = 0.0
var missiles = 0
var lightning = 0
var piercing = 0
var aegis = 0
var shield_charge = 0.0
var repair = 0
var repair_clock = 0.0
var weapon_clock = 0.0
var enemy_serial = 0
var wreck: Dictionary = {}
var death_fx_clock = 0.0
var smoke_clouds: Array[Dictionary] = []
const PORTAL_POS = Vector2(240,270)
const TRAIT_COLORS = {"shielded":Color("#65b5ff"),"swift":Color("#ffbd64"),"burst":Color("#ed66ff")}
const EVOLUTION=preload("res://scripts/evolution.gd")
const PERK_RULES = preload("res://scripts/perks.gd")
var perk_rules = PERK_RULES.new()
var ranks: Dictionary = {}
var drone_clock = 0.0
var missile_clock = 0.0
var lightning_clock = 0.0
var pulse_clock = 0.0
var orbit_clock = 0.0
var xp_fraction = 0.0
const BIOMES=preload("res://scripts/biomes.gd")
const BOSS_NAMES=BIOMES.BOSSES
const BOSS_COLORS=BIOMES.COLORS
var boss_mechanics=preload("res://scripts/boss_mechanics.gd").new()


func rank(id: String) -> int:
	return int(ranks.get(id,0))

func perk_rect(i: int) -> Rect2:
	return Rect2(26,262+i*153,428,139)

func relic_bonus(stat: String) -> float: return EVOLUTION.relic_bonus(self,stat)
func power_factor(stat: String,master: String) -> float:
	return EVOLUTION.mastery(rank(master))+EVOLUTION.mastery(rank("energy_mastery"))-1.0+relic_bonus(stat)
func core_damage() -> int: return ceili((damage+1)*power_factor("core","core_mastery"))
func drone_damage() -> int: return ceili((1+rank("drone_power"))*power_factor("swarm","swarm_mastery")*(1.35 if rank("swarm_evolution")>0 else 1.0))
func storm_damage() -> int: return ceili((3+lightning*2)*power_factor("storm","storm_mastery")*(1.5 if rank("storm_evolution")>0 else 1.0))
func nova_damage() -> int: return ceili(rank("pulse")*8*power_factor("nova","nova_mastery")*(1.7 if rank("nova_evolution")>0 else 1.0))
func nova_radius() -> float: return 130+rank("pulse_range")*25+(45 if rank("nova_evolution")>0 else 0)
func rail_damage() -> int: return ceili((14+rank("rail")*9+rank("rail_power")*9)*power_factor("rail","core_mastery")*(1.6 if rank("rail_evolution")>0 else 1.0))
func rail_interval() -> float: return maxf(1.5,4.6-rank("rail_rate")*0.65)
func repair_amount() -> int: return 1+rank("repair_boost")+rank("repair_mastery")+int(relic_bonus("repair"))
func shield_interval() -> float: return maxf(4.0,(19.0-aegis*3.0-rank("shield_cycle")*1.5)/(1.0+relic_bonus("shield")))
func preview(id: String) -> Array:
	var n = rank(id)
	match id:
		"drones": return ["Боевые дроны: %d → %d" % [drones,drones+1],"Каждый стреляет самостоятельно"]
		"fire": return ["Ядро: %.2f → %.2f с/выстрел" % [interval,interval*0.88],"Чаще стреляет только ядро"]
		"damage": return ["Урон ядра: %d → %d" % [core_damage(),ceili((damage+2)*power_factor("core","core_mastery"))],"Усиливает основные и доп. снаряды"]
		"shield": return ["Макс. корпус: %d → %d" % [max_hp,max_hp+1],"Восстанавливает 2 единицы корпуса"]
		"magnet": return ["Радиус: %d → %d" % [int(magnet),int(magnet+35)],"Притягивает кристаллы издалека"]
		"speed": return ["Скорость: %d → %d" % [int(speed),int(speed+35)],"Быстрее перемещает корабль"]
		"drone_power": return ["Урон дрона: %d → %d" % [drone_damage(),ceili((n+2)*power_factor("swarm","swarm_mastery")*(1.35 if rank("swarm_evolution")>0 else 1.0))],"Усиливает только боевые дроны"]
		"drone_rate": return ["Дроны: %.2f → %.2f с/залп" % [drone_interval(n),drone_interval(n+1)],"Чаще стреляет весь рой"]
		"recovery": return ["Неуязвимость: %.2f → %.2f с" % [1.35+n*0.2,1.55+n*0.2],"После полученного урона"]
		"collector": return ["Опыт: +%d%% → +%d%%" % [n*10,(n+1)*10],"Больше опыта из кристаллов"]
		"chain": return ["Снаряды ядра: %d → %d" % [chain+1,chain+2],"Расширяет веер выстрелов"]
		"missiles": return ["Ракет за залп: %d → %d" % [missiles,missiles+1],"Наведение, урон %d, каждые %.2f с" % [missile_damage(),missile_interval(rank("missile_rate"))]]
		"lightning": return ["Целей в цепи: %d → %d" % [0 if n==0 else n+1+2*rank("storm_evolution"),n+2+2*rank("storm_evolution")],"Урон за цель: %d → %d" % [0 if n==0 else storm_damage(),ceili((5+n*2)*power_factor("storm","storm_mastery")*(1.5 if rank("storm_evolution")>0 else 1.0))]]
		"piercing": return ["Целей на снаряд: %d → %d" % [piercing+1,piercing+2],"Плазма пробивает ещё одного врага"]
		"repair": return ["Лечение +1: %s → %d с" % ["нет" if n==0 else str(18-n*3),15-n*3],"Ремонтирует корпус автоматически"]
		"missile_damage": return ["Урон ракеты: %d → %d" % [missile_damage(),ceili((8+rank("missile_damage")*3)*power_factor("missile","missile_mastery"))],"Усиливает каждую ракету"]
		"missile_rate": return ["Ракеты: %.2f → %.2f с/залп" % [missile_interval(n),missile_interval(n+1)],"Сокращает паузу между залпами"]
		"lightning_range": return ["Дальность цепи: %d → %d" % [180+n*45,225+n*45],"Радиус поиска следующей цели"]
		"lightning_rate": return ["Разряды: %.2f → %.2f с" % [lightning_interval(n),lightning_interval(n+1)],"Сокращает паузу между разрядами"]
		"cryo": return ["Замедление: %d%% → %d%%" % [n*15,(n+1)*15],"Попадание плазмы замедляет на 1 с"]
		"aegis": return ["Перезарядка щита: %s → %d с" % ["нет" if n==0 else str(19-n*3),16-n*3],"Поглощает один удар целиком"]
		"pulse": return ["Урон импульса: %d → %d" % [nova_damage(),ceili((n+1)*8*power_factor("nova","nova_mastery")*(1.7 if rank("nova_evolution")>0 else 1.0))],"Радиус: %d, интервал %.1f с"%[int(nova_radius()),3.8 if rank("nova_evolution")>0 else 5.0]]
		"orbit": return ["Перехват: %s → %.1f с" % ["нет" if n==0 else "%.1f"%(3.0-n*0.5),2.5-n*0.5],"Сбивает ближайший вражеский снаряд"]
		"armor": return ["Макс. корпус: %d → %d" % [max_hp,max_hp+2],"Восстанавливает 2 ед. корпуса"]
		"core_mastery","swarm_mastery","missile_mastery","storm_mastery","nova_mastery","energy_mastery":
			return ["Мастерство: ×%.2f → ×%.2f" % [EVOLUTION.mastery(n),EVOLUTION.mastery(n+1)],"Все виды оружия" if id=="energy_mastery" else "Бесконечное усиление оружия"]
		"hull_mastery": return ["Макс. корпус: %d → %d"%[max_hp,max_hp+2],"Восстанавливает 2 ед. корпуса"]
		"repair_mastery": return ["Ремонт: %d → %d"%[repair_amount(),repair_amount()+1],"Больше корпуса за цикл"]
		"rail": return ["Рельсотрон: ранг %d → %d"%[n,n+1],"Автонаведение, луч пробивает цели"]
		"rail_power": return ["Урон луча: %d → %d"%[rail_damage(),ceili((23+rank("rail")*9+rank("rail_power")*9)*power_factor("rail","core_mastery")*(1.6 if rank("rail_evolution")>0 else 1.0))],"Усиливает каждый импульс"]
		"rail_rate": return ["Интервал: %.2f → %.2f с"%[rail_interval(),maxf(1.5,rail_interval()-0.65)],"Более частые импульсы"]
		"blast": return ["Радиус: %d → %d"%[0 if n==0 else 35+n*12,47+n*12],"Ракеты наносят урон по площади"]
		"pulse_range": return ["Радиус: %d → %d"%[int(nova_radius()),int(nova_radius()+25)],"Нова охватывает больше врагов"]
		"frost_time": return ["Заморозка: %.1f → %.1f с"%[1+n*0.5,1.5+n*0.5],"Дольше замедляет врагов"]
		"shield_cycle": return ["Перезарядка Эгиды: -1,5 с","Чаще поглощает удар"]
		"repair_boost": return ["Ремонт: %d → %d"%[repair_amount(),repair_amount()+1],"Лечение за каждый цикл"]
		"intercept_range": return ["Радиус: %d → %d"%[100+n*25,125+n*25],"Расширяет перехват снарядов"]
		"focus": return ["Урон дронов по боссу: +%d%%"%[(n+1)*10],"Усиливает прицельный огонь"]
		"arc_missile": return ["Ракета порождает молнию","Разряд поражает соседнего врага"]
		"ice_burst": return ["Гибель замороженного врага","Вызывает ледяной взрыв"]
		"rail_evolution": return ["Рельсотрон: +60% урона","Луч пробивает более широкую зону"]
		"storm_evolution": return ["Молния: +50% урона","Две дополнительные цели"]
		"nova_evolution": return ["Нова: +70% урона","Радиус +45, быстрые импульсы"]
		"swarm_evolution": return ["Дроны: +35% урона","Распределяют огонь по целям"]
	return ["",""]

func drone_interval(n: int) -> float: return 0.68*pow(0.88,n)
func missile_interval(n: int) -> float: return 2.4*pow(0.84,n)
func lightning_interval(n: int) -> float: return 2.5*pow(0.85,n)
func missile_damage() -> int: return ceili((5+rank("missile_damage")*3)*power_factor("missile","missile_mastery"))

var rng = RandomNumberGenerator.new()
var font = ThemeDB.fallback_font
var player = Vector2(240, 650)
var target = player
var touch_id = -1
var drag_offset = Vector2.ZERO
var mouse_held = false
var state = "menu"
var elapsed = 0.0
var world_time = 0.0
var spawn_timer = 0.0
var fire_timer = 0.0
var invuln = 0.0
var hp = 5
var max_hp = 5
var drones = 3
var damage = 1
var interval = 0.40
var speed = 440.0
var magnet = 145.0
var chain = 0
var xp = 0
var level = 1
var kills = 0
var earned = 0
var bank = 0
var best = 0
var enemies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var choices: Array = []
var visuals = preload("res://scripts/visuals.gd").new()
var shake = 0.0
var flash = 0.0
const SPRITE_PATHS = {
	"player": "player",
	"combat_drone": "combat_drone",
	"replicator": "replicator",
	"enemy_light": "enemy_light",
	"enemy_heavy": "enemy_heavy",
	"guardian": "guardian",
}
var sprites: Dictionary = {}
var boss_sprites: Dictionary = {}
var audio_settings = preload("res://scripts/audio_settings.gd").new()
var options_return = "menu"
var slider_drag = ""
var slider_touch = -1
var menu_focus = 0
var run_store=preload("res://scripts/run_save.gd").new()
var saved_run: Dictionary={}
var autosave_clock=0.0
const MENU_CONTINUE=Rect2(48,445,384,58)
const MENU_NEW=Rect2(48,515,384,58)
const MENU_SETTINGS=Rect2(48,585,384,58)
const MENU_QUIT=Rect2(48,655,384,58)
const PAUSE_SAVE_MENU=Rect2(48,562,384,64)
const CONFIRM_NEW=Rect2(48,475,384,64)
const CONFIRM_BACK=Rect2(48,560,384,64)
const MENU_START = Rect2(48,480,384,64)
const MENU_OPTIONS = Rect2(48,562,384,64)
const MENU_EXIT = Rect2(48,644,384,64)
const OPTIONS_BACK = Rect2(48,704,384,64)
const DIFFICULTY_NAMES=["ЛЕГКО","НОРМАЛЬНО","СЛОЖНО"]
const DIFFICULTY_HINTS=["Спокойный бой","Сбалансированный бой","Интенсивный бой"]
const PAUSE_RESUME = Rect2(48,398,384,64)
const PAUSE_OPTIONS = Rect2(48,480,384,64)
const RESULT_RETRY = Rect2(48,560,384,76)
const RESULT_MENU = Rect2(48,650,384,64)
const SLIDER_X = 64.0
const SLIDER_WIDTH = 352.0
const MUSIC_Y = 300.0
const SFX_Y = 410.0
var smoke = false
var audio = preload("res://scripts/audio.gd").new()
var music = preload("res://scripts/music.gd").new()

func _ready() -> void:
	rng.randomize()
	load_sprites()
	add_child(audio)
	add_child(music)
	load_profile()
	audio_settings.load_settings()
	director.difficulty=audio_settings.difficulty
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if smoke:
		run_smoke()
	else:
		saved_run=run_store.load_snapshot()
		music.play_track("menu")

func load_profile() -> void:
	var cfg = ConfigFile.new()
	if cfg.load("user://profile.cfg") == OK:
		bank = maxi(0, int(cfg.get_value("profile", "bank", 0)))
		best = maxi(0, int(cfg.get_value("profile", "best", 0)))

func save_profile() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("profile", "bank", bank)
	cfg.set_value("profile", "best", best)
	var err = cfg.save("user://profile.cfg")
	if err != OK:
		push_warning("Profile save failed: %s" % err)

func sound(id: String) -> void:
	if not smoke:
		audio.play_sound(id)

func save_run() -> void:
	if smoke or state not in ["run","paused","perk"] and not (state=="options" and options_return=="paused"): return
	if hp<=0: return
	var snapshot=run_store.capture(self)
	snapshot["music"]=music.snapshot()
	var err=run_store.write(snapshot)
	if err==OK:
		saved_run=snapshot
		autosave_clock=0
	else: push_warning("Run save failed: %s"%err)

func continue_run() -> void:
	if saved_run.is_empty(): return
	if not run_store.restore(self,saved_run):
		push_warning("Run save could not be restored")
		return
	autosave_clock=0
	music.set_run_paused(false)
	if not smoke:
		music.restore_playlist(saved_run.get("music",{}),director.boss_active)

func new_run_request() -> void:
	if saved_run.is_empty(): start_run()
	else:
		state="confirm_new"
		menu_focus=1

func start_run() -> void:
	if not smoke: run_store.clear()
	saved_run.clear()
	autosave_clock=0
	player = Vector2(240, 650)
	target = player
	touch_id = -1
	mouse_held = false
	elapsed = 0
	spawn_timer = 0.2
	fire_timer = 0
	invuln = 0
	hp = 5
	max_hp = 5
	drones = 3
	damage = 1
	interval = 0.40
	speed = 440
	magnet = 145
	chain = 0
	xp = 0
	level = 1
	kills = 0
	earned = 0
	enemies.clear()
	hostile.clear()
	beams.clear()
	director.reset(rng)
	boss_mechanics.reset()
	wreck.clear()
	smoke_clouds.clear()
	death_fx_clock=0
	ranks.clear()
	drone_clock = 0
	missile_clock = 0
	lightning_clock = 0
	pulse_clock = 0
	orbit_clock = 0
	xp_fraction = 0
	missiles = 0
	lightning = 0
	piercing = 0
	aegis = 0
	shield_charge = 0
	repair = 0
	repair_clock = 0
	weapon_clock = 0
	damage_flash = 0
	banner = ""
	banner_time = 0
	bullets.clear()
	pickups.clear()
	particles.clear()
	visuals.reset()
	shake = 0.0
	flash = 0.0
	choices.clear()
	state = "run"
	sound("confirm")
	if not smoke:
		music.begin_run()
		save_run()

func finish_run() -> void:
	if state != "run":
		return
	state = "over"
	if not smoke: run_store.clear()
	saved_run.clear()
	menu_focus=0
	bank += earned
	best = maxi(best, int(elapsed))
	if not smoke:
		save_profile()
		music.play_track("defeat")

func threshold() -> int:
	return 4 + (level - 1) * 3 + int(pow(level-1,1.35)*0.45)

func offer_perks() -> void:
	sound("level_up")
	state = "perk"
	touch_id = -1
	mouse_held = false
	target = player
	choices = perk_rules.offer(self,rng)
	if choices.is_empty():
		xp = 0
		state = "run"
	save_run()

func apply_perk(id: String) -> void:
	var spec: Array = []
	for row in PERK_RULES.ALL:
		if row[0]==id: spec=row
	if spec.is_empty() or not perk_rules.eligible(self,spec): return
	ranks[id] = rank(id)+1
	match id:
		"drones": drones += 1
		"fire": interval *= 0.88
		"damage": damage += 1
		"shield":
			max_hp += 1
			hp = mini(max_hp,hp+2)
		"armor","hull_mastery":
			max_hp += 2
			hp = mini(max_hp,hp+2)
		"magnet": magnet += 35
		"speed": speed += 35
		"chain": chain += 1
		"missiles": missiles += 1
		"lightning": lightning += 1
		"piercing": piercing += 1
		"aegis":
			aegis += 1
			shield_charge = 0
		"repair": repair += 1
	xp = maxi(0,xp-threshold())
	level += 1
	if level<=5: hp=mini(max_hp,hp+1)
	flash = 0.3
	visuals.pulse(player,GOLD,110.0,0.65)
	state = "run"
	if xp >= threshold(): offer_perks()
	save_run()

func save_audio_settings() -> void:
	if smoke: return
	var err=audio_settings.save_settings()
	if err!=OK: push_warning("Audio settings save failed: %s"%err)

func difficulty_rect(index: int) -> Rect2:
	return Rect2(40+index*136,526,128,56)

func set_difficulty(value: int) -> void:
	audio_settings.difficulty=clampi(value,0,2)
	director.difficulty=audio_settings.difficulty
	save_audio_settings()
	sound("confirm")

func show_options() -> void:
	options_return=state
	state="options"
	slider_drag=""
	slider_touch=-1
	menu_focus=0
	sound("confirm")

func close_options() -> void:
	save_audio_settings()
	slider_drag=""
	slider_touch=-1
	state=options_return
	menu_focus=0
	sound("confirm")

func return_to_menu() -> void:
	save_run()
	state="menu"
	menu_focus=0
	music.set_run_paused(false)
	if not smoke: music.play_track("menu")

func request_exit() -> void:
	save_run()
	save_audio_settings()
	if not smoke: get_tree().quit()

func set_slider_at(id: String,x: float) -> void:
	audio_settings.set_percent(id,roundi(clampf((x-SLIDER_X)/SLIDER_WIDTH,0,1)*100))

func begin_slider(p: Vector2,index: int) -> bool:
	for id in ["music","sfx"]:
		var y=MUSIC_Y if id=="music" else SFX_Y
		if Rect2(44,y-30,392,60).has_point(p):
			slider_drag=id
			slider_touch=index
			menu_focus=0 if id=="music" else 1
			set_slider_at(id,p.x)
			return true
	return false

func end_slider() -> void:
	var id=slider_drag
	slider_drag=""
	slider_touch=-1
	save_audio_settings()
	if id=="sfx": sound("confirm")

func menu_action() -> void:
	match state:
		"menu":
			if saved_run.is_empty():
				match menu_focus:
					0: start_run()
					1: show_options()
					2: request_exit()
			else:
				match menu_focus:
					0: continue_run()
					1: new_run_request()
					2: show_options()
					3: request_exit()
		"confirm_new":
			if menu_focus==0: start_run()
			else:
				state="menu"
				menu_focus=0
		"options":
			if menu_focus==2: set_difficulty(posmod(audio_settings.difficulty+1,3))
			elif menu_focus==3: close_options()
		"paused":
			if menu_focus==0: toggle_pause()
			elif menu_focus==1: show_options()
			else: return_to_menu()
		"over":
			if menu_focus==0: start_run()
			else: return_to_menu()

func _input(event: InputEvent) -> void:
	if state=="options":
		if event is InputEventScreenTouch:
			if event.pressed and slider_touch==-1:
				if begin_slider(event.position,event.index): return
				handle_tap(event.position)
			elif not event.pressed and event.index==slider_touch and slider_drag!="":
				end_slider()
			return
		if event is InputEventScreenDrag:
			if slider_drag!="" and event.index==slider_touch: set_slider_at(slider_drag,event.position.x)
			return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not begin_slider(event.position,-2): handle_tap(event.position)
			elif slider_touch==-2 and slider_drag!="": end_slider()
			return
		if event is InputEventMouseMotion:
			if slider_touch==-2 and slider_drag!="": set_slider_at(slider_drag,event.position.x)
			return
	if event is InputEventKey and event.pressed and state in ["menu","options","paused","over","confirm_new"]:
		if event.keycode==KEY_ESCAPE:
			if state=="options": close_options()
			elif state=="paused": toggle_pause()
			elif state=="over": return_to_menu()
			elif state=="confirm_new":
				state="menu"
				menu_focus=0
			return
		if event.keycode in [KEY_UP,KEY_DOWN]:
			var count=(3 if saved_run.is_empty() else 4) if state=="menu" else (4 if state=="options" else (3 if state=="paused" else 2))
			menu_focus=posmod(menu_focus+(1 if event.keycode==KEY_DOWN else -1),count)
			return
		if state=="options" and menu_focus==2 and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			set_difficulty(clampi(audio_settings.difficulty+(1 if event.keycode==KEY_RIGHT else -1),0,2))
			return
		if state=="options" and menu_focus<2 and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			var id="music" if menu_focus==0 else "sfx"
			audio_settings.set_percent(id,int(audio_settings.values[id])+(5 if event.keycode==KEY_RIGHT else -5))
			save_audio_settings()
			if id=="sfx" and not event.echo: sound("confirm")
			return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not event.echo:
			menu_action()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			toggle_pause()
		elif event.keycode == KEY_SPACE and state in ["menu", "over"]:
			start_run()
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1:
			if handle_tap(event.position):
				return
			if state == "run":
				touch_id = event.index
				drag_offset = player - event.position
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			target = player
	elif event is InputEventScreenDrag and event.index == touch_id and state == "run":
		target = clamp_position(event.position + drag_offset)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if handle_tap(event.position):
				return
			if state == "run":
				mouse_held = true
				drag_offset = player - event.position
		else:
			mouse_held = false
			target = player
	elif event is InputEventMouseMotion and mouse_held and state == "run":
		target = clamp_position(event.position + drag_offset)

func clamp_position(p: Vector2) -> Vector2:
	return p.clamp(Vector2(24, 110), SIZE - Vector2(24, 36))

func toggle_pause() -> void:
	if state == "run":
		state = "paused"
		menu_focus=0
		music.set_run_paused(true)
		touch_id = -1
		mouse_held = false
		target = player
		save_run()
	elif state == "paused":
		state = "run"
		music.set_run_paused(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_run()
		if state=="options": save_audio_settings()
		if state=="run": toggle_pause()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run()
		save_audio_settings()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state=="options": close_options()
		elif state in ["run","paused"]: toggle_pause()
		elif state=="over": return_to_menu()
		elif state=="menu": request_exit()
		elif state=="confirm_new":
			state="menu"
			menu_focus=0

func handle_tap(p: Vector2) -> bool:
	match state:
		"menu":
			if saved_run.is_empty():
				if MENU_START.has_point(p): start_run()
				elif MENU_OPTIONS.has_point(p): show_options()
				elif MENU_EXIT.has_point(p): request_exit()
			else:
				if MENU_CONTINUE.has_point(p): continue_run()
				elif MENU_NEW.has_point(p): new_run_request()
				elif MENU_SETTINGS.has_point(p): show_options()
				elif MENU_QUIT.has_point(p): request_exit()
			return true
		"confirm_new":
			if CONFIRM_NEW.has_point(p): start_run()
			elif CONFIRM_BACK.has_point(p):
				state="menu"
				menu_focus=0
			return true
		"options":
			if OPTIONS_BACK.has_point(p): close_options()
			else:
				for i in range(3):
					if difficulty_rect(i).has_point(p):
						menu_focus=2
						set_difficulty(i)
						break
			return true
		"over":
			if RESULT_RETRY.has_point(p): start_run()
			elif RESULT_MENU.has_point(p): return_to_menu()
			return true
		"paused":
			if PAUSE_RESUME.has_point(p): toggle_pause()
			elif PAUSE_OPTIONS.has_point(p): show_options()
			elif PAUSE_SAVE_MENU.has_point(p): return_to_menu()
			return true
		"perk":
			for i in range(choices.size()):
				if perk_rect(i).has_point(p):
					apply_perk(choices[i].id)
					break
			return true
		"run":
			if Rect2(418, 14, 52, 55).has_point(p):
				toggle_pause()
				return true
	return false

func _process(delta: float) -> void:
	world_time += minf(delta, 0.05)
	if state == "run":
		tick(minf(delta, 0.05))
	if state in ["run","perk"]:
		autosave_clock+=delta
		if autosave_clock>=5.0: save_run()
	visuals.advance(minf(delta,0.05),player,state == "run")
	queue_redraw()

func drone_position(i: int) -> Vector2:
	var ring = 1 + int(i / 10.0)
	var angle = elapsed * (0.8 if i % 2 == 0 else -0.5) + i * 2.39996
	return player + Vector2.from_angle(angle) * (27.0 + ring * 18.0 + i % 3 * 5)

func announce(message: String, duration: float) -> void:
	banner = message
	banner_time = duration

func spawn_kind(kind: String, pos: Vector2, trait_: String = "") -> void:
	if enemies.size() >= LIMIT_ENEMIES: return
	enemy_serial += 1
	var spec = ENEMY_DATA[kind]
	var scale_hp = EVOLUTION.enemy_scale(director.sector,director.phase)
	var health = int(ceil(spec[0]*scale_hp))
	if kind == "boss":
		health += mini(director.sector,5)*45+maxi(0,director.sector-5)*18
		health=ceili(health*1.5*(1.0+maxf(0,director.sector-9)*0.025))
	var difficulty=director.difficulty
	health=roundi(health*1.15)
	if difficulty!=0: health=maxi(1,roundi(roundi(health*RESISTANCE[kind])*(0.8 if difficulty==1 else 1.0)))
	var start = pos
	if kind == "interceptor":
		start = Vector2(-30 if pos.x < 240 else 510, rng.randf_range(150,370))
	enemies.append({"id":enemy_serial,"difficulty":difficulty,"p":start,"hp":health,"maxhp":health,"r":spec[1],"v":(spec[2]+minf(35,director.sector*5))*1.15,"pace":1.15,"heavy":kind in ["heavy","carrier","boss"],"phase":rng.randf_range(0,TAU),"kind":kind,"fire":(float(spec[3])*0.88+rng.randf_range(0.0,0.5)) if difficulty==0 else (rng.randf_range(0.4,0.9) if kind!="boss" else 0.7),"phase_age":0.0,"attack_pending":0.0,"support_fire":1.0,"ram_state":0,"ram_charge":0.0,"ram_aim":Vector2.DOWN,"warning":0.0,"aim":Vector2.DOWN,"age":0.0,"hit":0.0,"side":1.0 if start.x < 240 else -1.0,"value":spec[4],"variant":director.biome(),"stage":0,"attacks":0,"slow":0.0,"beam_origin":Vector2.ZERO,"pattern":0,"retreat":false,"volleys":0,"trait":trait_,"barrier":3 if trait_=="shielded" else 0,"guard":0.0,"dash_wait":0.0,"dash_time":0.0,"dash_x":240.0,"repaired_stage":-1})

func shoot(p: Vector2, direction: Vector2, amount: int, kind: String = "plasma") -> void:
	if bullets.size() < LIMIT_BULLETS:
		bullets.append({"p":p,"prev":p,"v":direction*(420.0 if kind == "missile" else 690.0),"damage":amount,"kind":kind,"pierce":piercing if kind == "plasma" else 0,"hit_ids":[]})

func enemy_shot(pos: Vector2, direction: Vector2, speed_: float = 220.0, radius: float = 5.0) -> void:
	if hostile.size() < mini(LIMIT_HOSTILE,director.projectile_budget()):
		hostile.append({"p":pos,"v":direction.normalized()*speed_*(0.90 if director.difficulty==1 else 1.0)*minf(1.0,0.78+director.sector*0.035),"r":radius,"life":7.0})

func spread(pos: Vector2, direction: Vector2, n: int, angle: float, velocity: float) -> void:
	var available = mini(n,maxi(0,director.projectile_budget()-hostile.size()))
	for i in range(available):
		enemy_shot(pos,direction.rotated((i-(available-1)*0.5)*angle),velocity,4.5)

func hurt_player(amount: int = 1) -> void:
	if invuln > 0 or state != "run": return
	if aegis > 0 and shield_charge <= 0:
		shield_charge = shield_interval()
		invuln = 0.45
		visuals.pulse(player,CYAN,105,0.6)
		sound("confirm")
		return
	hp = maxi(0,hp-amount)
	damage_flash = 0.65
	# A hit gives room to recover rather than chaining into an unavoidable death.
	for i in range(hostile.size()-1,-1,-1):
		if hostile[i].p.distance_to(player)<92: hostile.remove_at(i)
	shake = 13
	invuln = 1.35+rank("recovery")*0.2
	sound("hurt")
	visuals.pulse(player,RED,112,0.65)
	burst(player,RED,30)
	visuals.impact.add("impact",player,65,Color("#ff6268"),0.75)
	if OS.has_feature("android") and not smoke:
		Input.vibrate_handheld(65)
	if hp == 0: finish_run()

func can_hit(e: Dictionary) -> bool:
	return int(e.get("hp",1))>0 and e.p.y >= 108+float(e.r)*0.35 and e.p.y < SIZE.y and e.p.x>=0 and e.p.x<=480 and (e.get("kind","scout")!="boss" or e.p.y>=180)

func boss_required_attacks() -> int:
	return 3 if director.sector<10 else 4

func boss_phase_ready(e: Dictionary) -> bool:
	if int(e.get("difficulty",1))==0: return e.attacks>=2
	return e.attacks>=boss_required_attacks() and float(e.get("phase_age",0))>=9.0 and float(e.get("attack_pending",0))<=0 and e.warning<=0 and e.dash_wait<=0 and e.dash_time<=0

func advance_boss_phase(e: Dictionary) -> void:
	var floor_hp=ceili(e.maxhp*[0.66,0.33,0.0][e.stage])
	if e.hp>maxi(1,floor_hp) or not boss_phase_ready(e): return
	if e.stage<2:
		e.stage+=1
		e.attacks=0
		e.phase_age=0.0
		e.fire=0.65
		e.support_fire=1.1
		visuals.pulse(e.p,BOSS_COLORS[e.variant],120,0.65)
	else:
		e.hp=0

func damage_enemy(e: Dictionary, amount: int) -> void:
	if not can_hit(e): return
	if e.get("kind","scout")=="boss" and int(e.get("difficulty",1))==0:
		var stage: int = e.stage
		if float(e.get("guard",0))>0: amount=maxi(1,int(ceil(amount*0.3)))
		var floor_hp = int(ceil(float(e.maxhp)*[0.66,0.33,0.0][stage]))
		e.hp = maxi(floor_hp,int(e.hp)-amount)
		if e.hp <= floor_hp:
			if e.attacks < 2:
				e.hp = maxi(1,floor_hp)
			elif stage<2:
				e.stage += 1
				e.attacks = 0
				e.warning = 0.0
				e.fire = 0.6
				visuals.pulse(e.p,BOSS_COLORS[e.variant],120,0.65)
			else:
				e.hp = 0
	elif e.get("kind","scout")=="boss":
		var stage: int = e.stage
		if float(e.get("guard",0))>0: amount=maxi(1,int(ceil(amount*0.3)))
		var floor_hp = int(ceil(float(e.maxhp)*[0.66,0.33,0.0][stage]))
		e.hp = maxi(maxi(1,floor_hp),int(e.hp)-amount)
		advance_boss_phase(e)
	else:
		var absorb = mini(amount,int(e.get("barrier",0)))
		if absorb>0:
			e.barrier-=absorb
			visuals.pulse(e.p,TRAIT_COLORS["shielded"],float(e.r)*1.8,0.25)
		e.hp -= amount-absorb
	e.hit = 0.12

func boss_attack_easy(e: Dictionary,dt: float) -> void:
	if e.p.y<180 or e.dash_time>0 or e.dash_wait>0: return
	if e.warning>0:
		e.warning-=dt
		if e.warning<=0:
			var end: Vector2=e.beam_origin+e.aim*1100
			beams.append({"a":e.beam_origin,"b":end,"life":0.54,"duration":0.54,"c":GOLD,"width":11.0,"kind":"laser"})
			shake=maxf(shake,10.0)
			sound("boss_beam")
			if Geometry2D.get_closest_point_to_segment(player,e.beam_origin,end).distance_to(player)<21: hurt_player(2)
			e.attacks+=1
			e.pattern+=1
			e.fire=1.6
		return
	e.fire-=dt
	if e.fire<=0: boss_mechanics.attack(self,e)

func boss_attack(e: Dictionary,dt: float) -> void:
	var difficulty=int(e.get("difficulty",1))
	if difficulty==0:
		boss_attack_easy(e,dt)
		return
	if e.p.y<180 and e.dash_time<=0: return
	e.phase_age=float(e.get("phase_age",0))+dt
	# Special attacks are credited only after their warning and active window.
	if float(e.get("attack_pending",0))>0:
		e.attack_pending=maxf(0,float(e.attack_pending)-dt)
		if e.attack_pending<=0:
			e.attacks+=1
			e.fire=1.15
	if e.warning>0:
		e.warning-=dt
		if e.warning<=0:
			var end: Vector2=e.beam_origin+e.aim*1100
			beams.append({"a":e.beam_origin,"b":end,"life":0.54,"duration":0.54,"c":GOLD,"width":11.0,"kind":"laser"})
			shake=maxf(shake,10.0)
			sound("boss_beam")
			if Geometry2D.get_closest_point_to_segment(player,e.beam_origin,end).distance_to(player)<21: hurt_player(2)
	# A launched special must finish before the next phase; no immunity after that.
	advance_boss_phase(e)
	if e.hp<=0 or state!="run": return
	if e.dash_time>0 or e.dash_wait>0 or e.warning>0: return
	e.support_fire=float(e.get("support_fire",1.0))-dt
	if e.support_fire<=0:
		e.support_fire=maxf(1.0,2.1-minf(director.sector*0.025,0.65))*(1.25 if difficulty==1 else 1.0)
		spread(e.p+Vector2(0,30),e.p.direction_to(player),3+mini(2,int(director.sector/10.0)),0.24,205+minf(director.sector*2,65))
		sound("boss_volley")
	if float(e.get("attack_pending",0))>0: return
	e.fire-=dt
	if e.fire<=0: boss_mechanics.attack(self,e)


func update_enemy(e: Dictionary,dt: float) -> void:
	var kind: String = e.get("kind","scout")
	var pace: float=e.get("pace",1.0)
	var difficulty=int(e.get("difficulty",1))
	e.age = float(e.get("age",0.0))+dt
	e.hit = maxf(0,float(e.get("hit",0.0))-dt)
	e.slow = maxf(0,float(e.get("slow",0.0))-dt)
	# Standard ships get a short attack pass, then leave the field.
	var pass_limit=maxf(495.0,player.y+45) if difficulty!=0 and kind in ["rammer","scout"] else 495.0
	if kind!="boss" and (e.age>=12.0 or e.p.y>pass_limit or (e.age>3.0 and e.p.y>player.y+40) or int(e.get("volleys",0))>=2) and (difficulty==0 or float(e.get("warning",0))<=0):
		e.retreat = true
		e.warning = 0.0
	if e.get("retreat",false):
		e.motion = Vector2(sin(e.phase)*25*pace,maxf(210.0*pace,float(e.v)*1.5))
		e.p += e.motion*dt
		return
	var move = Vector2(sin(elapsed*2+e.phase)*48*pace,e.v)
	match kind:
		"rammer":
			if difficulty==0 and e.p.y>105:
				var aim: Vector2=e.p.direction_to(player)
				move=Vector2(clampf(aim.x,-0.65,0.65),maxf(0.45,aim.y)).normalized()*float(e.v)
			elif e.p.y>105:
				var ram_state=int(e.get("ram_state",0))
				var aim: Vector2=e.p.direction_to(player)
				if ram_state==0 and e.p.distance_to(player)<310 and player.y>e.p.y+25:
					e.ram_state=1
					e.ram_charge=0.65 if difficulty==1 else 0.50
					e.ram_aim=Vector2(clampf(aim.x,-0.85,0.85),maxf(0.35,aim.y)).normalized()
					ram_state=1
				if ram_state==1:
					e.ram_charge=maxf(0,float(e.ram_charge)-dt)
					move=Vector2.DOWN*float(e.v)*0.20
					if e.ram_charge<=0:
						e.ram_state=2
						e.ram_charge=1.35 if difficulty==1 else 1.15
				elif ram_state==2:
					move=e.ram_aim*float(e.v)*(2.35 if difficulty==1 else 2.65)
					e.ram_charge-=dt
					if e.ram_charge<=0: e.retreat=true
				else:
					move=Vector2(clampf(aim.x,-0.85,0.85),maxf(0.35,aim.y)).normalized()*float(e.v)*1.25
		"interceptor":
			move = Vector2(float(e.get("side",1.0))*float(e.v),(65+sin(e.age*3)*38)*pace)
		"gunner","sniper","carrier","heavy":
			move = Vector2(sin(e.age*1.6+e.phase)*55*pace,float(e.v)*(0.30 if e.p.y>270 else 1.0))
		"boss":
			move = Vector2(0,float(e.v)) if e.p.y < 232 else Vector2(cos(e.age*0.85)*[95.0,50.0,115.0,70.0,130.0][e.variant%5]*pace,0)
			if e.warning>0: move = Vector2.ZERO
			e.guard=maxf(0,e.guard-dt)
			if e.dash_wait>0:
				e.dash_wait=maxf(0,e.dash_wait-dt)
				move=Vector2(clampf((e.dash_x-e.p.x)*5,-280,280)*pace,0)
				if e.dash_wait<=0: e.dash_time=0.85
			elif e.dash_time>0:
				e.dash_time=maxf(0,e.dash_time-dt)
				var progress=1.0-e.dash_time/0.85
				e.p=Vector2(e.dash_x,232+sin(progress*PI)*490)
				move=Vector2.ZERO
	if kind=="sniper" and e.warning>0: move=Vector2.ZERO
	e.motion = move*(1.3 if e.get("trait","")=="swift" else 1.0)*(1.0-rank("cryo")*0.15 if e.slow>0 and kind!="boss" else 1.0)
	e.p += e.motion*dt
	if kind == "boss" or kind in ["gunner","sniper","carrier","heavy"]:
		e.p.x = clampf(e.p.x, float(e.r),480-float(e.r))
	if kind=="boss":
		boss_attack(e,dt)
		return
	if kind not in ["gunner","sniper","carrier","heavy","interceptor"]: return
	# A telegraphed attack must resolve even if the player moves closer.
	if e.warning<=0 and (not can_hit(e) or e.p.y>495 or e.p.y>player.y-100 or e.p.distance_to(player)<135): return
	e.fire -= dt
	if kind == "sniper":
		if e.warning > 0:
			e.warning -= dt
			if e.warning <= 0:
				var end: Vector2 = e.p+e.aim*1100
				beams.append({"a":e.p,"b":end,"life":0.40,"duration":0.40,"c":RED,"width":7.0,"kind":"laser"})
				if Geometry2D.get_closest_point_to_segment(player,e.p,end).distance_to(player) < 17:
					hurt_player(2)
				e.fire = 2.85*(1.25 if difficulty==1 else 1.0)
				e.volleys = int(e.get("volleys",0))+1
		elif e.fire <= 0:
			e.aim = e.p.direction_to(player)
			e.beam_origin = e.p
			e.warning = [1.25,1.20,1.05][difficulty]
		return
	if e.fire > 0: return
	var aim: Vector2 = e.p.direction_to(player)
	if kind=="interceptor" and difficulty!=0:
		var lead=(target-player).limit_length(100.0)
		aim=e.p.direction_to(clamp_position(player+lead*0.55))
	match kind:
		"gunner","interceptor": enemy_shot(e.p,aim,250)
		"heavy": spread(e.p,aim,5,0.21,200)
		"carrier":
			if not director.boss_active and enemies.size()<director.enemy_budget(): spawn_kind("scout",e.p+Vector2(-28,26))
			if not director.boss_active and enemies.size()<director.enemy_budget(): spawn_kind("rammer",e.p+Vector2(28,26))
			spread(e.p,Vector2.DOWN,3,0.25,180)
	e.volleys = int(e.get("volleys",0))+1
	if e.get("trait","")=="burst" and kind!="sniper":
		spread(e.p,aim,2,0.30,210)
	e.fire = float(ENEMY_DATA[kind][3])*0.88*(1.25 if difficulty==1 else 1.0)
	visuals.pulse(e.p,ENEMY_COLORS[kind],22,0.22)

func kill_enemy(index: int) -> void:
	var e = enemies[index]
	var kind: String = e.get("kind","scout")
	var value = int(e.get("value",2 if e.heavy else 1))
	enemies.remove_at(index)
	kills += 1
	earned += value
	sound("explosion")
	if kind == "boss":
		xp += ceili(value*EVOLUTION.xp_scale(director.sector))
		if director.boss_active:
			EVOLUTION.award(self,e.variant)
			if EVOLUTION.RELICS[e.variant][1]=="hull":
				max_hp+=2
				hp=mini(max_hp,hp+2)
		burst(e.p,GOLD,85)
		visuals.impact.add("explosion",e.p,150,GOLD,1.2)
		visuals.pulse(e.p,GOLD,300,1.2)
		director.boss_defeated(self,e)
	else:
		director.record_kill()
		if rank("ice_burst")>0 and float(e.get("slow",0))>0: secondary_burst(e.p,82,core_damage(),e.get("id",-1),Color("#8ce5ff"))
		pickups.append({"p":e.p,"value":value})
		burst(e.p,ENEMY_COLORS[kind],24 if e.heavy else 15)
		visuals.impact.add("explosion",e.p,60 if e.heavy else 35,Color("#ffb06a"),0.72 if e.heavy else 0.55)

func nearest_enemy(pos: Vector2) -> Dictionary:
	var best_: Dictionary = {}
	var distance = INF
	for e in enemies:
		if not can_hit(e): continue
		var d = pos.distance_squared_to(e.p)
		if d < distance:
			distance = d
			best_ = e
	return best_

func special_weapons(dt: float) -> void:
	shield_charge = maxf(0,shield_charge-dt)
	if repair > 0:
		repair_clock += dt
		if repair_clock >= 18.0-repair*3.0:
			repair_clock = 0
			if hp < max_hp:
				hp = mini(max_hp,hp+repair_amount())
				visuals.pulse(player,Color("#80ff9f"),72,0.5)
	missile_clock -= dt
	if missiles > 0 and missile_clock<=0:
		missile_clock = missile_interval(rank("missile_rate"))
		for i in range(missiles):
			shoot(player+Vector2((i-(missiles-1)*0.5)*18,0),Vector2.UP,missile_damage(),"missile")
	lightning_clock -= dt
	if lightning > 0 and lightning_clock<=0:
		lightning_clock = lightning_interval(rank("lightning_rate"))
		var origin = player
		var visited: Array = []
		for i in range(lightning+1+2*rank("storm_evolution")):
			var chosen = -1
			var dist = pow(180+rank("lightning_range")*45,2)
			for j in range(enemies.size()):
				var e = enemies[j]
				if e in visited or not can_hit(e): continue
				var d = origin.distance_squared_to(e.p)
				if d < dist:
					dist = d
					chosen = j
			if chosen < 0: break
			var e = enemies[chosen]
			beams.append({"a":origin,"b":e.p,"life":0.62,"duration":0.62,"c":Color("#a3aaff"),"width":3.0,"kind":"electric","seed":float(e.get("id",0))})
			visuals.impact.add("impact",e.p,25,Color("#a9c5ff"),0.42)
			if i==0: sound("electric")
			origin = e.p
			visited.append(e)
			damage_enemy(e,storm_damage())
			if e.hp <= 0: kill_enemy(chosen)
			if director.transition>0: return
	pulse_clock -= dt
	if rank("pulse")>0 and pulse_clock<=0:
		pulse_clock = 3.8 if rank("nova_evolution")>0 else 5.0
		visuals.pulse(player,GOLD,nova_radius(),0.55)
		for j in range(enemies.size()-1,-1,-1):
			if j>=enemies.size(): continue
			var e = enemies[j]
			if e.p.distance_to(player)<=nova_radius():
				damage_enemy(e,nova_damage())
				if e.hp<=0: kill_enemy(j)
				if director.transition>0: return
	orbit_clock -= dt
	if rank("orbit")>0 and orbit_clock<=0:
		var best_ = -1
		var dist = pow(100.0+rank("intercept_range")*25,2)
		for j in range(hostile.size()):
			var d = player.distance_squared_to(hostile[j].p)
			if d<dist:
				dist=d
				best_=j
		if best_>=0:
			visuals.pulse(hostile[best_].p,CYAN,36,0.3)
			hostile.remove_at(best_)
			orbit_clock=3.0-rank("orbit")*0.5

func rail_fire() -> void:
	var e=nearest_enemy(player)
	if e.is_empty(): return
	var endpoint=player+player.direction_to(e.p)*1000.0
	beams.append({"a":player,"b":endpoint,"life":0.44,"duration":0.44,"c":Color("#ffdf92"),"width":8.0,"kind":"laser"})
	sound("electric")
	var width=22 if rank("rail_evolution")>0 else 9
	for j in range(enemies.size()-1,-1,-1):
		var other=enemies[j]
		if can_hit(other) and Geometry2D.get_closest_point_to_segment(other.p,player,endpoint).distance_to(other.p)<=other.r+width:
			damage_enemy(other,rail_damage())
			if other.hp<=0: kill_enemy(j)
			if director.transition>0: return

# Secondary effects mark damage without mutating an enclosing collision iteration.
func secondary_burst(pos: Vector2,radius: float,amount: int,except_id: int,c: Color) -> void:
	visuals.impact.add("explosion",pos,radius,c,0.52)
	for other in enemies:
		if other.get("id",-1)==except_id or other.hp<=0 or not can_hit(other): continue
		if other.p.distance_to(pos)<=radius: damage_enemy(other,amount)

func missile_secondary(e: Dictionary,b: Dictionary) -> void:
	if rank("blast")>0:
		secondary_burst(e.p,35+rank("blast")*12,maxi(1,ceili(b.damage*0.45)),e.get("id",-1),GOLD)
	if rank("arc_missile")>0:
		var chosen: Dictionary={}
		var dist=pow(180.0+rank("lightning_range")*45,2)
		for other in enemies:
			if other==e or other.hp<=0 or not can_hit(other): continue
			var d=e.p.distance_squared_to(other.p)
			if d<dist:
				dist=d
				chosen=other
		if not chosen.is_empty():
			beams.append({"a":e.p,"b":chosen.p,"life":0.62,"duration":0.62,"c":Color("#a3aaff"),"width":3.0,"kind":"electric","seed":float(e.get("id",0))})
			damage_enemy(chosen,storm_damage())
			sound("electric")

func reap_dead() -> void:
	# Bounded cascade: each pass removes at least one enemy or exits.
	if director.transition>0: return
	for pass_ in range(LIMIT_ENEMIES):
		var removed=false
		for j in range(enemies.size()-1,-1,-1):
			if enemies[j].hp<=0:
				kill_enemy(j)
				removed=true
				if director.transition>0: return
		if not removed: return

func fire() -> void:
	sound("shot")
	shoot(player-Vector2(0,18),Vector2.UP,core_damage())
	for i in range(chain):
		shoot(player,Vector2.UP.rotated((i/2.0+1)*0.17*(1 if i%2==0 else -1)),core_damage())

func fire_drones() -> void:
	for i in range(drones):
		var pos = drone_position(i)
		var aim = Vector2.UP
		var distance = INF
		var candidates=[]
		var chosen: Dictionary={}
		for e in enemies:
			if not can_hit(e): continue
			var d = pos.distance_squared_to(e.p)
			if rank("swarm_evolution")>0: candidates.append({"e":e,"d":d})
			if d<distance:
				distance=d
				chosen=e
				var velocity: Vector2 = e.get("motion",Vector2.ZERO)
				aim=pos.direction_to(e.p+velocity*minf(0.65,sqrt(d)/690.0))
		if not candidates.is_empty():
			candidates.sort_custom(func(a,b):return a.d<b.d)
			chosen=candidates[i%mini(3,candidates.size())].e
			aim=pos.direction_to(chosen.p+chosen.get("motion",Vector2.ZERO)*minf(0.65,pos.distance_to(chosen.p)/690.0))
		var before=bullets.size()
		shoot(pos,aim,drone_damage())
		if bullets.size()>before: bullets.back().drone=true

func burst(pos: Vector2, color: Color, count: int) -> void:
	if count >= 12:
		visuals.pulse(pos,color,35.0 if count < 15 else 52.0)
	for i in range(count):
		if particles.size() >= LIMIT_PARTICLES:
			break
		particles.append({"p":pos, "v":Vector2.from_angle(rng.randf_range(0,TAU)) * rng.randf_range(40,240), "life":rng.randf_range(0.18,0.65), "c":color})

func begin_transition(e: Dictionary) -> void:
	wreck=e.duplicate(true)
	boss_mechanics.reset()
	death_fx_clock=0
	smoke_clouds.clear()
	shake=20
	touch_id=-1
	mouse_held=false
	banner_time=0
	# Existing ships fly away, not deleted. Their projectiles drift out.
	for other in enemies:
		other.retreat=true
		other.warning=0.0

func transition_step(dt: float,t: float) -> void:
	shake=maxf(0,shake-dt*20)
	damage_flash=0
	for i in range(enemies.size()-1,-1,-1):
		var e=enemies[i]
		e.p+=Vector2(0,310)*dt
		if e.p.y>SIZE.y+100: enemies.remove_at(i)
	for i in range(hostile.size()-1,-1,-1):
		hostile[i].p+=hostile[i].v*dt
		hostile[i].life-=dt*3
		if hostile[i].life<=0 or hostile[i].p.y>950 or hostile[i].p.y< -100 or hostile[i].p.x< -100 or hostile[i].p.x>580: hostile.remove_at(i)
	for i in range(bullets.size()-1,-1,-1):
		bullets[i].p+=bullets[i].v*dt
		if not Rect2(-100,-100,680,1054).has_point(bullets[i].p): bullets.remove_at(i)
	for item in pickups:
		xp+=ceili(item.value*EVOLUTION.xp_scale(director.sector))
	pickups.clear()
	if t<1.9:
		death_fx_clock-=dt
		if death_fx_clock<=0:
			death_fx_clock=0.16
			var pos: Vector2=director.death_pos+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(0,65)
			burst(pos,Color("#ffb06a"),27)
			burst(pos,Color("#fff2c0"),12)
			visuals.pulse(pos,GOLD,95,0.5)
			visuals.impact.add("explosion",pos,85,Color("#ff9a54"),0.9)
			smoke_clouds.append({"p":pos,"life":1.9,"r":rng.randf_range(18,36)})
			shake=16
			sound("explosion")
	elif t<4.45:
		var progress=smoothstep(0.0,1.0,clampf((t-2.15)/2.30,0,1))
		player=director.entry_pos.lerp(PORTAL_POS,progress)
	elif director.switched:
		player=PORTAL_POS.lerp(Vector2(240,650),smoothstep(0.0,1.0,clampf((t-4.45)/1.35,0,1)))
	for i in range(smoke_clouds.size()-1,-1,-1):
		var cloud=smoke_clouds[i]
		cloud.life-=dt
		cloud.p.y+=dt*23
		cloud.r+=dt*22
		if cloud.life<=0: smoke_clouds.remove_at(i)
	for i in range(particles.size()-1,-1,-1):
		particles[i].p+=particles[i].v*dt
		particles[i].life-=dt
		if particles[i].life<=0: particles.remove_at(i)
	for i in range(beams.size()-1,-1,-1):
		beams[i].life-=dt
		if beams[i].life<=0: beams.remove_at(i)

func tick(dt: float) -> void:
	if director.transition>0:
		director.tick(self,dt)
		if director.transition<=0:
			wreck.clear()
			hostile.clear()
			bullets.clear()
			if xp>=threshold(): offer_perks()
			save_run()
		return
	elapsed += dt
	invuln = maxf(0, invuln-dt)
	shake = maxf(0,shake-dt*25)
	flash = maxf(0,flash-dt)
	damage_flash = maxf(0,damage_flash-dt)
	banner_time = maxf(0,banner_time-dt)
	var keyboard = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var move_speed=speed*(1.0+minf(0.5,relic_bonus("speed")))
	if keyboard.length_squared() > 0: target = clamp_position(player+keyboard*move_speed*dt)
	player = player.move_toward(target,move_speed*dt)
	boss_mechanics.advance(self,dt)
	if state!="run": return
	# spawn_timer remains a test-only freeze hook.
	if spawn_timer < 90: director.tick(self,dt)
	fire_timer -= dt
	if fire_timer <= 0:
		fire()
		fire_timer += interval
	drone_clock -= dt
	if drone_clock<=0 and fire_timer<90:
		fire_drones()
		drone_clock += drone_interval(rank("drone_rate"))
	special_weapons(dt)
	if rank("rail")>0 and director.transition<=0:
		weapon_clock-=dt
		if weapon_clock<=0:
			weapon_clock=rail_interval()
			rail_fire()
	reap_dead()
	if director.transition>0: return
	if state != "run": return
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		update_enemy(e,dt)
		if e.hp<=0:
			kill_enemy(i)
			if director.transition>0: return
			continue
		if state != "run": return
		if e.p.y > SIZE.y+70 or (e.get("kind","scout")!="boss" and float(e.get("age",0))>18.0) or (e.get("kind","scout")=="interceptor" and (e.p.x < -90 or e.p.x > 570)):
			enemies.remove_at(i)
		elif e.p.distance_to(player) < e.r+8:
			if e.get("kind","scout") != "boss":
				enemies.remove_at(i)
				burst(e.p,RED,16)
			hurt_player()
			if state != "run": return
	for i in range(hostile.size()-1,-1,-1):
		if i>=hostile.size(): continue
		var h = hostile[i]
		var old: Vector2 = h.p
		h.p += h.v*dt
		h.life -= dt
		if Geometry2D.get_closest_point_to_segment(player,old,h.p).distance_to(player)<8+h.r:
			hostile.remove_at(i)
			var old_hp = hp
			hurt_player()
			if state != "run": return
			if hp<old_hp: break
		elif h.life<=0 or h.p.x < -40 or h.p.x>520 or h.p.y < -50 or h.p.y>900:
			hostile.remove_at(i)
	for i in range(bullets.size()-1,-1,-1):
		var b = bullets[i]
		b.prev = b.p
		if b.kind == "missile":
			var e = nearest_enemy(b.p)
			if not e.is_empty():
				var desired: Vector2 = b.p.direction_to(e.p)*420
				b.v = b.v.lerp(desired,minf(1,dt*5)).normalized()*420
		b.p += b.v*dt
		var hit = false
		for j in range(enemies.size()-1,-1,-1):
			var e = enemies[j]
			if e.get("id",-1) in b.hit_ids or not can_hit(e): continue
			if Geometry2D.get_closest_point_to_segment(e.p,b.prev,b.p).distance_to(e.p)<=e.r+3:
				var amount: int=b.damage
				if b.get("drone",false) and e.get("kind","")=="boss": amount=ceili(amount*(1.0+rank("focus")*0.10+relic_bonus("focus")))
				damage_enemy(e,amount)
				if b.kind=="plasma" and rank("cryo")>0: e.slow=(1.0+rank("frost_time")*0.5)*(1.0+relic_bonus("frost"))
				if b.kind=="missile": missile_secondary(e,b)
				sound("hit")
				burst(b.p,CYAN,3)
				b.hit_ids.append(e.get("id",-1))
				if e.hp <= 0: kill_enemy(j)
				if b.pierce > 0: b.pierce -= 1
				else: hit = true
				break
		if hit or b.p.y < -50 or b.p.y>900 or b.p.x < -50 or b.p.x>530: bullets.remove_at(i)
		if director.transition>0: return
	reap_dead()
	if director.transition>0: return
	for i in range(pickups.size()-1,-1,-1):
		var item = pickups[i]
		item.age = float(item.get("age",0.0))+dt
		item.p += Vector2(0,70)*dt
		if player.distance_to(item.p)<magnet*(1.0+relic_bonus("magnet")) or item.age>2.0: item.p = item.p.move_toward(player,420*dt)
		if player.distance_to(item.p)<24:
			xp_fraction += item.value*(EVOLUTION.xp_scale(director.sector)*(1.0+rank("collector")*0.1+relic_bonus("xp"))-1.0)
			xp += item.value+int(xp_fraction)
			xp_fraction -= int(xp_fraction)
			sound("pickup")
			pickups.remove_at(i)
			burst(player,GOLD,4)
		elif item.p.y>SIZE.y+30 and item.age<2.0:
			item.p.y=SIZE.y-25
			item.age=2.0
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p.p += p.v*dt
		p.life -= dt
		if p.life <= 0: particles.remove_at(i)
	for i in range(beams.size()-1,-1,-1):
		beams[i].life -= dt
		if beams[i].life<=0: beams.remove_at(i)
	if xp >= threshold(): offer_perks()

func text_at(s: String, p: Vector2, size: int, color: Color = Color.WHITE) -> void:
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func centered(s: String, y: float, size: int, color: Color = Color.WHITE) -> void:
	var w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	text_at(s,Vector2((SIZE.x-w)/2,y),size,color)

func button_box(rect: Rect2, label: String) -> void:
	draw_rect(rect,Color("#143345"))
	draw_rect(rect,CYAN,false,1.5)
	centered(label,rect.position.y + rect.size.y / 2 + 8,25,CYAN)

func load_sprites() -> void:
	for id in SPRITE_PATHS:
		var path = "res://assets/sprites/%s.png" % SPRITE_PATHS[id]
		if ResourceLoader.exists(path):
			var texture = ResourceLoader.load(path) as Texture2D
			if texture != null:
				sprites[id] = texture
	# Match art by the stable biome ID rather than relying on alphabetical order.
	for id in BIOMES.IDS:
		var path="res://assets/sprites/bosses/%s.png"%id
		if ResourceLoader.exists(path):
			var texture=ResourceLoader.load(path) as Texture2D
			if texture!=null: boss_sprites[id]=texture

func boss_texture(variant: int) -> Texture2D:
	return boss_sprites.get(BIOMES.IDS[variant])

func draw_boss_art(variant: int,pos: Vector2,width: float,tint: Color=Color.WHITE) -> bool:
	var texture=boss_texture(variant)
	if texture==null: return false
	var extent=Vector2(width,width*float(texture.get_height())/maxf(1,texture.get_width()))
	draw_texture_rect(texture,Rect2(pos-extent*0.5,extent),false,tint)
	return true

func draw_sprite(id: String, pos: Vector2, width: float, tint: Color = Color.WHITE) -> bool:
	if not sprites.has(id):
		return false
	var texture: Texture2D = sprites[id]
	var extent = Vector2(width, width * float(texture.get_height()) / maxf(1.0, texture.get_width()))
	draw_texture_rect(texture, Rect2(pos - extent * 0.5, extent), false, tint)
	return true

func ship(pos: Vector2, radius: float, color: Color) -> void:
	var id = "player" if radius > 10 else "combat_drone"
	var width = 56.0 if id == "player" else 25.0
	if draw_sprite(id, pos, width):
		return
	draw_circle(pos,radius*1.7,Color(color,0.08))
	draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-radius),pos+Vector2(radius*0.8,radius),pos+Vector2(0,radius*0.5),pos+Vector2(-radius*0.8,radius)]),color)
	draw_circle(pos,radius*0.22,Color.WHITE)

func draw_enemy(e: Dictionary) -> void:
	var kind: String = e.get("kind","scout")
	var c: Color = ENEMY_COLORS[kind]
	var id = "enemy_light"
	if kind in ["heavy","carrier"]: id = "enemy_heavy"
	if kind == "boss":
		c = BOSS_COLORS[e.variant]
		id = ["guardian","enemy_heavy","guardian","enemy_heavy","guardian"][e.variant%5]
	var width = float(e.r)*2.65
	var trait_: String=e.get("trait","")
	if TRAIT_COLORS.has(trait_): c=TRAIT_COLORS[trait_]
	var tint = Color.WHITE.lerp(c,0.65) if kind!="scout" or trait_!="" else Color.WHITE
	if float(e.get("hit",0.0))>0: tint = Color(1.7,1.7,1.7)
	visuals.glow(self,e.p,float(e.r)*1.5,Color(c,0.25))
	var individual = false
	if kind=="boss":
		var boss_tint=Color(1.7,1.7,1.7) if float(e.get("hit",0))>0 else Color.WHITE
		individual=draw_boss_art(e.variant,e.p,width,boss_tint)
	if not individual and not draw_sprite(id,e.p,width,tint): draw_circle(e.p,e.r,c)
	if int(e.get("barrier",0))>0: draw_arc(e.p,e.r+6,0,TAU,32,c,2.5,true)
	if trait_=="swift": draw_line(e.p,e.p-Vector2(0,30),c,3,true)
	if trait_=="burst": draw_circle(e.p+Vector2(-9,6),4,c); draw_circle(e.p+Vector2(9,6),4,c)
	match kind:
		"gunner":
			draw_circle(e.p+Vector2(0,e.r*0.65),5,GOLD)
		"rammer":
			draw_line(e.p,e.p-Vector2(0,25),Color(c,0.65),4,true)
			if not e.get("retreat",false) and int(e.get("ram_state",0))==1:
				draw_line(e.p,e.p+e.ram_aim*390,Color(GOLD,0.55),2,true)
				draw_arc(e.p,e.r+9,0,TAU,32,GOLD,3,true)
			elif not e.get("retreat",false) and int(e.get("ram_state",0))==2:
				draw_line(e.p,e.p-e.ram_aim*65,Color(c,0.85),6,true)
		"interceptor":
			draw_line(e.p+Vector2(-18,0),e.p+Vector2(18,0),c,3,true)
		"carrier":
			draw_arc(e.p,e.r+6,0,TAU,28,c,2,true)
		"sniper":
			draw_circle(e.p,6,Color.WHITE)
			if float(e.get("warning",0))>0:
				var end: Vector2 = e.p+e.aim*1100
				draw_line(e.p,end,Color(RED,0.35),5,true)
				draw_line(e.p,end,Color(GOLD,0.8),1,true)
		"boss":
			if not individual:
				if e.variant==1:
					for i in range(6):
						var pos: Vector2 = e.p+Vector2.from_angle(i*TAU/6+world_time*0.3)*72
						draw_sprite("enemy_light",pos,43,Color("#98ffc6"))
				elif e.variant==2:
					for side in [-1,1]:
						var pos: Vector2 = e.p+Vector2(side*67,0)
						draw_sprite("enemy_heavy",pos,81,Color("#ffcb77"))
						draw_line(e.p,pos,Color(c,0.65),4,true)
				if e.variant==3:
					for side in [-1,1]:
						draw_sprite("enemy_light",e.p+Vector2(side*75,12),90,Color("#a1eaff"))
					draw_arc(e.p,90,PI,TAU,48,Color(c,0.7),5,true)
				elif e.variant==4:
					for i in range(4):
						var pos: Vector2=e.p+Vector2.from_angle(world_time*0.7+i*TAU/4)*83
						draw_sprite("guardian",pos,44,Color("#e995ff"))
					draw_circle(e.p,21,Color("#18082c"))
				if e.variant>=5:
					var count=3+e.variant%5
					for i in range(count):
						var angle=TAU*i/count+world_time*(0.12+float(e.variant%3)*0.1)
						var pos: Vector2=e.p+Vector2.from_angle(angle)*(75+float(e.variant%4)*5)
						draw_line(e.p,pos,Color(c,0.35),3,true)
						draw_sprite(["enemy_light","replicator","enemy_heavy"][e.variant%3],pos,32+float(e.variant%4)*7,Color.WHITE.lerp(c,0.65))
					if e.variant%2==0: draw_arc(e.p,101,world_time,world_time+PI*1.5,48,Color(c,0.7),4,true)
			if e.guard>0: draw_arc(e.p,e.r+24,0,TAU,48,Color("#9beeff"),5,true)
			draw_arc(e.p,e.r+9,0,TAU,48,Color(c,0.65),2,true)
			var floor_hp = int(ceil(float(e.maxhp)*[0.66,0.33,0.0][e.stage]))
			if not boss_phase_ready(e) and e.hp<=maxi(1,floor_hp):
				draw_arc(e.p,e.r+17,0,TAU,48,Color("#a8e8ff"),4,true)
			if e.warning>0:
				draw_line(e.beam_origin,e.beam_origin+e.aim*1100,Color(GOLD,0.7),3,true)
	if kind!="boss" and int(e.get("maxhp",1))>4 and e.hp<e.maxhp:
		draw_rect(Rect2(e.p.x-e.r,e.p.y-e.r-7,e.r*2,3),Color("#291b35"))
		draw_rect(Rect2(e.p.x-e.r,e.p.y-e.r-7,e.r*2*float(e.hp)/e.maxhp,3),c)

func draw_transition() -> void:
	var t=director.TRANSITION_DURATION-director.transition
	if t<2.1 and not wreck.is_empty():
		var fade_=1.0-clampf((t-0.65)/1.45,0,1)
		if not draw_boss_art(director.death_variant,director.death_pos,175,Color(0.8,0.45,0.3,fade_)):
			draw_sprite(["guardian","enemy_heavy","guardian","enemy_heavy","guardian"][director.death_variant%5],director.death_pos,175,Color(0.8,0.45,0.3,fade_))
	for cloud in smoke_clouds:
		visuals.glow(self,cloud.p,cloud.r,Color(0.38,0.39,0.46,clampf(cloud.life/1.9,0,1)*0.8))
	if t>=1.8:
		var scale_=smoothstep(0.0,1.0,clampf((t-1.8)/0.7,0,1))
		if t>5.0: scale_*=1.0-smoothstep(0.0,1.0,(t-5.0)/0.8)
		var r=85*scale_
		if r>0.5:
			visuals.glow(self,PORTAL_POS,r*1.7,Color(0.3,0.55,1,0.7))
			draw_circle(PORTAL_POS,r*0.73,Color("#070a25"))
			for i in range(5):
				var a=world_time*(1.1+i*0.25)+i*TAU/5
				draw_arc(PORTAL_POS,r*(0.62+i*0.095),a,a+PI*1.55,48,Color(0.4+i*0.11,0.68,1,0.75),3.0,true)
			for i in range(18):
				var a=world_time*2+i*TAU/18
				var p=PORTAL_POS+Vector2.from_angle(a)*r*(0.92+0.15*sin(a*3))
				draw_circle(p,2.3,Color("#e5f7ff"))

func menu_button(rect: Rect2,label: String,index: int) -> void:
	var active=menu_focus==index
	var bg=Color("#1c475e") if active else Color("#112a3e")
	var edge=CYAN if active else Color("#406d88")
	draw_rect(rect,bg)
	draw_rect(rect,edge,false,2.0 if active else 1.0)
	draw_line(rect.position,rect.position+Vector2(34,0),CYAN,3)
	centered(label,rect.position.y+rect.size.y/2+8,24,CYAN if active else Color("#d4e7f2"))

func draw_volume(id: String,label: String,y: float,index: int) -> void:
	var percent=int(audio_settings.values[id])
	var color=CYAN if menu_focus==index else Color("#8ab6ca")
	text_at(label,Vector2(SLIDER_X,y-36),22,Color.WHITE)
	var value="%d%%"%percent
	var value_w=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	text_at(value,Vector2(SLIDER_X+SLIDER_WIDTH-value_w,y-36),20,color)
	draw_rect(Rect2(SLIDER_X,y-5,SLIDER_WIDTH,10),Color("#213749"))
	draw_rect(Rect2(SLIDER_X,y-5,SLIDER_WIDTH*percent/100.0,10),color)
	var point=Vector2(SLIDER_X+SLIDER_WIDTH*percent/100.0,y)
	visuals.glow(self,point,28,Color(color,0.5))
	draw_circle(point,13,Color("#153248"))
	draw_arc(point,13,0,TAU,32,color,2.5,true)
	draw_circle(point,6,Color.WHITE)

func draw_options() -> void:
	draw_rect(Rect2(24,138,432,660),Color(0.025,0.055,0.10,0.96))
	draw_rect(Rect2(24,138,432,660),Color("#36576f"),false,1.0)
	centered("ОПЦИИ",205,38,CYAN)
	draw_volume("music","Музыка",MUSIC_Y,0)
	draw_volume("sfx","Звуковые эффекты",SFX_Y,1)
	centered("Сложность",505,23,CYAN if menu_focus==2 else Color.WHITE)
	for i in range(3):
		var rect=difficulty_rect(i)
		var selected=i==audio_settings.difficulty
		draw_rect(rect,Color("#1c475e") if selected else Color("#112a3e"))
		draw_rect(rect,CYAN if selected else Color("#406d88"),false,2.0 if selected else 1.0)
		var label=DIFFICULTY_NAMES[i]
		var w=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		text_at(label,rect.position+Vector2((rect.size.x-w)/2,34),15,CYAN if selected else Color.WHITE)
	centered(DIFFICULTY_HINTS[audio_settings.difficulty],611,18,GOLD)
	centered("Новая сложность — для новых врагов",643,15,Color("#a3bbcc"))
	centered("Настройки сохраняются автоматически",674,15,Color("#a3bbcc"))
	menu_button(OPTIONS_BACK,"НАЗАД",3)

func _draw() -> void:
	var home=state in ["menu","confirm_new"] or (state=="options" and options_return=="menu")
	visuals.background(self, SIZE*0.5 if home else player, 0 if home else director.biome())
	if not home:
		var jolt = Vector2(sin(world_time*85),cos(world_time*103))*shake if state == "run" else Vector2.ZERO
		draw_set_transform(jolt)
		visuals.underlay(self)
		for item in pickups:
			visuals.glow(self,item.p,15,Color(GOLD,0.6))
			var d = 5.0 + sin(world_time*7+item.p.x)*1.2
			draw_colored_polygon(PackedVector2Array([item.p+Vector2(0,-d),item.p+Vector2(d,0),item.p+Vector2(0,d),item.p+Vector2(-d,0)]),GOLD)
			draw_circle(item.p,1.7,Color.WHITE)
		boss_mechanics.draw(self)
		for e in enemies:
			draw_enemy(e)
		if director.transition>0:
			draw_transition()
		for p in particles:
			var opacity = clampf(p.life*2.5,0,1)
			draw_line(p.p,p.p-p.v*0.035,Color(p.c,opacity*0.6),2.0,true)
			draw_circle(p.p,1.8,Color(p.c,opacity))
		for b in bullets:
			var c = GOLD if b.kind == "missile" else CYAN
			var tail = b.p-b.v.normalized()*24
			draw_line(b.p,tail,Color(c,0.22),10,true)
			draw_line(b.p,tail,c,4,true)
			draw_line(b.p,b.p-b.v.normalized()*10,Color.WHITE,1.5,true)
		visuals.overlay(self)
		for h in hostile:
			visuals.glow(self,h.p,h.r*3.5,Color("#ff3458",0.65))
			draw_circle(h.p,h.r+2,Color("#7e1b45"))
			draw_circle(h.p,h.r,Color("#ff556c"))
			draw_circle(h.p,h.r*0.42,Color("#fff2c5"))
		for beam in beams:
			var duration: float=beam.get("duration",0.28)
			var age=maxf(0,duration-beam.life)
			var opacity=clampf(beam.life/duration,0,1)
			if beam.get("kind","laser")=="electric":
				visuals.impact.electric(self,beam.a,beam.b,beam.c,age,beam.get("seed",0.0),opacity,beam.width)
			else:
				visuals.impact.laser(self,beam.a,beam.b,beam.c,beam.width,age,opacity)
		var ship_scale=1.0
		if director.transition>0:
			var t=director.TRANSITION_DURATION-director.transition
			if t>=2.15 and t<4.45: ship_scale=1.0-smoothstep(0.0,1.0,(t-2.15)/2.30)
			elif t>=4.45: ship_scale=smoothstep(0.0,1.0,(t-4.45)/1.35)
		for i in range(drones):
			var pos = player+(drone_position(i)-player)*ship_scale
			draw_line(pos+Vector2(0,8)*ship_scale,pos+Vector2(0,19)*ship_scale,Color(CYAN,0.25*ship_scale),3)
			if director.transition>0: draw_sprite("combat_drone",pos,25*ship_scale,Color(1,1,1,ship_scale))
			else: ship(pos,7,PURPLE if i%3==0 else CYAN)
		visuals.engine(self,player,ship_scale)
		if director.transition>0: draw_sprite("player",player,56*ship_scale,Color(1,1,1,ship_scale))
		elif invuln <= 0 or int(world_time*14)%2 == 0:
			ship(player,20,CYAN)
		if hostile.size()>0:
			draw_circle(player,3,Color.WHITE)
		if aegis > 0 and shield_charge <= 0 and director.transition<=0:
			draw_arc(player,34,0,TAU,40,Color(CYAN,0.8),2.5,true)
		if repair > 0 and director.transition<=0:
			draw_sprite("replicator",player+Vector2(-39,24),29)
		if invuln > 0:
			draw_arc(player,29,0,TAU,36,Color(CYAN,0.48),2,true)
		if flash > 0:
			visuals.glow(self,player,80*(1-flash),Color(CYAN,flash*0.6))
		draw_set_transform(Vector2.ZERO)
		visuals.damage_overlay(self,damage_flash,float(hp)/max_hp)
		if director.transition>0:
			var t=director.TRANSITION_DURATION-director.transition
			var f=maxf(0,1.0-absf(t-4.45)/0.28)
			draw_rect(Rect2(Vector2.ZERO,SIZE),Color(0.8,0.92,1,f*0.85))
			if not wreck.is_empty() and t>=0.65 and t<4.4:
				draw_rect(Rect2(18,112,444,62),Color(0.05,0.08,0.13,0.95))
				draw_rect(Rect2(18,112,444,62),GOLD,false,1.5)
				centered("АРТЕФАКТ • "+EVOLUTION.RELICS[director.death_variant][0],136,17,GOLD)
				centered(EVOLUTION.description(director.death_variant),158,14,CYAN)
		if banner_time>0:
			draw_rect(Rect2(10,125,460,43),Color(0.02,0.04,0.10,0.9))
			centered(banner,153,19,GOLD)
		draw_rect(Rect2(0,0,SIZE.x,98),Color(0.02,0.05,0.09,0.94))
		text_at("Ур. %d   Рой %d   %ds" % [level,drones,int(elapsed)],Vector2(16,32),21)
		text_at("Корпус %d/%d   Уничтожено %d" % [hp,max_hp,kills],Vector2(16,57),17,RED if damage_flash>0 else Color.WHITE)
		text_at("Сектор %d • %s" % [director.sector+1,preload("res://scripts/director.gd").NAMES[director.biome()]],Vector2(16,94),14,GOLD)
		if director.boss_active:
			for e in enemies:
				if e.get("kind","")=="boss":
					var modes=boss_mechanics.combo_modes(e,director.sector)
					var description=BIOMES.LABELS[modes[0]] if modes.size()==1 else "Комбинация ×%d"%modes.size()
					text_at("%s • %d/3 · %s" % [BOSS_NAMES[e.variant],e.stage+1,description],Vector2(20,126),14,BOSS_COLORS[e.variant])
					draw_rect(Rect2(20,103,440,9),Color("#35152f"))
					draw_rect(Rect2(20,103,440*clampf(float(e.hp)/e.maxhp,0,1),9),RED)
					break
		text_at("Опыт: %d / %d"%[xp,threshold()],Vector2(16,70),12,CYAN)
		draw_rect(Rect2(16,76,448,7),Color("#20374c"))
		draw_rect(Rect2(16,76,448*clampf(float(xp)/threshold(),0,1),7),GOLD)
		draw_rect(Rect2(418,14,52,55),Color("#223d55"))
		text_at("II",Vector2(436,49),24)
	if state == "run":
		return
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(0.015,0.03,0.07,0.43 if home else 0.83))
	match state:
		"menu":
			visuals.glow(self,Vector2(240,130),118,Color(CYAN,0.25))
			draw_sprite("player",Vector2(240,130+sin(world_time*1.5)*5),178)
			centered("СВЕТОРОЙ",255,48,CYAN)
			centered("L U M E S W A R M",292,19,PURPLE)
			centered("Из искры рождается рой",357,23)
			centered("Рекорд: %d с   Кристаллы: %d"%[best,bank],422,18,GOLD)
			if saved_run.is_empty():
				menu_button(MENU_START,"СТАРТ",0)
				menu_button(MENU_OPTIONS,"ОПЦИИ",1)
				menu_button(MENU_EXIT,"ВЫХОД",2)
			else:
				menu_button(MENU_CONTINUE,"ПРОДОЛЖИТЬ",0)
				menu_button(MENU_NEW,"НОВЫЙ ЗАБЕГ",1)
				menu_button(MENU_SETTINGS,"ОПЦИИ",2)
				menu_button(MENU_QUIT,"ВЫХОД",3)
				centered("Сохранение: сектор %d • ур. %d"%[saved_run.director.sector+1,saved_run.game.level],748,18,GOLD)
			centered("0.4.4 • CHOICE",810,15,Color("#85a6b8"))
		"confirm_new":
			centered("НОВЫЙ ЗАБЕГ?",330,34,GOLD)
			centered("Текущий забег будет заменён.",400,21)
			menu_button(CONFIRM_NEW,"НАЧАТЬ ЗАНОВО",0)
			menu_button(CONFIRM_BACK,"ОТМЕНА",1)
		"options":
			draw_options()
		"over":
			centered("СИГНАЛ ПОТЕРЯН",300,35,RED)
			centered("Время: %d с   Уровень: %d" % [int(elapsed),level],380,23)
			centered("Уничтожено: %d   Кристаллы: +%d" % [kills,earned],425,22,GOLD)
			menu_button(RESULT_RETRY,"ЕЩЁ РАЗ",0)
			menu_button(RESULT_MENU,"ГЛАВНОЕ МЕНЮ",1)
		"paused":
			centered("ПАУЗА",330,42,CYAN)
			menu_button(PAUSE_RESUME,"ПРОДОЛЖИТЬ",0)
			menu_button(PAUSE_OPTIONS,"ОПЦИИ",1)
			menu_button(PAUSE_SAVE_MENU,"СОХРАНИТЬ И В МЕНЮ",2)
		"perk":
			centered("ЭВОЛЮЦИЯ",196,38,GOLD)
			centered("Выбери усиление • уровень %d" % (level+1),231,20)
			if level<5: centered("Бонус уровня: +1 корпус",252,14,CYAN)
			for i in range(choices.size()):
				var perk = choices[i]
				var rect = perk_rect(i)
				var tier: int = perk.tier
				draw_rect(rect,PERK_RULES.BG[tier])
				draw_rect(rect,PERK_RULES.EDGE[tier],false,2.0)
				var label="%s • %d → %d (∞)"%[PERK_RULES.LABELS[tier],rank(perk.id),rank(perk.id)+1] if perk.max==0 else "%s • %d/%d → %d/%d"%[PERK_RULES.LABELS[tier],rank(perk.id),perk.max,rank(perk.id)+1,perk.max]
				text_at(label,rect.position+Vector2(16,25),14,PERK_RULES.EDGE[tier])
				var title_size=24
				while font.get_string_size(perk.title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>396 and title_size>14: title_size-=1
				text_at(perk.title,rect.position+Vector2(16,57),title_size,Color.WHITE)
				var lines = preview(perk.id)
				var first_size=18
				while font.get_string_size(lines[0],HORIZONTAL_ALIGNMENT_LEFT,-1,first_size).x>396 and first_size>12: first_size-=1
				var second_size=16
				while font.get_string_size(lines[1],HORIZONTAL_ALIGNMENT_LEFT,-1,second_size).x>396 and second_size>12: second_size-=1
				text_at(lines[0],rect.position+Vector2(16,91),first_size,Color.WHITE)
				text_at(lines[1],rect.position+Vector2(16,119),second_size,PERK_RULES.EDGE[tier])


func run_smoke() -> void:
	start_run()
	rng.seed = 178
	assert(state == "run" and drones == 3)
	target = Vector2(100,500)
	for i in range(120):
		if state == "perk":
			apply_perk(choices[0].id)
		if state == "run":
			tick(1.0/60)
	assert(player.distance_to(target)<2)
	assert(enemies.size() <= LIMIT_ENEMIES)
	enemies.clear()
	bullets.clear()
	pickups.clear()
	spawn_timer = 100
	fire_timer = 100
	var old_kills = kills
	var old_xp = xp
	enemies.append({"p": player - Vector2(0,60), "hp":1,"r":10.0,"v":0.0,"heavy":false,"phase":0.0})
	shoot(player - Vector2(0,45),Vector2.UP,2)
	tick(1.0/30)
	assert(kills == old_kills + 1 and pickups.size() == 1)
	pickups[0].p = player
	tick(1.0/60)
	assert(xp == old_xp + 1)
	xp = threshold()
	offer_perks()
	assert(choices.size() == 3)
	apply_perk("drones")
	assert(drones == 4 and level >= 2)
	toggle_pause()
	assert(state == "paused")
	toggle_pause()
	assert(state == "run")
	hp = 1
	invuln = 0
	enemies.append({"p":player,"hp":1,"r":10.0,"v":0.0,"heavy":false,"phase":0.0})
	tick(1.0/60)
	assert(state == "over" and hp == 0)
	start_run()
	assert(drones == 3 and level == 1 and enemies.is_empty())
	print("SMOKE PASS: movement, simulation, bullet hit, pickup, perks, pause, death and restart")
	get_tree().quit()
