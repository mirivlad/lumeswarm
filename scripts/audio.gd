extends Node
## Capped, rate-limited polyphony. Replace prototype samples without changing gameplay.

const MAX_VOICES = 12
const DEFINITIONS = {
	"boss_impact": [preload("res://assets/sfx/boss_impact.wav"), -9.0, 0.25],
	"electric": [preload("res://assets/sfx/electric.wav"), -13.0, 0.14],
	"shot": [preload("res://assets/sfx/shot.wav"), -22.0, 0.13],
	"hit": [preload("res://assets/sfx/hit.wav"), -18.0, 0.065],
	"explosion": [preload("res://assets/sfx/explosion.wav"), -13.0, 0.09],
	"pickup": [preload("res://assets/sfx/pickup.wav"), -13.0, 0.06],
	"level_up": [preload("res://assets/sfx/level_up.wav"), -7.0, 0.0],
	"hurt": [preload("res://assets/sfx/hurt.wav"), -9.0, 0.2],
	"confirm": [preload("res://assets/sfx/confirm.wav"), -12.0, 0.0],
}
var voices: Array[AudioStreamPlayer] = []
var last: Dictionary = {}

func _ready() -> void:
	for i in range(MAX_VOICES):
		var voice = AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)

func play_sound(id: String) -> void:
	if not DEFINITIONS.has(id):
		return
	var spec = DEFINITIONS[id]
	var now = Time.get_ticks_msec() * 0.001
	if now - float(last.get(id,-100.0)) < spec[2]:
		return
	for voice in voices:
		if not voice.playing:
			last[id] = now
			voice.stream = spec[0]
			voice.volume_db = spec[1]
			voice.pitch_scale = randf_range(0.94,1.06) if id in ["shot","hit","explosion"] else 1.0
			voice.play()
			return
