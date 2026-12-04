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

func available_track(id: String, fallback: String) -> String:
	return id if get_track(id)!=null else fallback

func boss_track(biome: int,sector: int=0) -> String:
	var id=["boss","boss_iron","boss_void"][(biome+int(sector/20.0))%3]
	return id if get_track(id)!=null else "boss"

func select_combat(elapsed: float, hp: int, max_hp: int, drones: int, enemy_count: int, biome: int = 0, sector: int = 0) -> String:
	# Pressure has priority. Hysteresis prevents rapid switching near thresholds.
	var pressured = hp <= maxi(1, int(max_hp * 0.4)) or enemy_count >= 13
	if current == "pressure":
		pressured = hp <= maxi(1, int(max_hp * 0.6)) or enemy_count >= 8
	if pressured:
		if biome==0 and sector==0: return "pressure"
		return available_track(["pressure","storm","forge"][(biome+int(elapsed/90.0))%3],"pressure")
	if drones >= 9:
		if biome==0 and sector==0 and elapsed<90: return "power"
		# A developed swarm should still hear the full combat soundtrack.
		var powered=["power","storm","crystal","forge","abyss","nebula","gameplay","pressure"]
		return available_track(powered[(biome+int(elapsed/90.0)+int(sector/20.0))%powered.size()],"power")
	var palette=["gameplay","nebula","forge","crystal","abyss","forge","crystal","storm","forge","abyss","storm","crystal","nebula","gameplay","crystal","forge","nebula","storm","abyss","crystal"]
	var id: String=palette[biome%palette.size()]
	if sector>=20 and int(elapsed/90.0)%3==2: id=["gameplay","nebula","crystal","forge","abyss","storm"][sector%6]
	return available_track(id,"nebula" if biome==1 else "gameplay")

func update_combat(elapsed: float, hp: int, max_hp: int, drones: int, enemy_count: int, biome: int = 0, sector: int = 0) -> void:
	var desired = select_combat(elapsed, hp, max_hp, drones, enemy_count, biome,sector)
	if get_track(desired)==null: desired="gameplay"
	if current in ["boss","boss_iron","boss_void","victory"]:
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
