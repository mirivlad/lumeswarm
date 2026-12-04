extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke = true
	g.rng.seed = 1321
	g.start_run()
	assert(g.PERK_RULES.DATA.size()==24)
	var counts = [0,0,0]
	for i in range(1200):
		var choices = g.perk_rules.offer(g,g.rng)
		assert(choices.size()==3)
		var unique = {}
		for choice in choices:
			assert(not unique.has(choice.id))
			unique[choice.id]=true
			counts[choice.tier]+=1
			assert(g.preview(choice.id).size()==2)
	assert(counts[0]>counts[1] and counts[1]>counts[2] and counts[2]>100)
	for spec in g.PERK_RULES.DATA:
		if spec[4]!="" and g.rank(spec[4])==0:
			g.xp=g.threshold()
			g.apply_perk(spec[4])
		for n in range(spec[3]-g.rank(spec[0])):
			var preview = g.preview(spec[0])
			assert(preview[0]!="")
			g.xp=g.threshold()
			g.apply_perk(spec[0])
		assert(g.rank(spec[0])==spec[3])
		g.apply_perk(spec[0])
		assert(g.rank(spec[0])==spec[3])
	assert(not g.perk_rules.offer(g,g.rng).is_empty())
	g.start_run()
	assert(g.ranks.is_empty())
	# Core damage and rate no longer multiply drone DPS.
	g.xp=g.threshold()
	g.apply_perk("damage")
	g.xp=g.threshold()
	g.apply_perk("fire")
	g.bullets.clear()
	g.fire_drones()
	assert(g.bullets.size()==3)
	for b in g.bullets: assert(b.damage==1)
	g.bullets.clear()
	g.fire()
	assert(g.bullets[0].damage==3)
	# Invisible targets are not damageable; boss health cannot skip attack phases.
	g.enemies.clear()
	g.spawn_kind("gunner",Vector2(240,60))
	var e = g.enemies[0]
	var hp0 = e.hp
	g.damage_enemy(e,100000)
	assert(e.hp==hp0)
	e.p.y=150
	g.damage_enemy(e,1)
	assert(e.hp==hp0-1)
	var patterns=[]
	for v in range(20):
		g.start_run()
		g.director.sector=v
		g.spawn_kind("boss",Vector2(240,-75))
		e=g.enemies[0]
		hp0=e.hp
		g.damage_enemy(e,100000)
		assert(e.hp==hp0)
		e.p=Vector2(240,232)
		for stage in range(3):
			assert(e.stage==stage)
			g.damage_enemy(e,100000)
			assert(e.hp>0 and e.stage==stage)
			for attack in range(2):
				e.fire=0.0
				e.dash_wait=0.0
				e.dash_time=0.0
				g.hostile.clear()
				g.boss_mechanics.reset()
				g.boss_attack(e,0.01)
				if e.warning>0: g.boss_attack(e,1.3)
				assert(e.attacks==attack+1)
				if attack==0:
					g.damage_enemy(e,100000)
					assert(e.hp>0 and e.stage==stage)
			g.damage_enemy(e,100000)
			if stage<2: assert(e.stage==stage+1 and e.hp>0)
			else: assert(e.hp==0)
		patterns.append(g.BIOMES.MODES[v])
	print("BALANCE PASS: 24 perks, caps, prerequisites, independent DPS, offscreen protection, all 60 boss phases; tiers=",counts)
	for player in g.music.players:
		player.stop()
		player.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
