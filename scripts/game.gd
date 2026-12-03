extends Node2D
## First playable vertical slice. Simulation coordinates match the logical viewport.

const SIZE = Vector2(480, 854)
const CYAN = Color("#70f8e6")
const GOLD = Color("#ffd079")
const PURPLE = Color("#cba0ff")
const RED = Color("#ff667f")
const LIMIT_ENEMIES = 96
const LIMIT_BULLETS = 240
const LIMIT_PARTICLES = 380
const PERKS = [
	{"id":"drones", "title":"Репликация", "desc":"+2 боевых дрона"},
	{"id":"fire", "title":"Перегрузка", "desc":"Скорострельность +25%"},
	{"id":"damage", "title":"Плазма", "desc":"Урон +1"},
	{"id":"shield", "title":"Регенерация", "desc":"Корпус +2, полное восстановление"},
	{"id":"magnet", "title":"Притяжение", "desc":"Радиус сбора +45"},
	{"id":"speed", "title":"Форсаж", "desc":"Скорость +50"},
	{"id":"chain", "title":"Резонанс", "desc":"Дополнительный снаряд ядра"},
]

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
var interval = 0.45
var speed = 440.0
var magnet = 100.0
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
var smoke = false
var audio = preload("res://scripts/audio.gd").new()
var music = preload("res://scripts/music.gd").new()

func _ready() -> void:
	rng.randomize()
	load_sprites()
	add_child(audio)
	add_child(music)
	load_profile()
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if smoke:
		run_smoke()
	else:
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

func start_run() -> void:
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
	interval = 0.45
	speed = 440
	magnet = 100
	chain = 0
	xp = 0
	level = 1
	kills = 0
	earned = 0
	enemies.clear()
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

func finish_run() -> void:
	if state != "run":
		return
	state = "over"
	bank += earned
	best = maxi(best, int(elapsed))
	if not smoke:
		save_profile()
		music.play_track("defeat")

func threshold() -> int:
	return 5 + (level - 1) * 3

func offer_perks() -> void:
	sound("level_up")
	state = "perk"
	touch_id = -1
	mouse_held = false
	target = player
	var pool: Array = PERKS.duplicate()
	choices.clear()
	while choices.size() < 3 and not pool.is_empty():
		var idx = rng.randi_range(0, pool.size() - 1)
		var perk = pool.pop_at(idx)
		if perk.id == "drones" and drones >= 30:
			continue
		if perk.id == "chain" and chain >= 3:
			continue
		choices.append(perk)

func apply_perk(id: String) -> void:
	match id:
		"drones": drones = mini(30, drones + 2)
		"fire": interval = maxf(0.12, interval * 0.8)
		"damage": damage += 1
		"shield":
			max_hp += 2
			hp = max_hp
		"magnet": magnet += 45
		"speed": speed += 50
		"chain": chain = mini(3, chain + 1)
	xp -= threshold()
	level += 1
	flash = 0.3
	visuals.pulse(player, GOLD, 110.0, 0.65)
	state = "run"
	if xp >= threshold():
		offer_perks()

