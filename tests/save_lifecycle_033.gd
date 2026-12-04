extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var args=OS.get_cmdline_user_args()
	# This test must never write an actual player's save.
	assert(OS.get_environment("LUMESWARM_SAVE_TEST")=="1")
	if "--write" in args:
		assert(g.saved_run.is_empty())
		g.start_run()
		g.director.sector=21
		g.director.quota=65
		g.director.sector_kills=32
		g.hp=4
		g.elapsed=1123.5
		g.xp=g.threshold()
		g.apply_perk("drones")
		g.spawn_kind("gunner",Vector2(210,280))
		# Periodic save and explicit close both exercise production paths.
		g.autosave_clock=4.99
		g._process(0.02)
		assert(g.run_store.load_snapshot().director.sector==21)
		g.xp=g.threshold()
		g.offer_perks()
		g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		assert(g.run_store.load_snapshot().state=="perk")
		print("LIFECYCLE WRITE PASS")
	elif "--read" in args:
		assert(g.state=="menu" and not g.saved_run.is_empty())
		assert(g.saved_run.director.sector==21)
		g.queue_redraw()
		await process_frame
		if not OS.has_feature("headless") and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/lumeswarm033-continue.png")
		g.handle_tap(g.MENU_CONTINUE.get_center())
		assert(g.state=="perk" and g.hp==5 and g.drones==4)
		assert(g.director.sector_kills==32 and g.enemies.size()==1)
		g.apply_perk(g.choices[0].id)
		g.toggle_pause()
		assert(g.state=="paused")
		g.handle_tap(g.PAUSE_SAVE_MENU.get_center())
		assert(g.state=="menu" and not g.saved_run.is_empty())
		g.continue_run()
		assert(g.state=="run")
		g.finish_run()
		assert(g.run_store.load_snapshot().is_empty())
		print("LIFECYCLE READ PASS")
	else: assert(false)
	g.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	quit()
