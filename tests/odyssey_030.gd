extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	assert(g.BIOMES.NAMES.size()==20 and g.BIOMES.BOSSES.size()==20)
	assert(g.visuals.BACKGROUNDS.size()==20)
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	var last=0
	var decreases=0
	var quotas=[]
	for i in range(60):
		var q=g.director.next_quota(i,rng)
		assert(q>=22 and q<=22+i*2+5+int(maxi(0,i-8)/5.0))
		if i<8 and i>0: assert(q==last+2)
		if q<last: decreases+=1
		last=q
		quotas.append(q)
	assert(decreases>0 and quotas[-1]>100)
	# Time alone must not trigger a boss.
	g.director.clock=1000
	g.director.tick(g,0.01)
	assert(not g.director.boss_active)
	g.enemies.clear()
	for i in range(g.director.quota-1):
		g.spawn_kind("scout",Vector2(240,240))
		g.kill_enemy(0)
	assert(g.director.sector_kills==g.director.quota-1)
	g.director.tick(g,0.01)
	assert(not g.director.boss_active)
	g.enemies.clear()
	g.spawn_kind("scout",Vector2(240,240))
	g.spawn_kind("gunner",Vector2(300,240))
	g.kill_enemy(0)
	g.director.tick(g,0.01)
	assert(g.director.boss_active and g.enemies.size()==2)
	assert(g.enemies[0].kind=="gunner" and g.enemies[1].kind=="boss")
	g.kill_enemy(0)
	assert(g.director.sector_kills==g.director.quota)
	g.kill_enemy(0)
	while g.director.transition>0: g.tick(1.0/60)
	assert(g.director.sector==1 and g.director.quota==24 and g.director.sector_kills==0)
	# Hazard mechanics: no damage during warning, actual damage in active phase, safe lanes.
	g.start_run()
	g.boss_mechanics.add("mine",g.player,55,1.0,0.5)
	g.boss_mechanics.advance(g,0.5)
	assert(g.hp==5)
	g.boss_mechanics.advance(g,0.51)
	assert(g.hp==4)
	g.boss_mechanics.reset()
	g.invuln=0
	g.boss_mechanics.add("wall",g.player,60,0.1,0.5)
	g.boss_mechanics.advance(g,0.11)
	assert(g.hp==4)
	g.player.x+=90
	g.boss_mechanics.advance(g,0.1)
	assert(g.hp==3)
	g.boss_mechanics.reset()
	g.invuln=0
	g.player=Vector2(240,650)
	g.target=g.player
	g.boss_mechanics.add("gravity",Vector2(300,650),110,0.0,1.6)
	g.boss_mechanics.advance(g,0.1)
	assert(g.player.x>240)
	g.boss_mechanics.reset()
	# Each distinct phase really invokes a mechanic, not just a differently colored boss.
	var modes={}
	var profiles={}
	for v in range(20):
		g.start_run()
		g.director.sector=v
		g.spawn_kind("boss",Vector2(240,232))
		var e=g.enemies[0]
		profiles[str(g.BIOMES.MODES[v])]=true
		for stage in range(3):
			e.stage=stage
			e.fire=0.0
			e.warning=0.0
			e.dash_wait=0.0
			e.dash_time=0.0
			e.guard=0.0
			g.hostile.clear()
			g.boss_mechanics.reset()
			var m=g.boss_mechanics.mode(e)
			modes[m]=true
			var before=g.enemies.size()
			if m=="repair": e.hp=int(ceil(e.maxhp*[1.0,0.66,0.33][stage]))-20
			var hp0=e.hp
			g.boss_mechanics.perform(g,e,m)
			match m:
				"mine","gravity","wall","sweep","dash": assert(not g.boss_mechanics.hazards.is_empty(),str(m))
				"shield": assert(e.guard>0)
				"repair": assert(e.hp>hp0)
				"summon": assert(g.enemies.size()>before)
				"beam": assert(e.warning>0)
				_: assert(not g.hostile.is_empty(),str(m))
			if m=="dash":
				for i in range(90): g.update_enemy(e,1.0/60)
				assert(e.p.y>300)
				for i in range(60): g.update_enemy(e,1.0/60)
				assert(e.p.y<260)
	assert(modes.size()==13 and profiles.size()==20)
	print("ODYSSEY PASS: 20 biomes, 20 profiles, 60 phases, 13 mechanics, quota variation, no time trigger, retained enemies; quotas=",quotas.slice(0,20))
	for player_ in g.music.players:
		player_.stop()
		player_.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
