class_name GameAudio
extends Node
## What is heard. The sounds are built by tools/war_sounds.py out of recordings anyone may use (sfx/SOURCES.md), the music is played by tools/war_music.py.
## Two switches of the player's own, MUSIC and SOUND. The squad's fire is not made of single shots but of an endless stream for each rank, thin for a
## few men and thick for many, so that it runs evenly whatever the pictures do.

const RACE := {"london": "ice", "paris": "metal", "rome": "lava", "prague": "shell"}
const MANY := {"die": 4, "hit": 5, "hit_plate": 5, "hit_giant": 4, "hit_boss": 4, "tin0": 4, "tin1": 4, "tin2": 4, "tear": 3, "plate_break": 3, "growl": 2, "break": 3, "boom_s": 4, "boom_m": 4, "boom_l": 3, "bomb": 3, "clank": 4, "crumple": 3, "sentry": 3, "heligun": 3, "gem": 3, "stomp": 2}
const BY_RACE := ["die", "hit", "break", "roar", "growl"]
const HITS := ["hit", "hit_plate", "hit_giant", "hit_boss", "tin0", "tin1", "tin2"]          # a bullet that hits and does not kill: never more than so many at once, or a crowd would turn into noise
const GIVE := {"hit": -0.8, "hit_plate": -2.0, "hit_giant": -2.5, "hit_boss": -2.5, "tin0": -2.0, "tin1": -2.0, "tin2": -2.0, "tear": -3.0, "plate_break": -3.0, "growl": -4.0, "jet": -6.0}          # and the rifles make room for them
const ONE := ["burst", "tank_shot", "launch", "jet", "whistle", "throw", "flyby", "beam_on", "zap", "shield_hit", "shield_up", "weapon", "join", "man_down", "ready", "tap", "coin", "coins", "win", "lose", "fire1_end", "fire2_end", "fire3_end"]
const OLD := {"pop": "die", "crate_open": "crumple", "double": "join", "crew_down": "man_down", "tick": "gem", "splat": "stomp", "squish": "hit", "shot": "sentry", "shot_rapid": "sentry", "shot_plasma": "launch", "shot_scatter": "tank_shot"}
const GAP := {"die": 0.05, "hit": 0.085, "hit_plate": 0.09, "hit_giant": 0.11, "hit_boss": 0.11, "tin0": 0.09, "tin1": 0.09, "tin2": 0.09, "tear": 0.1, "plate_break": 0.12, "growl": 0.5, "clank": 0.06, "gem": 0.05, "sentry": 0.09, "heligun": 0.10, "whistle": 0.40, "boom_s": 0.07, "boom_m": 0.09, "boom_l": 0.2, "break": 0.12, "crumple": 0.1, "man_down": 0.12}
const LEVEL := {"die": -9.0, "hit": -8.0, "hit_plate": -6.0, "hit_giant": -4.0, "hit_boss": -4.0, "tin0": -7.0, "tin1": -7.0, "tin2": -8.0, "tear": -1.0, "plate_break": -1.0, "growl": 0.0, "jet": 0.0, "whistle": -9.0, "break": 1.0, "boom_s": -8.0, "boom_m": -5.0, "boom_l": -1.0, "bomb": 1.5, "clank": -5.0, "crumple": 0.0, "sentry": -14.0, "heligun": -11.0, "gem": -17.0, "stomp": 0.0,
	"burst": -1.0, "tank_shot": -3.0, "launch": -5.0, "throw": -9.0, "flyby": -8.0, "beam_on": -4.0, "zap": -5.0, "shield_hit": 0.0, "shield_up": -6.0, "weapon": -1.0, "join": -5.0, "man_down": -2.0, "ready": -4.0, "tap": -4.0, "coin": -10.0, "coins": -6.0, "win": -2.0, "lose": -2.0, "roar": -3.0,
	"fire1_end": -8.0, "fire2_end": -7.0, "fire3_end": -6.0}