func _input(event: InputEvent) -> void:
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
		music.set_run_paused(true)
		touch_id = -1
		mouse_held = false
		target = player
	elif state == "paused":
		state = "run"
		music.set_run_paused(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state == "run":
		toggle_pause()

func handle_tap(p: Vector2) -> bool:
	match state:
		"menu", "over":
			if Rect2(48, 560, 384, 76).has_point(p):
				start_run()
			return true
		"paused":
			if Rect2(48, 440, 384, 76).has_point(p):
				toggle_pause()
			return true
		"perk":
			for i in range(choices.size()):
				if Rect2(38, 310 + i * 105, 404, 88).has_point(p):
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
		if state == "run" and not smoke:
			music.update_combat(elapsed, hp, max_hp, drones, enemies.size())
	visuals.advance(minf(delta,0.05),player,state == "run")
	queue_redraw()

func drone_position(i: int) -> Vector2:
	var ring = 1 + int(i / 10.0)
	var angle = elapsed * (0.8 if i % 2 == 0 else -0.5) + i * 2.39996
	return player + Vector2.from_angle(angle) * (27.0 + ring * 18.0 + i % 3 * 5)

func spawn_enemy() -> void:
	if enemies.size() >= LIMIT_ENEMIES:
		return
	var tier = int(elapsed / 24.0)
	var heavy = elapsed > 14 and rng.randf() < 0.18
	var r = 22.0 if heavy else 12.0
	var health = (4 if heavy else 1) + tier
	enemies.append({"p": Vector2(rng.randf_range(25,455), -30), "hp":health, "r":r, "v":rng.randf_range(95,150) + tier * 11, "heavy":heavy, "phase":rng.randf_range(0,TAU)})

func shoot(p: Vector2, direction: Vector2, amount: int) -> void:
	if bullets.size() < LIMIT_BULLETS:
		bullets.append({"p":p, "prev":p, "v":direction * 690.0, "damage":amount})

func fire() -> void:
	sound("shot")
	shoot(player - Vector2(0,18), Vector2.UP, damage + 1)
	for i in range(chain):
		shoot(player, Vector2.UP.rotated((i + 1) * 0.14 * (1 if i % 2 == 0 else -1)), damage)
	for i in range(drones):
		var pos = drone_position(i)
		var aim = Vector2.UP
		var distance = INF
		for e in enemies:
			if e.p.y > pos.y + 35:
				continue
			var d = pos.distance_squared_to(e.p)
			if d < distance:
				distance = d
				aim = pos.direction_to(e.p)
		shoot(pos, aim, damage)

func burst(pos: Vector2, color: Color, count: int) -> void:
	if count >= 12:
		visuals.pulse(pos,color,35.0 if count < 15 else 52.0)
	for i in range(count):
		if particles.size() >= LIMIT_PARTICLES:
			break
		particles.append({"p":pos, "v":Vector2.from_angle(rng.randf_range(0,TAU)) * rng.randf_range(40,240), "life":rng.randf_range(0.18,0.65), "c":color})

func tick(dt: float) -> void:
	elapsed += dt
	invuln = maxf(0, invuln - dt)
	shake = maxf(0, shake - dt * 30)
	flash = maxf(0, flash - dt)
	var keyboard = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if keyboard.length_squared() > 0:
		target = clamp_position(player + keyboard * speed * dt)
	player = player.move_toward(target, speed * dt)
	spawn_timer -= dt
	if spawn_timer <= 0:
		spawn_enemy()
		spawn_timer += maxf(0.20, 0.86 - elapsed * 0.005)
	fire_timer -= dt
	if fire_timer <= 0:
		fire()
		fire_timer += interval
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		e.p += Vector2(sin(elapsed * 2 + e.phase) * 48, e.v) * dt
		if e.p.y > SIZE.y + 35:
			enemies.remove_at(i)
		elif e.p.distance_to(player) < e.r + 15:
			enemies.remove_at(i)
			burst(e.p, RED, 12)
			if invuln <= 0:
				hp -= 1
				sound("hurt")
				invuln = 0.8
				shake = 7
				if hp <= 0:
					finish_run()
					return
	for i in range(bullets.size()-1,-1,-1):
		var b = bullets[i]
		b.prev = b.p
		b.p += b.v * dt
		var hit = false
		for j in range(enemies.size()-1,-1,-1):
			var e = enemies[j]
			var nearest = Geometry2D.get_closest_point_to_segment(e.p,b.prev,b.p)
			if nearest.distance_to(e.p) <= e.r + 3:
				e.hp -= b.damage
				hit = true
				sound("hit")
				burst(b.p, CYAN, 3)
				if e.hp <= 0:
					kills += 1
					sound("explosion")
					earned += 1
					pickups.append({"p":e.p,"value":2 if e.heavy else 1})
					burst(e.p, GOLD if e.heavy else PURPLE, 15)
					enemies.remove_at(j)
				break
		if hit or b.p.y < -40 or b.p.y > SIZE.y + 40 or b.p.x < -40 or b.p.x > SIZE.x + 40:
			bullets.remove_at(i)
	for i in range(pickups.size()-1,-1,-1):
		var item = pickups[i]
		item.p += Vector2(0,70) * dt
		if player.distance_to(item.p) < magnet:
			item.p = item.p.move_toward(player, 420 * dt)
		if player.distance_to(item.p) < 24:
			xp += item.value
			sound("pickup")
			pickups.remove_at(i)
			burst(player, GOLD, 4)
		elif item.p.y > SIZE.y + 30:
			pickups.remove_at(i)
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p.p += p.v * dt
		p.life -= dt
		if p.life <= 0:
			particles.remove_at(i)
	if xp >= threshold():
		offer_perks()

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

func _draw() -> void:
	visuals.background(self, player if state != "menu" else SIZE*0.5)
	if state != "menu":
		var jolt = Vector2(sin(world_time*85),cos(world_time*103))*shake if state == "run" else Vector2.ZERO
		draw_set_transform(jolt)
		visuals.underlay(self)
		for item in pickups:
			visuals.glow(self,item.p,15,Color(GOLD,0.6))
			var d = 5.0 + sin(world_time*7+item.p.x)*1.2
			draw_colored_polygon(PackedVector2Array([item.p+Vector2(0,-d),item.p+Vector2(d,0),item.p+Vector2(0,d),item.p+Vector2(-d,0)]),GOLD)
			draw_circle(item.p,1.7,Color.WHITE)
		for p in particles:
			var opacity = clampf(p.life*2.5,0,1)
			draw_line(p.p,p.p-p.v*0.035,Color(p.c,opacity*0.6),2.0,true)
			draw_circle(p.p,1.8,Color(p.c,opacity))
		for e in enemies:
			var enemy_id = "enemy_heavy" if e.heavy else "enemy_light"
			if not draw_sprite(enemy_id, e.p, 62.0 if e.heavy else 34.0):
				draw_circle(e.p,e.r+6,Color(RED,0.12))
				draw_circle(e.p,e.r,Color("#6b244f"))
				draw_arc(e.p,e.r,0,TAU,20,RED,2,true)
				draw_circle(e.p,5,GOLD if e.heavy else RED)
		for b in bullets:
			var tail = b.p-b.v.normalized()*20
			draw_line(b.p,tail,Color(CYAN,0.14),9,true)
			draw_line(b.p,tail,CYAN,3,true)
			draw_line(b.p,b.p-b.v.normalized()*10,Color("#e7fffb"),1.4,true)
		for i in range(drones):
			var pos = drone_position(i)
			draw_line(pos+Vector2(0,8),pos+Vector2(0,19),Color(CYAN,0.25),3)
			ship(pos,7,PURPLE if i%3==0 else CYAN)
		visuals.glow(self,player+Vector2(0,17),30,Color(CYAN,0.32))
		if invuln <= 0 or int(world_time*14)%2 == 0:
			ship(player,20,CYAN)
		if invuln > 0:
			draw_arc(player,29,0,TAU,36,Color(CYAN,0.48),2,true)
		if flash > 0:
			visuals.glow(self,player,80*(1-flash),Color(CYAN,flash*0.6))
		visuals.overlay(self)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(0,0,SIZE.x,98),Color(0.02,0.05,0.09,0.94))
		text_at("Ур. %d   Рой %d   %ds" % [level,drones,int(elapsed)],Vector2(16,32),21)
		text_at("Корпус %d/%d   Уничтожено %d" % [hp,max_hp,kills],Vector2(16,60),17)
		draw_rect(Rect2(16,76,448,7),Color("#20374c"))
		draw_rect(Rect2(16,76,448*clampf(float(xp)/threshold(),0,1),7),GOLD)
		draw_rect(Rect2(418,14,52,55),Color("#223d55"))
		text_at("II",Vector2(436,49),24)
	if state == "run":
		return
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(0.015,0.03,0.07,0.43 if state == "menu" else 0.83))
	match state:
		"menu":
			visuals.glow(self,Vector2(240,136),105,Color(CYAN,0.22))
			draw_sprite("player", Vector2(240, 136+sin(world_time*1.5)*5), 170.0)
			centered("СВЕТОРОЙ",260,48,CYAN)
			centered("L U M E S W A R M",298,19,PURPLE)
			centered("Из искры рождается рой",375,24)
			centered("Перетаскивай ядро — огонь автоматический",435,17)
			centered("0.1.0 • TEST FLIGHT",810,15,Color("#85a6b8"))
			centered("Рекорд: %d с   Кристаллы: %d" % [best,bank],490,20,GOLD)
			button_box(Rect2(48,560,384,76),"В ПОЛЁТ")
		"over":
			centered("СИГНАЛ ПОТЕРЯН",300,35,RED)
			centered("Время: %d с   Уровень: %d" % [int(elapsed),level],380,23)
			centered("Уничтожено: %d   Кристаллы: +%d" % [kills,earned],425,22,GOLD)
			button_box(Rect2(48,560,384,76),"ЕЩЁ РАЗ")
		"paused":
			centered("ПАУЗА",350,42,CYAN)
			button_box(Rect2(48,440,384,76),"ПРОДОЛЖИТЬ")
		"perk":
			centered("ЭВОЛЮЦИЯ",240,40,GOLD)
			centered("Выбери усиление",280,21)
			for i in range(choices.size()):
				var rect = Rect2(38,310+i*105,404,88)
				draw_rect(rect,Color("#143345"))
				draw_rect(rect,PURPLE,false,1.5)
				text_at(choices[i].title,rect.position+Vector2(18,33),24,CYAN)
				text_at(choices[i].desc,rect.position+Vector2(18,62),17)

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
	assert(drones == 5 and level >= 2)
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
	assert(music.select_combat(10, 5, 5, 3, 0) == "gameplay")
	assert(music.select_combat(30, 5, 5, 10, 0) == "power")
	assert(music.select_combat(30, 1, 5, 10, 0) == "pressure")
	assert(music.select_combat(30, 5, 5, 3, 15) == "pressure")
	print("SMOKE PASS: movement, simulation, bullet hit, pickup, perks, pause, death and restart")
	get_tree().quit()
