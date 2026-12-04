extends RefCounted
## Versioned local snapshot; write temp first, retain previous complete snapshot.
const SCHEMA=1
const FIELDS=["player","elapsed","world_time","spawn_timer","fire_timer","invuln","hp","max_hp","drones","damage","interval","speed","magnet","chain","xp","level","kills","earned","ranks","drone_clock","missile_clock","lightning_clock","pulse_clock","orbit_clock","xp_fraction","missiles","lightning","piercing","aegis","shield_charge","repair","repair_clock","weapon_clock","enemy_serial","wreck","death_fx_clock","damage_flash","banner","banner_time","shake","flash","choices"]
const ARRAYS=["enemies","hostile","bullets","pickups","particles","beams","smoke_clouds"]
const DIRECTOR=["sector","sector_kills","quota","clock","boss_at","phase","spawn_in","boss_active","transition","bosses","switched","death_pos","death_variant","entry_pos"]
var path="user://run.save"

func capture(g) -> Dictionary:
	var d={"schema":SCHEMA,"state":"perk" if g.state=="perk" else "run","rng_seed":g.rng.seed,"rng_state":g.rng.state,"game":{},"director":{},"hazards":g.boss_mechanics.hazards,"effects":g.visuals.impact.effects,"fx_serial":g.visuals.impact.serial,"rings":g.visuals.rings,"visual_time":g.visuals.time}
	for key in FIELDS+ARRAYS: d.game[key]=g.get(key)
	for key in DIRECTOR: d.director[key]=g.director.get(key)
	return d.duplicate(true)

func valid(d: Variant) -> bool:
	if not d is Dictionary: return false
	if d.get("schema",0)!=SCHEMA or d.get("state","") not in ["run","perk"]: return false
	if not d.get("game") is Dictionary or not d.get("director") is Dictionary: return false
	if not d.get("rng_seed") is int or not d.get("rng_state") is int: return false
	for key in FIELDS+ARRAYS:
		if not d.game.has(key): return false
	for key in DIRECTOR:
		if not d.director.has(key) and key!="boss_at": return false
	for key in ARRAYS+["choices"]:
		if not d.game[key] is Array: return false
		for item in d.game[key]:
			if not item is Dictionary: return false
	if not d.game.player is Vector2 or not d.game.ranks is Dictionary or not d.game.wreck is Dictionary: return false
	for key in ["hp","max_hp","level","drones","xp","kills","earned"]:
		if not d.game[key] is int: return false
	if d.game.hp<=0 or d.game.hp>d.game.max_hp or d.game.level<1 or d.game.drones<1: return false
	if d.state=="perk" and d.game.choices.is_empty(): return false
	for key in ["sector","sector_kills","quota","phase","bosses"]:
		if not d.director[key] is int: return false
	if d.director.has("boss_at") and (not (d.director.boss_at is float or d.director.boss_at is int) or d.director.boss_at<120 or d.director.boss_at>180): return false
	if d.director.sector<0 or d.director.quota<1 or d.director.phase<0 or d.director.phase>5: return false
	for key in ["hazards","effects","rings"]:
		if not d.get(key) is Array: return false
		for item in d[key]:
			if not item is Dictionary: return false
	return d.game.enemies.size()<=96 and d.game.bullets.size()<=240 and d.game.hostile.size()<=220

func read_one(filename: String) -> Dictionary:
	if not FileAccess.file_exists(filename): return {}
	var f=FileAccess.open(filename,FileAccess.READ)
	if f==null or f.get_length()>8*1024*1024 or f.get_length()<33: return {}
	# Read a bounded buffer and verify checksum before deserializing.
	var checksum=f.get_buffer(32)
	var bytes=f.get_buffer(f.get_length()-32)
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	if ctx.finish()!=checksum: return {}
	var d=bytes_to_var(bytes)
	return d if valid(d) else {}

func load_snapshot() -> Dictionary:
	var d=read_one(path)
	return read_one(path+".bak") if d.is_empty() else d

func write(d: Dictionary) -> Error:
	if not valid(d): return ERR_INVALID_DATA
	var bytes=var_to_bytes(d)
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null: return FileAccess.get_open_error()
	f.store_buffer(ctx.finish())
	f.store_buffer(bytes)
	f.flush()
	f.close()
	var dest=ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		# Never replace a good backup with an already corrupt primary.
		if not read_one(path).is_empty():
			if FileAccess.file_exists(path+".bak"):
				var err=DirAccess.remove_absolute(dest+".bak")
				if err!=OK: return err
			var err=DirAccess.rename_absolute(dest,dest+".bak")
			if err!=OK: return err
		else:
			var err=DirAccess.remove_absolute(dest)
			if err!=OK: return err
	return DirAccess.rename_absolute(dest+".tmp",dest)

func clear() -> void:
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			var err=DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
			if err!=OK: push_warning("Run save removal failed: %s"%err)

func restore(g,d: Dictionary) -> bool:
	if not valid(d): return false
	d=d.duplicate(true)
	for key in FIELDS: g.set(key,d.game[key])
	for key in ARRAYS: g.get(key).assign(d.game[key])
	# 0.3.3 snapshots lack a time limit. Derive a stable deadline without consuming gameplay RNG.
	if not d.director.has("boss_at"):
		var migration_rng=RandomNumberGenerator.new()
		migration_rng.seed=d.rng_seed
		migration_rng.seed=migration_rng.randi()+d.director.sector
		d.director.boss_at=g.director.next_boss_time(migration_rng)
	for key in DIRECTOR: g.director.set(key,d.director[key])
	g.rng.seed=d.rng_seed
	g.rng.state=d.rng_state
	g.boss_mechanics.hazards.assign(d.hazards)
	g.visuals.reset()
	g.visuals.impact.effects.assign(d.effects)
	g.visuals.impact.serial=d.get("fx_serial",0)
	g.visuals.rings.assign(d.rings)
	g.visuals.time=d.get("visual_time",0.0)
	g.target=g.player
	g.touch_id=-1
	g.mouse_held=false
	g.state=d.state
	g.menu_focus=0
	return true