const DIPS := {"boom_l": -5.0, "bomb": -5.0, "roar": -5.0, "burst": -3.0, "win": -9.0, "lose": -9.0, "break": -2.5}          # the music steps back for them
const BIG := ["jet", "bomb", "growl", "boom_l", "roar", "burst", "break", "win", "lose", "weapon", "join"]          # they have voices of their own, which the small ones can't take
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var _next := 0
var _next_big := 0
var _struck: Array = []     # voices of the hits, and which is next
var _next_hit := 0
var _alone := ""
var _room := 0.0            # how far the rifles have stepped back
var _when := {}
var _turn := {}
var _race := "ice"
var muted := false
var on := true              # SOUND
var tune := true            # MUSIC
var log_it := false         # for making videos: which sound started in which frame
var _now := 0.0
var _frame := 0
var _gun: Array = []        # two players: the thin stream and the thick one
var _rank := 0
var _fire := 0.0            # how much of it is heard
var _hums := {}             # name -> [player, wanted, level]
var _song: Array = []       # the three layers of the city's music, three players that start as one
var _all := -60.0
var _far: AudioStreamPlayer
var _layers := [-80.0, -80.0, -80.0]
var _want := [0.0, -80.0, -80.0]
var _place := "menu"        # menu or fight
var _dip := 0.0
var _duck := 0.0
var game

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Sfx", "Guns", "Hits"] + (["Mute"] if Pilot.wanted() else []):
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master" if b in ["Music", "Sfx"] else "Sfx")
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -0.8; l.release = 0.12; AudioServer.add_bus_effect(0, l)
	for i in 18: voices.push_back(_player("Sfx"))
	for i in 2: _gun.push_back(_player("Guns"))
	for i in 5: _struck.push_back(_player("Hits"))
	for n in ["rotor", "beam"]: _hums[n] = [_player("Sfx"), 0.0, {"rotor": -13.0, "beam": -10.0}[n]]; _hums[n][0].stream = _loop("res://sfx/%s.ogg" % n)
	for i in 3: _song.push_back(_player("Music"))
	_far = _player("Music")
	if Pilot.wanted(): AudioServer.set_bus_mute(AudioServer.get_bus_index("Mute"), true)
	set_on(int(Arcade.saved("set", "sound_off")) == 0, false); set_tune(int(Arcade.saved("set", "music_off")) == 0, false)          # new names: both are on once, whatever the old switch said

func _player(bus: String) -> AudioStreamPlayer: var v := AudioStreamPlayer.new(); v.bus = bus; add_child(v); return v
func _loop(path: String) -> AudioStreamOggVorbis: var s: AudioStreamOggVorbis = load(path); s.loop = true; return s

func setup(g) -> void:
	game = g
	_race = RACE.get(str(g.world.get("words", "")), "ice")
	for n in ONE: bank[n] = [load("res://sfx/%s.wav" % n)]
	for n in MANY:
		var stem: String = n + ("_" + _race if n in BY_RACE else "")
		bank[n] = range(MANY[n]).map(func(i): return load("res://sfx/%s_%d.wav" % [stem, i]))
	bank["roar"] = [load("res://sfx/roar_%s.wav" % _race)]
	var city: String = g.world.words if RACE.has(str(g.world.get("words", ""))) else "london"
	for i in 3: _song[i].stream = _loop("res://sfx/%s_%s.ogg" % [city, ["low", "war", "boss"][i]]); _song[i].volume_db = -80.0
	_far.stream = _loop("res://sfx/menu.ogg")
	_far.volume_db = -30.0; _far.play()
	for a in OS.get_cmdline_user_args():          # for measuring one without the other
		if a == "--hear=music": set_on(false, false)
		if a == "--hear=sound": set_tune(false, false)
		if a in ["--hear=guns", "--hear=hits"]:          # one bus alone, to set it against the other
			set_tune(false, false); set_on(true, false); _alone = "Guns" if a == "--hear=guns" else "Hits"
			for v in voices + _gun + _struck + [_hums.rotor[0], _hums.beam[0]]: if v.bus != _alone: v.bus = "Mute"
		if a == "--hear=both": set_on(true, false); set_tune(true, false)

