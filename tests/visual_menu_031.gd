extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func snap(g, filename: String) -> void:
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+filename+".png")
func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	await snap(g,"lumeswarm031-menu")
	g.show_options()
	g.audio_settings.set_percent("music",65)
	g.audio_settings.set_percent("sfx",35)
	await snap(g,"lumeswarm031-options")
	g.close_options()
	g.start_run()
	g.toggle_pause()
	await snap(g,"lumeswarm031-pause")
	g.show_options()
	await snap(g,"lumeswarm031-pause-options")
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("VISUAL MENU PASS")
	quit()
