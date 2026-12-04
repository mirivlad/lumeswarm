extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func buy(g,id: String) -> void:
	var old=g.level
	g.xp=g.threshold()
	g.apply_perk(id)
	assert(g.level==old+1,id)

func max_old(g) -> void:
	for spec in g.PERK_RULES.DATA:
		for i in range(spec[3]-g.rank(spec[0])): buy(g,spec[0])

func max_new(g) -> void:
	for spec in g.PERK_RULES.EVOLUTION:
		if spec[3]>0:
			for i in range(spec[3]-g.rank(spec[0])): buy(g,spec[0])

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	g.start_run()
	assert(g.PERK_RULES.ALL.size()==48)
	assert(g.PERK_RULES.EVOLUTION.filter(func(s):return s[3]==0).size()==8)
	assert(g.PERK_RULES.EVOLUTION.filter(func(s):return s[2]==3).size()==6)
	assert(not g.perk_rules.eligible(g,g.PERK_RULES.EVOLUTION[0]))
	max_old(g)
	assert(g.level==97)
	var legacy=g.run_store.capture(g)
	assert(g.run_store.restore(g,legacy))
	g.xp=g.threshold()
	g.offer_perks()
	assert(g.state=="perk" and g.choices.size()==3)
	g.apply_perk(g.choices[0].id)
	assert(g.level==98)
	max_new(g)
	for spec in g.PERK_RULES.EVOLUTION:
		assert(g.preview(spec[0])[0]!="",spec[0])
		if spec[3]>0: assert(g.rank(spec[0])==spec[3],spec[0])
	var old_damage=g.core_damage()
	var masters=g.PERK_RULES.EVOLUTION.filter(func(s):return s[3]==0)
	while g.level<600:
		var spec=masters[g.level%masters.size()]
		buy(g,spec[0])
		assert(g.perk_rules.offer(g,g.rng).size()==3)
	assert(g.core_damage()>old_damage and g.drones==14 and g.missiles==4)
	var saved=g.run_store.capture(g)
	assert(g.run_store.valid(saved))
	assert(g.run_store.restore(g,saved))
	assert(g.run_store.capture(g)==saved)
	# Scale by sector and phase, independent of actual build.
	var hp_samples=[]
	for sector in [0,9,19,29,49,99,199]:
		g.director.sector=sector
		g.director.phase=3
		g.enemies.clear()
		g.spawn_kind("heavy",Vector2(240,350))
		var ordinary=g.enemies[0].hp
		g.director.phase=5
		g.spawn_kind("boss",Vector2(240,250))
		hp_samples.append([sector+1,ordinary,g.enemies[1].hp])
	for i in range(1,hp_samples.size()):
		assert(hp_samples[i][1]>hp_samples[i-1][1] and hp_samples[i][2]>hp_samples[i-1][2])
	g.start_run()
	g.director.sector=99
	g.director.phase=3
	g.spawn_kind("heavy",Vector2(240,350))
	assert(g.enemies[0].hp==hp_samples[5][1])
	# Real rail hits multiple ships. Missile blast and arcs hit adjacent targets.
	g.start_run()
	g.director.sector=30
	g.player=Vector2(240,650)
	g.ranks={"rail":4,"rail_power":2,"rail_evolution":1,"missiles":3,"lightning":2,"blast":2,"arc_missile":1,"cryo":3,"ice_burst":1}
	g.lightning=2
	g.spawn_kind("heavy",Vector2(240,500))
	g.spawn_kind("heavy",Vector2(240,390))
	var a=g.enemies[0]
	var b=g.enemies[1]
	var a_hp=a.hp
	var b_hp=b.hp
	g.rail_fire()
	assert(a.hp==a_hp-g.rail_damage() and b.hp==b_hp-g.rail_damage())
	g.enemies.clear()
	g.spawn_kind("heavy",Vector2(240,350))
	g.spawn_kind("heavy",Vector2(275,350))
	a=g.enemies[0]
	b=g.enemies[1]
	b_hp=b.hp
	g.missile_secondary(a,{"damage":20})
	assert(b.hp<b_hp and g.beams.back().kind=="electric")
	a.slow=1.0
	b_hp=b.hp
	g.kill_enemy(0)
	assert(b.hp<b_hp)
	# Real boss kills award each artifact exactly once; ranks are saved.
	g.start_run()
	for i in range(20):
		g.director.sector=i
		g.director.transition=0
		g.director.boss_active=true
		g.enemies.clear()
		g.spawn_kind("boss",Vector2(240,250))
		g.kill_enemy(0)
		assert(g.rank("relic_%d"%i)==1)
		assert(g.EVOLUTION.description(i)!="")
	assert(g.max_hp==7 and g.relic_bonus("repair")==1.0)
	assert(g.relic_bonus("core")>0 and g.relic_bonus("swarm")>0 and g.relic_bonus("rail")>0)
	var relic_save=g.run_store.capture(g)
	assert(g.run_store.restore(g,relic_save))
	assert(g.rank("relic_19")==1)
	# New repair, shield, range and movement modifiers actually feed gameplay.
	g.start_run()
	g.repair=1
	g.hp=1
	g.ranks={"repair_boost":2,"repair_mastery":1,"shield_cycle":2,"orbit":1,"intercept_range":3,"pulse":3,"pulse_range":3,"nova_evolution":1}
	g.repair_clock=20
	g.special_weapons(0.016)
	assert(g.hp==5)
	g.aegis=1
	assert(g.shield_interval()==13)
	assert(g.nova_radius()==250)
	g.enemy_shot(g.player+Vector2(140,0),Vector2.DOWN)
	g.orbit_clock=0
	g.special_weapons(0.016)
	assert(g.hostile.is_empty())
	print("EVOLUTION PASS: 48 perks, 8 endless, 6 legendary, level 600, actual rail/arc/frost effects, 20 relics, save restore; HP [sector, heavy, boss]=",hp_samples)
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
