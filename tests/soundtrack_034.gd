extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(ProjectSettings.get_setting("application/boot_splash/show_image"))
	assert(ProjectSettings.get_setting("application/boot_splash/image")=="res://assets/boot_splash.png")
	var splash=load("res://assets/boot_splash.png") as Texture2D
	assert(splash!=null and splash.get_size()==Vector2(720,1280))
	var m=load("res://scripts/music.gd").new()
	root.add_child(m)
	var seen={}
	for id in m.TRACKS:
		var stream=m.get_track(id)
		assert(stream!=null,id)
		assert(stream.get_length()>60,id)
		assert(stream.loop==(id not in ["defeat","victory"]),id)
	for sector in range(20,60):
		for elapsed in [90,180,270,360,450,540,630,720]:
			seen[m.select_combat(elapsed,6,6,10,5,sector%20,sector)]=true
	assert(seen.size()==8)
	var bosses={}
	for biome in range(20): bosses[m.boss_track(biome,biome)]=true
	assert(bosses.size()==3)
	m.play_track("crystal")
	assert(m.current=="crystal" and m.players[m.active].stream==m.streams.crystal)
	m.play_track("boss_void")
	assert(m.current=="boss_void" and m.players[m.active].stream==m.streams.boss_void)
	await process_frame
	m.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("SOUNDTRACK PASS: 14 tracks, eight combat tracks reachable with a large swarm, three boss themes, custom boot splash")
	quit()
