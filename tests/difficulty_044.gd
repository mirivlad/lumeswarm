extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	var settings=g.audio_settings
	settings.path="user://difficulty-test-044.cfg"
	var cfg=ConfigFile.new()
	cfg.set_value("audio","music",72)
	assert(cfg.save(settings.path)==OK)
	settings.load_settings()
	assert(settings.difficulty==1 and settings.values.music==72)
	g.show_options()
	for i in [0,2,1]:
		g.handle_tap(g.difficulty_rect(i).get_center())
		assert(settings.difficulty==i and g.director.difficulty==i)
	g.menu_focus=2
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_LEFT
	g._input(key)
	assert(settings.difficulty==0)
	key.keycode=KEY_RIGHT
	g._input(key)
	assert(settings.difficulty==1)
	assert(settings.save_settings()==OK)
	var restored=load("res://scripts/audio_settings.gd").new()
	restored.path=settings.path
	restored.load_settings()
	assert(restored.difficulty==1 and restored.values.music==72)
	for mode in [0,1,2]:
		g.set_difficulty(mode)
		g.start_run()
		assert(g.director.difficulty==mode)
		for sector in [0,1,19,79]:
			g.director.sector=sector
			for phase in range(6):
				g.director.phase=phase
				g.director.boss_active=phase==5
				var extra=maxi(mini(sector,5),int(sector*0.75))
				var budget=[5,6,4,7,8,6] if mode==0 else ([5,6,4,9,10,10] if sector==0 else [6,9,4,12,14,10])
				assert(g.director.enemy_budget()==mini(90,budget[phase]+extra))
				var shots=(25 if phase==5 else [11,15,10,19,23,25][phase]) if mode==0 else (36 if phase==5 else ([11,14,10,20,23,36] if sector==0 else [11,19,10,27,32,36])[phase])
				shots+=mini(sector*4,24)+mini(maxi(0,sector-6)*2,110)
				assert(g.director.projectile_budget()==roundi(shots*(0.8 if mode==1 else 1.0)))
			for kind in g.ENEMY_DATA:
				g.enemies.clear()
				g.spawn_kind(kind,Vector2(240,250))
				var e=g.enemies[0]
				var spec=g.ENEMY_DATA[kind]
				var base=ceili(spec[0]*g.EVOLUTION.enemy_scale(sector,5))
				if kind=="boss":
					base+=mini(sector,5)*45+maxi(0,sector-5)*18
					base=ceili(base*1.5*(1.0+maxf(0,sector-9)*0.025))
				base=roundi(base*1.15)
				if mode!=0: base=roundi(roundi(base*g.RESISTANCE[kind])*(0.8 if mode==1 else 1.0))
				assert(e.hp==base and e.difficulty==mode)
				if kind=="gunner":
					assert(e.fire>=2.64 if mode==0 else e.fire<=0.9)
			g.hostile.clear()
			g.enemy_shot(Vector2(240,250),Vector2.DOWN,200)
			assert(is_equal_approx(g.hostile[0].v.length(),200.0*(0.90 if mode==1 else 1.0)*minf(1,0.78+sector*0.035)))
		g.start_run()
		g.director.sector=1
		g.director.clock=30
		g.director.phase=3
		g.director.spawn_in=0
		g.director.tick(g,0.01)
		assert(g.enemies.size()==(2 if mode==0 else 4))
		g.enemies.clear()
		g.spawn_kind("boss",Vector2(240,250))
		var e=g.enemies[0]
		e.attacks=2
		g.damage_enemy(e,10000000)
		assert(e.stage==(1 if mode==0 else 0))
	# Settings changes preserve current entity HP and profile.
	g.set_difficulty(2)
	g.start_run()
	g.spawn_kind("boss",Vector2(240,250))
	var boss=g.enemies[0]
	var hp=boss.hp
	g.toggle_pause()
	g.show_options()
	g.handle_tap(g.difficulty_rect(0).get_center())
	assert(boss.hp==hp and boss.difficulty==2)
	g.close_options()
	assert(g.state=="paused")
	g.toggle_pause()
	g.spawn_kind("gunner",Vector2(100,250))
	assert(g.enemies.back().difficulty==0)
	var snapshot=g.run_store.capture(g)
	assert(g.run_store.restore(g,snapshot))
	assert(g.run_store.capture(g)==snapshot)
	g.set_difficulty(1)
	settings.save_settings()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
	g.show_options()
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/lumeswarm044-options.png")
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("DIFFICULTY PASS: three historical profiles, options selection, keyboard, persisted config, hull and wave budgets, first shots, boss gates, mid-run switch and snapshot")
	quit()
