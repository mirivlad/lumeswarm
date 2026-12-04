extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke = true
	g.rng.seed = 932
	g.start_run()
	g.spawn_timer = 100
	g.fire_timer = 100
	g.player = Vector2(240,650)
	g.target = g.player
	# All enemies spawn and update; firing enemies actually emit distinct projectiles.
	for kind in ["scout","gunner","rammer","interceptor","heavy","carrier","sniper","boss"]:
		g.enemies.clear()
		g.hostile.clear()
		g.spawn_kind(kind,Vector2(240,220))
		var e = g.enemies[0]
		e.p = Vector2(240,220)
		e.fire = 0.0
		g.update_enemy(e,0.016)
		if kind in ["gunner","interceptor","heavy","carrier","boss"]:
			assert(g.hostile.size()>0,kind)
		if kind=="carrier": assert(g.enemies.size()==3)
		if kind=="sniper":
			assert(e.warning>0)
			g.player = Vector2(80,650)
			var hp0 = g.hp
			g.update_enemy(e,1.0)
			assert(g.hp==hp0)
			g.player = Vector2(240,650)
	# Projectile collision and feedback.
	g.enemies.clear()
	g.hostile.clear()
	g.enemy_shot(g.player-Vector2(0,20),Vector2.DOWN,250)
	g.tick(0.05)
	assert(g.hp==4 and g.damage_flash>0 and g.shake>0)
	assert(g.invuln>0)
	g.hurt_player()
	assert(g.hp==4)
	g.invuln = 0
	g.aegis = 1
	g.ranks["aegis"] = 1
	g.shield_charge = 0
	g.hurt_player()
	assert(g.hp==4 and g.shield_charge>0)
	# Test each new perk and actual weapon effects.
	for id in ["missiles","lightning","piercing","aegis","repair"]:
		g.xp = g.threshold()
		g.apply_perk(id)
	assert(g.missiles==1 and g.lightning==1 and g.piercing==1 and g.aegis==2 and g.repair==1)
	g.spawn_kind("heavy",g.player-Vector2(0,130))
	var target = g.enemies[0]
	var hp0 = target.hp
	g.missile_clock = 0
	g.lightning_clock = 0
	g.repair_clock = 20
	g.special_weapons(0.016)
	assert(g.hp==g.max_hp)
	assert(target.hp<hp0)
	assert(g.bullets.any(func(b): return b.kind=="missile"))
	# Wave schedule, boss gating, all three biomes and wrap.
	g.start_run()
	g.fire_timer = 100
	for sector in range(5):
		g.director.clock = 10
		g.director.tick(g,0.01)
		assert(g.director.phase==1)
		g.director.clock = 21
		g.director.tick(g,0.01)
		assert(g.director.phase==2)
		g.director.sector_kills = g.director.quota
		g.director.tick(g,0.01)
		assert(g.director.boss_active and g.enemies.back().kind=="boss")
		g.kill_enemy(g.enemies.size()-1)
		assert(not g.director.boss_active and g.director.sector==sector)
		assert(g.director.transition>0)
		while g.director.transition>0: g.tick(1.0/60)
		assert(g.director.sector==sector+1 and g.director.biome()==(sector+1)%20)
		assert(g.director.transition<=0)
		g.state="run"
		g.enemies.clear()
	assert(g.director.bosses==5)
	# Simulate extended real director + firing + enemies, with an invulnerable test pilot.
	g.start_run()
	g.max_hp = 9999
	g.hp = 9999
	var seen = {}
	var boss_count = 0
	for i in range(60*240):
		if g.state=="perk":
			g.apply_perk(g.choices[0].id)
		if g.state=="run":
			g.target = Vector2(240+sin(i*0.012)*170,660+cos(i*0.007)*55)
			g.tick(1.0/60)
		for e in g.enemies:
			seen[e.kind]=true
		assert(g.enemies.size()<=g.LIMIT_ENEMIES)
		assert(g.bullets.size()<=g.LIMIT_BULLETS)
		assert(g.hostile.size()<=g.LIMIT_HOSTILE)
		assert(g.particles.size()<=g.LIMIT_PARTICLES)
		boss_count = g.director.bosses
	assert(seen.has("boss") and seen.size()>=6)
	print("COMBAT PASS: attacks, dodge, damage feedback, shields, weapons, all biome transitions, 240s simulation; types=",seen.keys()," bosses=",boss_count)
	for player in g.music.players:
		player.stop()
		player.stream = null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
