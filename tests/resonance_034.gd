extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	var times={}
	for i in range(100):
		g.start_run()
		assert(g.director.boss_at>=120 and g.director.boss_at<=180)
		times[int(g.director.boss_at)]=true
	assert(times.size()>30)
	g.director.sector_kills=10000
	g.director.clock=g.director.boss_at-0.1
	g.director.tick(g,0.05)
	assert(not g.director.boss_active)
	g.enemies.clear()
	g.spawn_kind("gunner",Vector2(120,250))
	g.director.tick(g,0.06)
	assert(g.director.boss_active and g.enemies.size()==2)
	var e=g.enemies.back()
	var old_hp=int(ceil(g.ENEMY_DATA["boss"][0]*1.30))
	assert(e.maxhp==roundi(roundi(ceili(old_hp*1.5)*1.15)*2*0.8))
	var snapshot=g.run_store.capture(g)
	assert(snapshot.director.boss_at==g.director.boss_at)
	var old=snapshot.duplicate(true)
	old.director.erase("boss_at")
	assert(g.run_store.valid(old))
	var rng_state=g.rng.state
	assert(g.run_store.restore(g,old))
	assert(g.director.boss_at>=120 and g.director.boss_at<=180 and g.rng.state==rng_state)
	var migrated=g.director.boss_at
	assert(g.run_store.restore(g,old) and g.director.boss_at==migrated)
	assert(g.run_store.restore(g,snapshot))
	assert(g.director.boss_at==snapshot.director.boss_at)
	assert(g.audio.boss_voices.size()==4 and g.audio.voices.size()==12)
	for id in ["boss_impact","boss_volley","boss_charge","boss_beam","boss_support","boss_gravity"]:
		g.audio.play_sound(id)
		assert(g.audio.last.has(id),id)
		assert(g.audio.boss_voices.any(func(v):return v.stream==g.audio.DEFINITIONS[id][0]),id)
	assert(g.audio.voices.all(func(v):return v.stream==null))
	assert(g.music.TRACKS.size()==14)
	print("RESONANCE PASS: random 120–180s timer, preserved enemies, 1.5x hull, compatible old snapshot, six priority boss cues and soundtrack slots")
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