func set_on(yes: bool, keep := true) -> void:
	on = yes; AudioServer.set_bus_mute(AudioServer.get_bus_index("Sfx"), not yes)
	if keep: Arcade._keep("set", "sound_off", 0 if yes else 1)

func set_tune(yes: bool, keep := true) -> void:
	tune = yes; AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not yes)
	if keep: Arcade._keep("set", "music_off", 0 if yes else 1)

func play(name: String, pitch := 1.0, db := 0.0) -> void:
	if muted or not on: return
	if name == "boom": name = "boom_l" if pitch < 0.85 else ("boom_m" if pitch < 1.2 else "boom_s"); pitch = 1.0; db = minf(db, 1.0) * 0.5
	else:
		pitch = lerpf(1.0, pitch, 0.35)          # each has its own voice already; only a shade is left to the caller
		if OLD.has(name): name = OLD[name]
		db = clampf(db, -8.0, 2.0) * 0.4
	if not bank.has(name): return
	if GAP.has(name) and _now - float(_when.get(name, -1.0)) < GAP[name]: return
	_when[name] = _now
	if log_it: print("SND %d %s %.3f %.2f" % [_frame, name, pitch, db + float(LEVEL.get(name, 0.0))])
	var v: AudioStreamPlayer
	if name in HITS: v = _struck[_next_hit]; _next_hit = (_next_hit + 1) % 5
	elif name in BIG: v = voices[_next_big]; _next_big = (_next_big + 1) % 6
	else: v = voices[6 + _next]; _next = (_next + 1) % 12
	var all: Array = bank[name]
	var k: int = int(_turn.get(name, 0)); _turn[name] = (k + 1 + randi() % maxi(1, all.size() - 1)) % all.size()          # never the same one twice running
	v.stream = all[k]
	v.pitch_scale = pitch * (randf_range(0.96, 1.04) if all.size() > 1 else 1.0)
	v.volume_db = db + float(LEVEL.get(name, 0.0)) + (randf_range(-1.5, 0.0) if all.size() > 1 else 0.0)
	v.play()
	if GIVE.has(name): _room = minf(_room, GIVE[name])
	if DIPS.has(name): _dip = minf(_dip, DIPS[name])

## something that goes on as long as it is asked for, frame after frame
func hum(name: String, much := 1.0) -> void: _hums[name][1] = maxf(_hums[name][1], much)

func start_music(_path: String) -> void: pass
func duck(db: float) -> void: _duck = minf(0.0, db + 9.0) * 0.6

func _process(dt: float) -> void:
	_now += dt
	_frame += 1
	if not game: return
	if _listen: _heard()
	var still: bool = get_tree().paused or (game.arcade != null and game.arcade.busy)
	_guns(dt, still)
	for n in _hums:
		var h: Array = _hums[n]; var p: AudioStreamPlayer = h[0]
		var to: float = 0.0 if still or muted else h[1]
		h.resize(4); h[3] = move_toward(float(h[3]) if h[3] != null else 0.0, to, dt * 6.0); h[1] = 0.0
		if h[3] > 0.01:
			p.volume_db = h[2] + linear_to_db(h[3])
			if not p.playing and on: p.play()
		elif p.playing: p.stop()
	_music(dt)

