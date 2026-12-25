class_name GameAudio
extends Node
## All sounds are made by tools/sounds.py for this game.

const GAP := {"shot": 0.055, "shot_rapid": 0.05, "shot_plasma": 0.08, "shot_scatter": 0.07, "boom": 0.07, "pop": 0.035, "tick": 0.04, "clank": 0.05, "squish": 0.06}
const LEVEL := {"shot": -15.0, "shot_rapid": -16.0, "shot_plasma": -11.0, "shot_scatter": -13.0, "boom": -7.0, "pop": -8.0, "splat": -3.0}
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var _next := 0
var _when := {}
var muted := false
var on := true              # the player's own switch; kept on this device
var log_it := false        # for making videos: which sound started in which frame
var _now := 0.0
var _frame := 0

func _process(dt: float) -> void:
	_now += dt
	_frame += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name in ["shot", "shot_rapid", "shot_plasma", "pop", "tick", "clank", "squish", "double", "crate_open", "weapon", "roar", "throw", "splat", "crew_down", "zap", "win", "lose", "tap", "ready", "boom", "shot_scatter"]:
		bank[name] = load("res://sfx/%s.wav" % name)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.push_back(v)
	music = AudioStreamPlayer.new()
	add_child(music)
	set_on(int(Arcade.saved("set", "mute")) == 0, false)

func set_on(yes: bool, keep := true) -> void:
	on = yes; AudioServer.set_bus_mute(0, not yes)
	if keep: Arcade._keep("set", "mute", 0 if yes else 1)

func play(name: String, pitch := 1.0, db := 0.0) -> void:
	if muted: return
	var now := _now
	if GAP.has(name) and now - float(_when.get(name, -1.0)) < GAP[name]:
		return
	_when[name] = now
	if log_it: print("SND %d %s %.3f %.2f" % [_frame, name, pitch, db + float(LEVEL.get(name, 0.0))])
	var v := voices[_next]
	_next = (_next + 1) % voices.size()
	v.stream = bank[name]
	v.pitch_scale = pitch * randf_range(0.96, 1.04)
	v.volume_db = db + float(LEVEL.get(name, 0.0))
	v.play()

func start_music(path: String) -> void:
	var s: AudioStreamOggVorbis = load(path)
	s.loop = true
	music.stream = s
	music.volume_db = -9.0
	music.play()

func duck(db: float) -> void:
	create_tween().tween_property(music, "volume_db", db, 0.4)
