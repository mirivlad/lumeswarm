extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func snap(g, name: String) -> void:
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm032-"+name+".png")
func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.set_process(false)
	g.director.boss_active=true
	g.spawn_kind("boss",Vector2(240,250))
	for kind in ["mine","gravity","wall","dash","sweep"]:
		g.boss_mechanics.reset()
		g.visuals.impact.reset()
		g.boss_mechanics.add(kind,Vector2(240,450),70,1.0,0.5)
		await snap(g,kind+"-warning")
		g.boss_mechanics.advance(g,1.01)
		g.visuals.advance(0.08,g.player,true)
		await snap(g,kind+"-strike")
		g.boss_mechanics.advance(g,0.6)
		g.visuals.advance(0.30,g.player,true)
		await snap(g,kind+"-residual")
	g.boss_mechanics.reset()
	g.visuals.impact.reset()
	g.enemies.clear()
	g.director.boss_active=false
	g.spawn_kind("heavy",Vector2(120,500))
	g.spawn_kind("heavy",Vector2(280,420))
	g.player=Vector2(200,640)
	g.lightning=2
	g.special_weapons(0.016)
	await snap(g,"lightning")
	g.visuals.impact.add("explosion",Vector2(340,280),70,Color("#ffb06a"),0.8)
	g.visuals.advance(0.20,g.player,true)
	await snap(g,"explosion")
	assert(g.beams.size()==2)
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("VISUAL IMPACT PASS: 17 frames of warning, strike, residual, electric chain and explosion")
	quit()
