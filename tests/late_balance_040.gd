extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func buy(g,id: String) -> void:
	g.xp=g.threshold()
	g.apply_perk(id)

func build(g,target_level: int) -> void:
	g.start_run()
	for spec in g.PERK_RULES.DATA:
		for i in range(spec[3]):
			buy(g,spec[0])
	for spec in g.PERK_RULES.EVOLUTION:
		if spec[3]>0:
			for i in range(spec[3]):
				if g.level>=target_level: return
				buy(g,spec[0])
	var masters=g.PERK_RULES.EVOLUTION.filter(func(s):return s[3]==0)
	while g.level<target_level:
		buy(g,masters[g.level%masters.size()][0])

func step(g,i: int) -> void:
	if g.state=="perk":
		g.apply_perk(g.choices[0].id)
	if g.state=="run":
		g.target=Vector2(240+sin(i*0.013)*155,650+cos(i*0.008)*80)
		g.tick(1.0/60)
	assert(g.enemies.size()<=g.LIMIT_ENEMIES)
	assert(g.bullets.size()<=g.LIMIT_BULLETS)
	assert(g.hostile.size()<=g.LIMIT_HOSTILE)

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	var result=[]
	for fixture in [[20,97],[40,150],[80,300]]:
		g.rng.seed=1234+fixture[0]
		build(g,fixture[1])
		g.director.sector=fixture[0]-1
		g.director.boss_at=150
		# Approximate an existing run, awarding its earlier relics.
		for i in range(g.director.sector):
			g.EVOLUTION.award(g,i%20)
			if i%20==6: g.max_hp+=2
		g.hp=g.max_hp
		for i in range(60*60):
			if g.state=="over": break
			step(g,i)
		var wave_kills=g.kills
		var wave_hp=g.hp
		var boss_hp=0
		var boss_seconds=0.0
		var defeated=false
		if g.state!="over":
			g.director.clock=g.director.boss_at
			for i in range(60*150):
				step(g,i+3600)
				if g.director.boss_active and boss_hp==0:
					for e in g.enemies:
						if e.kind=="boss": boss_hp=e.maxhp
				boss_seconds+=1.0/60
				if g.director.transition>0:
					defeated=true
					break
				if g.state=="over": break
		assert(wave_kills>0)
		result.append([fixture[0],fixture[1],wave_kills,wave_hp,boss_hp,snappedf(boss_seconds,0.1),defeated,g.hp])
	print("LATE BALANCE PASS: synthetic builds, no combat invulnerability cheats, 60s waves + up to 150s boss; [sector, initial level, wave kills, wave HP, boss max HP, boss seconds, defeated, remaining HP]=",result)
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
