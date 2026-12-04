extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func snap(g, name: String) -> void:
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm023-"+name+".png")
func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.set_process(false)
	for i in range(20):
		g.enemies.clear()
		g.director.sector=i
		g.director.boss_active=true
		g.spawn_kind("boss",Vector2(240,260))
		await snap(g,"boss%d"%i)
		var e=g.enemies[0]
		for stage in range(3):
			e.stage=stage
			g.boss_mechanics.reset()
			g.boss_mechanics.attack(g,e)
			await snap(g,"boss%d-phase%d"%[i,stage])
		g.boss_mechanics.reset()
	g.kill_enemy(0)
	for frame in range(348):
		g.tick(1.0/60)
		g.world_time+=1.0/60
		g.visuals.advance(1.0/60,g.player,true)
		if frame in [40,175,245,290]:
			await snap(g,"transition%d"%frame)
	assert(g.director.biome()==0)
	for player_ in g.music.players:
		player_.stop()
		player_.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("VISUAL PASS: twenty boss scenes and four transition frames")
	quit()
