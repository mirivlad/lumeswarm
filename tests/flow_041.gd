extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	var m=g.music
	m.set_process(false)
	m.rng.seed=1234
	m.begin_run()
	var first=m.current
	assert(first in m.COMBAT and m.combat_queue.size()==7)
	assert(not m.get_track(first).loop)
	await create_timer(2.0).timeout
	var length=m.get_track(first).get_length()
	# Mid-track changes in game state do not trigger playlist changes.
	m.advance_if_due(length*0.5,true)
	assert(m.current==first)
	var old=m.active
	m.advance_if_due(length-1.6,true)
	assert(m.current!=first and m.active!=old)
	assert(m.players[old].playing and m.players[m.active].playing)
	await create_timer(0.8).timeout
	assert(m.players[old].volume_db>-15 and m.players[m.active].volume_db>-15)
	m.set_run_paused(true)
	var vol=m.players[m.active].volume_db
	await create_timer(0.3).timeout
	assert(is_equal_approx(m.players[m.active].volume_db,vol))
	m.set_run_paused(false)
	await create_timer(1.0).timeout
	assert(not m.players[old].playing)
	# Real playback seeks, then a boss interruption and resume.
	var combat=m.current
	m.players[m.active].seek(25.0)
	await create_timer(0.2).timeout
	var pos=m.position()
	assert(pos>24.0 and pos<27.0)
	m.begin_boss()
	assert(m.current in m.BOSS and m.suspended_combat==combat)
	assert(absf(m.suspended_position-pos)<0.5)
	var saved=m.snapshot()
	assert(saved.suspended_combat==combat)
	m.end_boss()
	assert(m.current==combat and m.mode=="combat")
	await create_timer(0.2).timeout
	assert(m.position()>=pos-0.5)
	m.restore_playlist(saved,true)
	assert(m.mode=="boss" and m.current==saved.current and m.suspended_combat==combat)
	assert(m.combat_queue==saved.combat_queue and m.boss_queue==saved.boss_queue)
	m.end_boss()
	assert(m.current==combat)
	await create_timer(0.2).timeout
	assert(m.position()>=pos-0.5)
	# Verify natural end via actual stream position, including overlap.
	await create_timer(1.8).timeout
	m.set_process(true)
	m.players[m.active].seek(m.get_track(combat).get_length()-1.0)
	await create_timer(0.3).timeout
	assert(m.current!=combat)
	m.set_process(false)
	g.start_run()
	for sector in [0,19,79]:
		g.director.sector=sector
		g.director.phase=3
		for kind in g.ENEMY_DATA:
			g.enemies.clear()
			g.spawn_kind(kind,Vector2(240,250))
			var e=g.enemies[0]
			var spec=g.ENEMY_DATA[kind]
			var previous=ceili(spec[0]*g.EVOLUTION.enemy_scale(sector,3))
			if kind=="boss":
				previous+=mini(sector,5)*45+maxi(0,sector-5)*18
				previous=ceili(previous*1.5*(1.0+maxf(0,sector-9)*0.025))
			assert(e.maxhp==maxi(1,roundi(roundi(roundi(previous*1.15)*g.RESISTANCE[kind])*0.8)),kind)
			assert(is_equal_approx(e.v,(spec[2]+minf(35,sector*5))*1.15),kind)
			assert(e.pace==1.15)
	print("FLOW PASS: shuffled soundtrack, equal-power overlap, paused fade, boss suspend/resume, playlist restore, natural end seek, enemy hull and speed +15%")
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
