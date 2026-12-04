extends RefCounted
const DEFAULT_PATH = "user://audio.cfg"
var values = {"music":100,"sfx":100}
var path = DEFAULT_PATH

func load_settings() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(path)==OK:
		for id in values:
			var stored = cfg.get_value("audio",id,100)
			if stored is int or stored is float:
				values[id]=clampi(int(stored),0,100)
	apply_all()

func save_settings() -> Error:
	var cfg=ConfigFile.new()
	for id in values:
		cfg.set_value("audio",id,values[id])
	return cfg.save(path)

func set_percent(id: String,percent: int) -> void:
	if not values.has(id): return
	values[id]=clampi(percent,0,100)
	apply_all()

func apply_bus(bus: String,percent: int,base_db: float) -> void:
	var index=AudioServer.get_bus_index(bus)
	if index<0: return
	AudioServer.set_bus_volume_db(index,base_db+linear_to_db(maxf(0.001,percent/100.0)))
	AudioServer.set_bus_mute(index,percent==0)

func apply_all() -> void:
	apply_bus("Music",values.music,-5.0)
	apply_bus("SFX",values.sfx,0.0)
	apply_bus("UI",values.sfx,0.0)