func _guns(dt: float, still: bool) -> void:
	var s: Squad = game.squad
	var go: bool = game.state == "play" and s.firing and not still and not muted and on and game.speed_now > 0.6
	var busy: bool = game.horde.n > 0 or (game.arcade is Hold and (not game.arcade.siege.boss.is_empty() or not game.arcade.allies.crates.is_empty()))
	var was := _fire
	_fire = move_toward(_fire, (1.0 if busy else 0.5) if go else 0.0, dt * (9.0 if go else 7.0))
	if _fire <= 0.01:
		if was > 0.01:
			for p in _gun: p.stop()
		return
	if was > 0.35 and _fire <= 0.35 and not go: play("fire%d_end" % maxi(1, _rank))
	if _rank != s.rank:
		_rank = s.rank
		for k in 2: _gun[k].stream = _loop("res://sfx/fire%d_%s.ogg" % [clampi(_rank, 1, 3), ["few", "many"][k]]); _gun[k].stop()
	_room = move_toward(_room, 0.0, dt * 22.0)
	var thick := clampf((s.total() - 4.0) / 14.0, 0.0, 1.0)
	for k in 2:
		var p: AudioStreamPlayer = _gun[k]
		if not p.playing: p.play(randf() * 5.0)
		var w: float = sqrt(thick if k == 1 else 1.0 - thick)
		p.volume_db = -12.0 + linear_to_db(maxf(0.0005, _fire * w)) + (1.5 * thick) + _room + [0.0, 1.4, 3.6][clampi(_rank, 1, 3) - 1]          # the deeper guns of the better soldiers lose more on a small speaker
		p.pitch_scale = clampf(1.0 + 0.05 * log(float(s.weapon.rate) / 3.4) / log(1.3), 0.95, 1.12) * (0.75 if game._slow > 0.0 else 1.0)

## the drone is always there; the drums come with the waves and grow with them, the brass with the one at the end
func _music(dt: float) -> void:
	var fight: bool = game.state in ["play", "won", "lost"] and game.arcade != null
	if fight and _place != "fight":
		_place = "fight"; AudioServer.lock()          # between two steps of the mixer, or one would come in late
		for p in _song: p.play()
		AudioServer.unlock()
	elif not fight and _place != "menu": _place = "menu"; _far.play()
	_want = [0.0, -80.0, -80.0]
	if game.arcade is Hold and fight:
		var g: Siege = game.arcade.siege
		var far_ := clampf((g.wave - 1.0) / maxf(1.0, g.last - 1.0), 0.0, 1.0)
		if g.wave > 0: _want[1] = lerpf(-9.0, 0.0, far_) if g.state in ["fight", "boss"] else lerpf(-16.0, -7.0, far_)
		if g.state == "boss": _want[1] = -2.0; _want[2] = 0.0
		if game.state != "play": _want[1] = -80.0; _want[2] = -80.0
	elif fight: _want[1] = -4.0
	for i in 3:
		if _layers[i] == _want[i]: continue
		_layers[i] = move_toward(maxf(_layers[i], -40.0) if _want[i] > -80.0 else _layers[i], _want[i], dt * (30.0 if _want[i] > _layers[i] else 16.0))
	_dip = move_toward(_dip, 0.0, dt * 7.0)
	var low: float = 3.0 + _duck + _dip + (-6.0 if get_tree().paused or (game.arcade != null and game.arcade.busy) else 0.0)
	_all = move_toward(_all, low if fight else -60.0, dt * 45.0)
	for i in 3: _song[i].volume_db = _layers[i] + _all
	_far.volume_db = move_toward(_far.volume_db, -60.0 if fight else 2.0, dt * 45.0)
	if _all <= -59.0 and _song[0].playing:
		for p in _song: p.stop()
	if _far.volume_db <= -59.0 and _far.playing: _far.stop()

## in a run that plays itself: how loud each bus has been, so that a machine without ears can tell that something is heard
var _listen := Pilot.wanted()
var _loud := [-200.0, -200.0, -200.0]
var _told := 0.0
func _heard() -> void:
	for i in 3: _loud[i] = maxf(_loud[i], AudioServer.get_bus_peak_volume_left_db([0, AudioServer.get_bus_index("Music"), AudioServer.get_bus_index("Sfx")][i], 0))
	if _now - _told < 10.0: return
	print("HEARD loudest of 10 s: all %.1f dB, music %.1f dB, sound %.1f dB, driver %s, mix %d Hz, latency %.0f ms" % (_loud + [AudioServer.get_driver_name(), AudioServer.get_mix_rate(), AudioServer.get_output_latency() * 1000.0]))
	_loud = [-200.0, -200.0, -200.0]; _told = _now
