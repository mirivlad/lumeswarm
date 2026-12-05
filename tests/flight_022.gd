extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.spawn_timer=100
	g.fire_timer=100
	# No ordinary enemy may linger at the bottom or fire from behind.
	for kind in ["scout","gunner","rammer","interceptor","heavy","carrier","sniper"]:
		g.enemies.clear()
		g.hostile.clear()
		g.spawn_kind(kind,Vector2(240,720))
		var e=g.enemies[0]
		e.p=Vector2(240,720)
		e.fire=0.0
		e.age=5.0
		for i in range(120):
			g.update_enemy(e,1.0/60)
		assert(e.retreat and e.p.y>924,kind)
		assert(g.hostile.is_empty(),kind)
	# Test actual removal, not just movement.
	g.enemies.clear()
	g.spawn_kind("heavy",Vector2(220,780))
	g.enemies[0].age=6.0
	for i in range(180): g.tick(1.0/60)
	assert(g.enemies.is_empty())
	# Drones really fire backwards at an enemy behind the player.
	g.start_run()
	g.player=Vector2(240,450)
	g.target=g.player
	g.spawn_kind("heavy",Vector2(240,680))
	g.bullets.clear()
	g.fire_drones()
	assert(g.bullets.size()==3)
	for b in g.bullets: assert(b.v.y>0)
	# Sniper finishes already announced beam if the player approaches.
	g.enemies.clear()
	g.spawn_kind("sniper",Vector2(240,260))
	var sniper=g.enemies[0]
	sniper.fire=0.0
	g.update_enemy(sniper,0.02)
	assert(sniper.warning>0)
	g.player=Vector2(300,300)
	g.update_enemy(sniper,1.5)
	assert(sniper.warning<=0 and sniper.volleys==1)
	# Runs without invulnerability or inflated health. Reproducible pilot, not a balance oracle.
	var results=[]
	for seed_ in [23,73,132,932,1741]:
		g.rng.seed=seed_
		g.start_run()
		var max_enemies=0
		var max_shots=0
		var first_level=-1.0
		for i in range(60*100):
			if g.state=="over": break
			if g.state=="perk":
				if first_level<0: first_level=g.elapsed
				var choice=g.choices[0].id
				for c in g.choices:
					if c.id in ["drone_power","drones","missiles","lightning","damage","drone_rate","aegis"]:
						choice=c.id
						break
				g.apply_perk(choice)
			if g.state=="run":
				g.target=Vector2(240+sin(i*0.011)*155,650+cos(i*0.008)*35)
				g.tick(1.0/60)
			if g.director.sector==0:
				max_enemies=maxi(max_enemies,g.enemies.size())
				max_shots=maxi(max_shots,g.hostile.size())
				assert(max_enemies<=14)
				assert(max_shots<=32)
		results.append([seed_,int(g.elapsed),g.level,g.director.bosses,g.hp,max_enemies,max_shots,snappedf(first_level,0.1)])
	print("FLIGHT PASS: exit routes, rear aim, sniper warning; runs [seed, seconds, level, bosses, hp, enemies, shots, first perk]=",results)
	for player in g.music.players:
		player.stop()
		player.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
