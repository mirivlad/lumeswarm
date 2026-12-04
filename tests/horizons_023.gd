extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.spawn_kind("gunner",Vector2(120,250))
	g.spawn_kind("heavy",Vector2(360,270))
	g.enemy_shot(Vector2(100,300),Vector2.DOWN)
	var existing=g.enemies.duplicate()
	var shot=g.hostile[0]
	g.director.sector_kills=g.director.quota
	g.director.tick(g,0.016)
	assert(g.director.boss_active)
	assert(g.enemies.size()==3 and g.enemies[0]==existing[0] and g.enemies[1]==existing[1])
	assert(g.hostile.size()==1 and g.hostile[0]==shot)
	g.director.tick(g,1.0)
	assert(g.enemies.size()==3)
	g.xp=g.threshold()
	g.apply_perk("drones")
	g.pickups.append({"p":Vector2(110,220),"value":3})
	var rank0=g.rank("drones")
	var hp0=g.hp
	g.kill_enemy(2)
	assert(g.director.transition>0 and g.director.sector==0 and g.enemies.size()==2)
	var elapsed0=g.elapsed
	for i in range(150): g.tick(1.0/60)
	assert(g.director.sector==0 and g.smoke_clouds.size()>0)
	assert(g.enemies.is_empty())
	for i in range(120): g.tick(1.0/60)
	assert(g.director.sector==1 and g.director.transition>0)
	while g.director.transition>0: g.tick(1.0/60)
	assert(g.director.transition<=0 and g.player.distance_to(Vector2(240,650))<2)
	assert(g.rank("drones")==rank0 and g.drones==4)
	assert(g.hp>=hp0 and g.elapsed==elapsed0)
	assert(g.xp>=3)
	assert(g.hostile.is_empty())
	# Elite blue shield absorbs 3 points; swift gains speed; violet gunner fires additional bullets.
	g.start_run()
	g.spawn_kind("gunner",Vector2(240,250),"shielded")
	var e=g.enemies[0]
	var hp=e.hp
	g.damage_enemy(e,2)
	assert(e.hp==hp and e.barrier==1)
	g.damage_enemy(e,3)
	assert(e.hp==hp-2 and e.barrier==0)
	g.enemies.clear()
	g.spawn_kind("scout",Vector2(150,240),"swift")
	e=g.enemies[0]
	var y0=e.p.y
	g.update_enemy(e,0.1)
	assert(e.p.y-y0>e.v*0.12)
	g.enemies.clear()
	g.spawn_kind("gunner",Vector2(240,250),"burst")
	e=g.enemies[0]
	e.fire=0.0
	g.update_enemy(e,0.016)
	assert(g.hostile.size()==3)
	# Exercise every biome, including wrapping back to first.
	g.start_run()
	for sector in range(21):
		g.director.sector_kills=g.director.quota
		g.director.tick(g,0.01)
		assert(g.enemies.back().variant==sector%20)
		g.kill_enemy(g.enemies.size()-1)
		while g.director.transition>0: g.tick(1.0/60)
		assert(g.director.biome()==(sector+1)%20)
		if g.state=="perk": g.apply_perk(g.choices[0].id)
		g.state="run"
	print("HORIZONS PASS: retained enemies and shots, timed transition, perk retention, elite traits, twenty biomes and wrap")
	for player_ in g.music.players:
		player_.stop()
		player_.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
