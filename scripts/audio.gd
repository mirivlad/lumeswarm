extends Node
## Capped, rate-limited polyphony. Replace prototype samples without changing gameplay.

const MAX_VOICES = 12
const BOSS_VOICES = 4
const DEFINITIONS = {
	"boss_impact": [preload("res://assets/sfx/boss_impact.wav"), -2.0, 0.12],
	"boss_volley": [preload("res://assets/sfx/boss_volley.wav"), -4.0, 0.14],
	"boss_beam": [preload("res://assets/sfx/boss_beam.wav"), -2.0, 0.15],
	"boss_charge": [preload("res://assets/sfx/boss_charge.wav"), -7.0, 0.25],
	"boss_support": [preload("res://assets/sfx/boss_support.wav"), -5.0, 0.2],
	"boss_gravity": [preload("res://assets/sfx/boss_gravity.wav"), -3.0, 0.15],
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
var boss_voices: Array[AudioStreamPlayer] = []
var priority_cursor=0
var last: Dictionary = {}

func _ready() -> void:
	for i in range(MAX_VOICES):
		var voice = AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)

	for i in range(BOSS_VOICES):
		var voice=AudioStreamPlayer.new()
		voice.bus="SFX"
		add_child(voice)
		boss_voices.append(voice)

func play_sound(id: String) -> void:
	if not DEFINITIONS.has(id):
		return
	var spec = DEFINITIONS[id]
	var now = Time.get_ticks_msec() * 0.001
	if now - float(last.get(id,-100.0)) < spec[2]:
		return
	var priority=id.begins_with("boss_")
	var pool=boss_voices if priority else voices
	for voice in pool:
		if not voice.playing:
			last[id] = now
			voice.stream = spec[0]
			voice.volume_db = spec[1]
			voice.pitch_scale = randf_range(0.94,1.06) if id in ["shot","hit","explosion"] else 1.0
			voice.play()
			return
	# A boss impact must not be dropped because the previous effects are still playing.
	if priority and id!="boss_charge" and not boss_voices.is_empty():
		var voice=boss_voices[priority_cursor%BOSS_VOICES]
		priority_cursor+=1
		voice.stop()
		voice.stream=spec[0]
		voice.volume_db=spec[1]
		voice.pitch_scale=1.0
		last[id]=now
		voice.play()
