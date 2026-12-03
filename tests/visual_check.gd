extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	assert(game.sprites.size() == 6)
	for key in game.sprites:
		assert(game.sprites[key].get_width() > 0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm-menu.png")
	game.start_run()
	await create_timer(2.0).timeout
	game.visuals.pulse(game.player + Vector2(30,-80),Color.CYAN,70.0,1.0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm-battle.png")
	for player in game.music.players:
		player.stop()
		player.stream = null
	game.music.streams.clear()
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("VISUAL PASS: all six textures loaded; rendered menu and combat")
	quit()
