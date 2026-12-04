extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.start_run()
	g.set_process(false)
	g.level=300
	g.ranks={"core_mastery":50,"rail":4,"rail_power":4,"missiles":3,"lightning":4,"cryo":3,"pulse":3,"drones":11}
	g.state="perk"
	g.choices=[{"id":"core_mastery","title":"Мастерство ядра","tier":0,"max":0},{"id":"rail_power","title":"Ускоритель рельсотрона","tier":1,"max":5},{"id":"arc_missile","title":"Грозовые ракеты","tier":3,"max":1}]
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm040-perks.png")
	g.state="run"
	g.director.sector=4
	g.director.boss_active=true
	g.spawn_kind("boss",Vector2(240,232))
	g.kill_enemy(0)
	for i in range(90): g.tick(1.0/60)
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/lumeswarm040-relic.png")
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("VISUAL EVOLUTION PASS")
	quit()
