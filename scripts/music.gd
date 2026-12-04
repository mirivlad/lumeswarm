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
}
const FADE_SECONDS = 1.25
const SILENT_DB = -60.0
const HOLD_SECONDS = 12.0
var players: Array[AudioStreamPlayer] = []
var active = -1
var current = ""
var fade: Tween
var streams: Dictionary = {}
var warned: Dictionary = {}
var combat_changed_at = -100.0

func _ready() -> void:
	for i in range(2):
		var player = AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		players.append(player)

func get_track(id: String) -> AudioStream:
	if streams.has(id):
		return streams[id]
	if not TRACKS.has(id):
		return null
	var path = "res://assets/music/%s.ogg" % TRACKS[id]
	if not ResourceLoader.exists(path):
		if not warned.has(id):
			print("Optional music not installed: %s" % path)
			warned[id] = true
		return null
	var stream = ResourceLoader.load(path) as AudioStreamOggVorbis
	if stream == null:
		return null
	# Full-track repeat is provisional until loop points are authored.
	stream.loop = id not in ["defeat", "victory"]
	streams[id] = stream
	return stream

func select_combat(elapsed: float, hp: int, max_hp: int, drones: int, enemy_count: int, biome: int = 0) -> String:
	# Pressure has priority. Hysteresis prevents rapid switching near thresholds.
	var pressured = hp <= maxi(1, int(max_hp * 0.4)) or enemy_count >= 13
	if current == "pressure":
		pressured = hp <= maxi(1, int(max_hp * 0.6)) or enemy_count >= 8
	if pressured:
		return "pressure"
	if drones >= 9:
		return "power"
	return "nebula" if biome == 1 else "gameplay"

func update_combat(elapsed: float, hp: int, max_hp: int, drones: int, enemy_count: int, biome: int = 0) -> void:
	var desired = select_combat(elapsed, hp, max_hp, drones, enemy_count, biome)
	if current in ["boss","victory"]:
		combat_changed_at = -100.0
	if desired == current or elapsed - combat_changed_at < HOLD_SECONDS:
		return
	if get_track(desired) != null:
		play_track(desired)
		combat_changed_at = elapsed

func begin_run() -> void:
	combat_changed_at = 0.0
	play_track("gameplay")

func set_run_paused(paused: bool) -> void:
	for player in players:
		player.stream_paused = paused

func play_track(id: String) -> void:
	if id == current:
		return
	var stream = get_track(id)
	if fade != null and fade.is_valid():
		fade.kill()
	if players.is_empty():
		return
	if stream == null:
		# Do not leave combat music playing on a result screen.
		if id not in ["defeat", "victory", "menu", "gameplay"]:
			return
		for player in players:
			player.stop()
		current = ""
		active = -1
		return
	var old = active
	active = 0 if active != 0 else 1
	var incoming = players[active]
	incoming.stop()
	incoming.stream = stream
	incoming.stream_paused = false
	incoming.volume_db = SILENT_DB
	incoming.play()
	current = id
	fade = create_tween().set_parallel(true)
	fade.tween_property(incoming, "volume_db", 0.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	if old >= 0:
		var outgoing = players[old]
		outgoing.stream_paused = false
		fade.tween_property(outgoing, "volume_db", SILENT_DB, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
		fade.chain().tween_callback(outgoing.stop)

func _exit_tree() -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	for player in players:
		player.stop()
		player.stream = null
	streams.clear()
