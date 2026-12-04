extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func tap(g,p: Vector2,index: int=0) -> void:
	var event=InputEventScreenTouch.new()
	event.index=index
	event.position=p
	event.pressed=true
	g._input(event)
	event.pressed=false
	g._input(event)

func key(g,code: Key) -> void:
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func verify() -> void:
	var g=load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	g.smoke=true
	g.set_process(false)
	assert(g.state=="menu")
	var settings=g.audio_settings
	settings.path="user://audio-test-031.cfg"
	settings.set_percent("music",100)
	settings.set_percent("sfx",100)
	var music=AudioServer.get_bus_index("Music")
	var effects=AudioServer.get_bus_index("SFX")
	assert(music>=0 and effects>=0)
	# Touch opens options and drags music independently, including mute.
	tap(g,g.MENU_OPTIONS.get_center())
	assert(g.state=="options" and g.options_return=="menu")
	var press=InputEventScreenTouch.new()
	press.index=1
	press.pressed=true
	press.position=Vector2(g.SLIDER_X+g.SLIDER_WIDTH*0.75,g.MUSIC_Y)
	g._input(press)
	assert(settings.values.music==75)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.position=Vector2(g.SLIDER_X+g.SLIDER_WIDTH*0.25,g.MUSIC_Y)
	g._input(drag)
	assert(settings.values.music==25 and settings.values.sfx==100)
	assert(absf(AudioServer.get_bus_volume_db(music)-(-5+linear_to_db(0.25)))<0.01)
	press.pressed=false
	g._input(press)
	assert(g.slider_drag=="")
	# Mouse drag on effects, no cross-talk or gameplay motion.
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=Vector2(g.SLIDER_X+g.SLIDER_WIDTH*0.5,g.SFX_Y)
	g._input(click)
	assert(settings.values.sfx==50)
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(g.SLIDER_X-20,g.SFX_Y)
	g._input(motion)
	assert(settings.values.sfx==0 and AudioServer.is_bus_mute(effects))
	assert(not AudioServer.is_bus_mute(music))
	click.pressed=false
	g._input(click)
	assert(g.slider_drag=="")
	assert(settings.save_settings()==OK)
	var restored=load("res://scripts/audio_settings.gd").new()
	restored.path=settings.path
	restored.load_settings()
	assert(restored.values.music==25 and restored.values.sfx==0)
	# Keyboard navigation and unmuting.
	key(g,KEY_RIGHT)
	assert(settings.values.sfx==5 and not AudioServer.is_bus_mute(effects))
	key(g,KEY_ESCAPE)
	assert(g.state=="menu")
	key(g,KEY_ENTER)
	assert(g.state=="run")
	key(g,KEY_ESCAPE)
	assert(g.state=="paused")
	tap(g,g.PAUSE_OPTIONS.get_center())
	assert(g.state=="options" and g.options_return=="paused")
	tap(g,g.OPTIONS_BACK.get_center())
	assert(g.state=="paused")
	tap(g,g.PAUSE_RESUME.get_center())
	assert(g.state=="run")
	g.finish_run()
	assert(g.state=="over")
	tap(g,g.RESULT_MENU.get_center())
	assert(g.state=="menu")
	tap(g,g.MENU_EXIT.get_center())
	assert(g.state=="menu") # smoke mode deliberately prevents process exit
	# All boss IDs have stable texture paths, strict completeness only in release verification.
	var seen={}
	for id in g.BIOMES.IDS:
		assert(not seen.has(id))
		seen[id]=true
		if "--require-boss-art" in OS.get_cmdline_user_args():
			assert(g.boss_sprites.has(id),id)
			assert(g.boss_sprites[id].get_width()==384 and g.boss_sprites[id].get_height()==384,id)
	assert(seen.size()==20)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
	settings.set_percent("music",100)
	settings.set_percent("sfx",100)
	for voice in g.music.players:
		voice.stop()
		voice.stream=null
	g.music.streams.clear()
	g.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	print("MENU PASS: touch, mouse, keyboard, independent buses, mute, persisted settings, pause and results navigation; boss art IDs=20")
	quit()
