extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	g.start_run()
	var store=g.run_store
	store.path="user://test-endurance-033.save"
	store.clear()
	g.rng.seed=1234
	var last=0
	var dips=0
	for i in range(120):
		var q=g.director.next_quota(i,g.rng)
		if i<8: assert(q==22+2*i)
		if q<last: dips+=1
		last=q
	assert(last>240 and dips>0)
	g.director.phase=3
	var prev=0
	for i in [0,4,10,19,29,60]:
		g.director.sector=i
		assert(g.director.enemy_budget()>prev)
		prev=g.director.enemy_budget()
	for sector in [18,19,29,49]:
		for stage in range(3):
			g.start_run()
			g.director.sector=sector
			g.director.phase=5
			g.director.boss_active=true
			g.spawn_kind("boss",Vector2(240,232))
			var e=g.enemies[0]
			e.stage=stage
			var modes=g.boss_mechanics.combo_modes(e,sector)
			assert(modes.size()==(1 if sector<19 else (2 if sector<29 else 3)))
			for m in modes: assert(modes.count(m)==1)
			g.boss_mechanics.attack(g,e)
			assert(e.combo==modes)
			assert(e.attacks==0 and e.attack_pending>0)
			g.invuln=1000
			for step in range(180):
				g.boss_mechanics.advance(g,1.0/60)
				g.update_enemy(e,1.0/60)
			assert(e.attacks>=1)
			assert(g.hostile.size()>0 or not g.boss_mechanics.hazards.is_empty() or e.warning>0 or not g.beams.is_empty() or e.attacks>=1)
	# Save during a boss, including active attack and exact RNG state.
	g.start_run()
	g.director.sector=29
	g.director.quota=81
	g.director.sector_kills=81
	g.director.phase=5
	g.director.boss_active=true
	g.elapsed=1400.5
	g.hp=3
	g.xp=g.threshold()
	g.apply_perk("drones")
	g.spawn_kind("boss",Vector2(240,232))
	g.enemies[0].stage=1
	g.enemies[0].hp=120
	g.boss_mechanics.add("mine",Vector2(100,300),60,0.7,0.5)
	g.enemy_shot(Vector2(50,280),Vector2.DOWN)
	g.shoot(Vector2(100,600),Vector2.UP,2)
	g.pickups.append({"p":Vector2(280,300),"value":3})
	g.xp=g.threshold()
	g.offer_perks()
	var expected=store.capture(g)
	assert(store.write(expected)==OK)
	var snapshot=store.load_snapshot()
	assert(snapshot==expected)
	var g2=load("res://scenes/game.tscn").instantiate()
	root.add_child(g2)
	g2.smoke=true
	g2.set_process(false)
	g2.saved_run=snapshot
	g2.handle_tap(g2.MENU_CONTINUE.get_center())
	assert(g2.state=="perk")
	assert(store.capture(g2)==expected)
	assert(g2.rng.randi()==g.rng.randi())
	# Menu confirmation preserves the saved run unless explicitly replaced.
	g2.state="menu"
	g2.handle_tap(g2.MENU_NEW.get_center())
	assert(g2.state=="confirm_new")
	g2.handle_tap(g2.CONFIRM_BACK.get_center())
	assert(g2.state=="menu" and not g2.saved_run.is_empty())
	g2.continue_run()
	g2.apply_perk(g2.choices[0].id)
	assert(g2.state=="run")
	# Save again, damage primary and recover previous snapshot.
	var newer=store.capture(g2)
	assert(store.write(newer)==OK)
	assert(store.load_snapshot()==newer)
	var f=FileAccess.open(store.path,FileAccess.WRITE)
	f.store_string("incomplete")
	f.close()
	assert(store.load_snapshot()==expected)
	# Transition state is preserved too.
	g2.kill_enemy(0)
	assert(g2.director.transition>0)
	for i in range(150): g2.tick(1.0/60)
	var portal=store.capture(g2)
	assert(store.write(portal)==OK)
	assert(store.restore(g,store.load_snapshot()))
	assert(store.capture(g)==portal)
	while g.director.transition>0: g.tick(1.0/60)
	assert(g.director.sector==30)
	store.clear()
	assert(store.load_snapshot().is_empty())
	for node in [g,g2]:
		for voice in node.music.players:
			voice.stop()
			voice.stream=null
		node.music.streams.clear()
		node.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("ENDURANCE PASS: rising quota and waves, 1/2/3 actual attack combos, snapshot roundtrip incl RNG, perk, boss, portal, corrupted primary recovery, menu")
	quit()
