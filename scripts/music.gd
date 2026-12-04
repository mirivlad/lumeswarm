extends Node
## Optional soundtrack. Missing assets are valid for source-only distributions.
const TRACKS = {
	"menu": "01_menu",
	"gameplay": "02_gameplay",
	"pressure": "03_pressure",
	"power": "04_power",
	"nebula": "05_nebula",
	"boss": "06_boss",
	"defeat": "07_defeat",
	"victory": "08_victory",
	"crystal": "09_crystal",
	"forge": "10_forge",
	"abyss": "11_abyss",
	"storm": "12_storm",
	"boss_iron": "13_boss_iron",
	"boss_void": "14_boss_void",
}
const COMBAT = ["gameplay","pressure","power","nebula","crystal","forge","abyss","storm"]
const BOSS = ["boss","boss_iron","boss_void"]
const FADE_SECONDS = 1.8
const SILENT_DB = -60.0
var players: Array[AudioStreamPlayer] = []
var active = -1
var current = ""
var fade: Tween
var streams: Dictionary = {}
var warned: Dictionary = {}
var rng = RandomNumberGenerator.new()
var combat_queue: Array[String] = []
var boss_queue: Array[String] = []
var last_combat = ""
var last_boss = ""
var suspended_combat = ""
var suspended_position = 0.0
var paused = false
var mode = "standalone"

func _ready() -> void:
	rng.randomize()
	for i in range(2):
		var player = AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		players.append(player)

func get_track(id: String) -> AudioStream:
	if streams.has(id): return streams[id]
	if not TRACKS.has(id): return null
	var path = "res://assets/music/%s.ogg" % TRACKS[id]
	if not ResourceLoader.exists(path):
		if not warned.has(id):
			print("Optional music not installed: %s" % path)
			warned[id] = true
		return null
	var stream = ResourceLoader.load(path) as AudioStreamOggVorbis
	if stream == null: return null
	# Combat and boss tracks finish naturally, menu alone loops.
	stream.loop = id == "menu"
	streams[id] = stream
	return stream

func next_track(group: String) -> String:
	var pool: Array = COMBAT if group=="combat" else BOSS
	var queue: Array[String] = combat_queue if group=="combat" else boss_queue
	var last = last_combat if group=="combat" else last_boss
	if queue.is_empty():
		for id in pool:
			if get_track(id)!=null: queue.append(id)
		for i in range(queue.size()-1,0,-1):
			var j=rng.randi_range(0,i)
			var item=queue[i]
			queue[i]=queue[j]
			queue[j]=item
		if queue.size()>1 and queue[0]==last:
			var j=rng.randi_range(1,queue.size()-1)
			var item=queue[0]
			queue[0]=queue[j]
			queue[j]=item
	if queue.is_empty(): return ""
	var chosen: String=queue.pop_front()
	if group=="combat": last_combat=chosen
	else: last_boss=chosen
	return chosen

func position() -> float:
	if active<0 or active>=players.size(): return 0.0
	return maxf(0,players[active].get_playback_position())

func begin_run() -> void:
	combat_queue.clear()
	boss_queue.clear()
	last_combat=""
	last_boss=""
	suspended_combat=""
	suspended_position=0.0
	mode="combat"
	set_run_paused(false)
	play_next()

func begin_boss() -> void:
	if mode=="boss": return
	if mode=="combat" and current in COMBAT:
		suspended_combat=current
		suspended_position=position()
	mode="boss"
	play_next()

func end_boss() -> void:
	if mode!="boss": return
	mode="combat"
	if suspended_combat in COMBAT and get_track(suspended_combat)!=null:
		var id=suspended_combat
		var pos=suspended_position
		suspended_combat=""
		suspended_position=0.0
		if pos<get_track(id).get_length()-0.05:
			switch_track(id,pos,FADE_SECONDS)
			return
	suspended_combat=""
	suspended_position=0.0
	play_next()

func play_next(duration: float=FADE_SECONDS) -> void:
	var id=next_track(mode)
	if id!="": switch_track(id,0.0,duration)

