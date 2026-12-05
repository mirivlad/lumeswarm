extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	var first_shots=[]
	for kind in ["gunner","heavy","carrier","interceptor","sniper"]:
		g.start_run()
		g.spawn_kind(kind,Vector2(240,150))
		var e=g.enemies[0]
		e.p=Vector2(240,150)
		g.player=Vector2(240,650)
		var time=0.0
		while e.volleys==0 and time<3:
			g.update_enemy(e,1.0/60)
			time+=1.0/60
		assert(e.volleys>0 and time<=2.25 ,str([kind,time]))
		first_shots.append([kind,snappedf(time,0.01)])
	g.start_run()
	g.spawn_kind("rammer",Vector2(240,150))
	var ram=g.enemies[0]
	var warned=false
	var charged=false
	var reached=false
	for i in range(360):
		g.update_enemy(ram,1.0/60)
		warned=warned or ram.ram_state==1
		charged=charged or ram.ram_state==2
		if ram.p.distance_to(g.player)<ram.r+8:
			reached=true
			break
	assert(warned and charged and reached and not ram.retreat)
	# A mixed formation actually enters the field.
	g.start_run()
	g.director.sector=1
	g.director.clock=30
	g.director.phase=3
	g.director.spawn_in=0
	g.director.tick(g,0.01)
	assert(g.enemies.size()==4)
	assert(g.enemies[0].kind=="heavy" and g.enemies[1].kind=="gunner" and g.enemies[2].kind=="rammer")
	# Saturating damage cannot bypass complete attack windows.
	var results=[]
	for sector in [0,4,9,19,29]:
		g.start_run()
		g.director.sector=sector
		g.director.boss_active=true
		g.director.phase=5
		g.spawn_kind("boss",Vector2(240,232))
		var e=g.enemies[0]
		g.invuln=1000
		var time=0.0
		var phases=[]
		var prev=0
		while e.hp>0 and time<100:
			g.boss_mechanics.advance(g,1.0/60)
			g.update_enemy(e,1.0/60)
			g.damage_enemy(e,100000000)
			time+=1.0/60
			if e.stage!=prev:
				phases.append(snappedf(time,0.1))
				prev=e.stage
			assert(g.hostile.size()<=g.LIMIT_HOSTILE)
		assert(e.hp==0 and time>=26.9 and time<100 ,str([sector,time]))
		results.append([sector+1,snappedf(time,0.1),phases])
	# Pending attack state survives a save round-trip.
	g.start_run()
	g.director.sector=4
	g.spawn_kind("boss",Vector2(240,232))
	var e=g.enemies[0]
	e.stage=1
	g.boss_mechanics.attack(g,e)
	var snapshot=g.run_store.capture(g)
	assert(e.attack_pending>0 and e.attacks==0)
	assert(g.run_store.restore(g,snapshot))
	assert(g.run_store.capture(g)==snapshot)
	print("RESISTANCE PASS: first volleys ",first_shots,"; ram warning/charge/contact, mixed waves; minimum boss times [sector, seconds, phase changes] ",results)
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
