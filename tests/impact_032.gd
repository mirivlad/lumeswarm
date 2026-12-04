extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	g.start_run()
	var fx=g.visuals.impact
	var rng_state=g.rng.state
	var pts=fx.bolt_points(Vector2(50,150),Vector2(350,150),5)
	assert(pts[0]==Vector2(50,150) and pts[-1]==Vector2(350,150))
	assert(pts.size()>4 and absf(pts[3].y-150)>0.1)
	assert(pts!=fx.bolt_points(Vector2(50,150),Vector2(350,150),6))
	assert(g.rng.state==rng_state)
	for kind in ["mine","gravity","wall","dash","sweep"]:
		g.boss_mechanics.reset()
		fx.reset()
		g.player=Vector2(30,780)
		g.target=g.player
		g.invuln=0
		g.boss_mechanics.add(kind,Vector2(240,350),60,1.0,0.5)
		g.boss_mechanics.advance(g,0.7)
		assert(fx.effects.is_empty() and not g.boss_mechanics.hazards[0].activated)
		g.boss_mechanics.advance(g,0.31)
		assert(fx.effects.size()==1 and fx.effects[0].kind==kind)
		assert(g.boss_mechanics.hazards[0].activated)
		g.boss_mechanics.advance(g,0.1)
		assert(fx.effects.size()==1)
		g.boss_mechanics.advance(g,0.6)
		assert(g.boss_mechanics.hazards.is_empty() and fx.effects.size()==1)
		fx.advance(2)
		assert(fx.effects.is_empty())
	# Damage still uses the original hazard bounds and triggers only once.
	g.start_run()
	g.boss_mechanics.add("mine",g.player,60,1.0,0.5)
	g.boss_mechanics.advance(g,0.9)
	assert(g.hp==5)
	g.boss_mechanics.advance(g,0.11)
	assert(g.hp==4)
	g.invuln=0
	g.boss_mechanics.advance(g,0.1)
	assert(g.hp==4)
	# Real chain weapon still uses the same damage and targets, but draws electric arcs.
	g.start_run()
	g.player=Vector2(240,650)
	g.lightning=1
	g.spawn_kind("heavy",Vector2(240,530))
	var e=g.enemies[0]
	var hp0=e.hp
	g.special_weapons(0.016)
	assert(e.hp==hp0-5)
	assert(g.beams.size()==1 and g.beams[0].kind=="electric" and g.beams[0].life==0.62)
	assert(fx.effects.size()==1)
	g.kill_enemy(0)
	assert(fx.effects.back().kind=="explosion")
	for i in range(100): fx.add("impact",Vector2.ZERO,20,Color.WHITE)
	assert(fx.effects.size()==fx.LIMIT)
	g.start_run()
	assert(fx.effects.is_empty())
	print("IMPACT PASS: warning, activation, residual, original damage, electric path and actual chain, bounded effects, restart")
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	quit()