func advance_if_due(pos: float,playing: bool) -> void:
	if paused or mode not in ["combat","boss"] or active<0: return
	if fade!=null and fade.is_valid() and fade.is_running(): return
	var stream=players[active].stream
	if stream==null: return
	var remaining=stream.get_length()-pos
	if not playing or remaining<=FADE_SECONDS:
		play_next(clampf(remaining,0.05,FADE_SECONDS) if playing else 0.05)

func _process(_dt: float) -> void:
	if active>=0 and mode in ["combat","boss"]:
		advance_if_due(position(),players[active].playing)

func set_run_paused(value: bool) -> void:
	paused=value
	for player in players: player.stream_paused=value
	if fade!=null and fade.is_valid():
		if value: fade.pause()
		else: fade.play()

func play_track(id: String) -> void:
	mode="standalone"
	if id==current and active>=0 and players[active].playing: return
	switch_track(id,0.0,FADE_SECONDS)

func mix(progress: float,incoming: AudioStreamPlayer,outgoing: AudioStreamPlayer,old_gain: float) -> void:
	# Equal-power crossfade, not a dip to silence from interpolating dB.
	incoming.volume_db=linear_to_db(maxf(0.001,sin(progress*PI*0.5)))
	if outgoing!=null:
		outgoing.volume_db=linear_to_db(maxf(0.001,old_gain*cos(progress*PI*0.5)))

func switch_track(id: String,pos: float,duration: float) -> void:
	if players.is_empty(): return
	var stream=get_track(id)
	if stream==null:
		if mode=="standalone":
			if fade!=null and fade.is_valid(): fade.kill()
			for player in players: player.stop()
			current=""
			active=-1
		return
	if fade!=null and fade.is_valid(): fade.kill()
	var old=active
	var outgoing: AudioStreamPlayer=players[old] if old>=0 else null
	var old_gain=db_to_linear(outgoing.volume_db) if outgoing!=null and outgoing.playing else 0.0
	active=0 if active!=0 else 1
	var incoming=players[active]
	incoming.stop()
	incoming.stream=stream
	incoming.stream_paused=false
	incoming.volume_db=SILENT_DB
	incoming.play(clampf(pos,0.0,maxf(0.0,stream.get_length()-0.05)))
	incoming.stream_paused=paused
	current=id
	fade=create_tween()
	fade.tween_method(func(t:float):mix(t,incoming,outgoing,old_gain),0.0,1.0,duration)
	if outgoing!=null: fade.tween_callback(outgoing.stop)
	if paused: fade.pause()

func snapshot() -> Dictionary:
	return {"mode":mode,"current":current,"position":position(),"combat_queue":combat_queue.duplicate(),"boss_queue":boss_queue.duplicate(),"last_combat":last_combat,"last_boss":last_boss,"suspended_combat":suspended_combat,"suspended_position":suspended_position}

func restore_playlist(data: Dictionary,boss_active: bool) -> void:
	# Older saves have no music state. Start a fresh shuffled playlist.
	begin_run()
	if data.is_empty():
		if boss_active: begin_boss()
		return
	for entry in [["combat_queue",COMBAT,combat_queue],["boss_queue",BOSS,boss_queue]]:
		var queue: Array=entry[2]
		queue.clear()
		if data.get(entry[0]) is Array:
			for id in data[entry[0]]:
				if id in entry[1] and id not in queue and get_track(id)!=null: queue.append(id)
	last_combat=str(data.get("last_combat",""))
	last_boss=str(data.get("last_boss",""))
	suspended_combat=str(data.get("suspended_combat",""))
	suspended_position=maxf(0,float(data.get("suspended_position",0)))
	mode="boss" if boss_active else "combat"
	var id=str(data.get("current",""))
	if id in (BOSS if boss_active else COMBAT) and get_track(id)!=null:
		var pos=maxf(0,float(data.get("position",0)))
		if pos<get_track(id).get_length()-0.05:
			switch_track(id,pos,FADE_SECONDS)
			return
	play_next()

func _exit_tree() -> void:
	if fade!=null and fade.is_valid(): fade.kill()
	for player in players:
		player.stop()
		player.stream=null
	streams.clear()
