extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.set_process(false)
	for spec in g.PERK_RULES.DATA:
		var lines=g.preview(spec[0])
		assert(g.font.get_string_size(lines[0],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<396,spec[0])
		assert(g.font.get_string_size(lines[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<396,spec[0])
	g.state="perk"
	g.choices=[{"id":"drones","title":"Репликация","tier":0,"max":11},{"id":"missiles","title":"Ракетный модуль","tier":1,"max":4},{"id":"aegis","title":"Эгида","tier":2,"max":3}]
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm-021-perks.png")
	g.state="run"
	for i in range(3):
		g.enemies.clear()
		g.director.sector=i
		g.director.boss_active=true
		g.spawn_kind("boss",Vector2(240,260))
		g.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/lumeswarm-021-boss%d.png"%i)
	for player in g.music.players:
		player.stop()
		player.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("VISUAL PASS: perk card text and boss variants")
	quit()
