class_name Wrecks
extends Node3D
## The strong ones of a country coming apart, from pictures of their own (tools/break_sheet.py): badly hurt and still walking, nearly done for, and
## then the fall into a heap. Kinds: armour, giant, boss. A country without such a sheet goes on as before.

const FALLS := 9
const HOLD := 0.17             # it stands one moment longer, lit from inside
const STEP := 0.062            # and then comes down, picture by picture
const GONE := 1.75
var game
var _cards := {}
var _hurt := {}                # kind -> [[z, x, size, kick, phase, step, state, colour], ...]
var falls: Array = []          # {kind, x, z, size, phase, t, hit}

func setup(g) -> void:
	game = g
	for k in ["armour", "giant", "boss"]:
		var info: Dictionary = game.world.get("breaks", {}).get(k, {})
		if info.is_empty(): continue
		_cards[k] = Cards.make(game, self, info, {"armour": 44, "giant": 26, "boss": 2}[k], -1 if k == "boss" else -2); _hurt[k] = []

func has(kind: String) -> bool: return _cards.has(kind)
func clear() -> void: falls.clear()

func hurt(kind: String, x: float, z: float, size: float, kick: float, phase: float, pace: float, state: int, c: Color) -> void:
	_hurt[kind].push_back([z, x, size, kick, phase, pace, state, c])

func fall(kind: String, x: float, z: float, size: float, phase: float) -> bool:
	if not has(kind): return false
	if falls.size() >= FALLS:
		if kind == "armour": return false
		falls.pop_front()
	falls.push_back({"kind": kind, "x": x, "z": z, "size": size, "phase": phase, "t": 0.0, "hit": 0})
	var up: float = size * (0.95 if kind == "armour" else 0.85) + _float(kind) * size
	game.fx.struck(Vector3(x, up, z + 0.6), size * 1.5)
	return true

func _float(kind: String) -> float: return float(game.world.breaks[kind].get("hover", 0.0))

func step(dt: float, moved: float) -> void:
	if game.state != "play": dt /= maxf(0.35, game.speed_now)          # the slow motion after the last blow doesn't hold up its fall
	for i in range(falls.size() - 1, -1, -1):
		var f: Dictionary = falls[i]
		f.t += dt; f.z += moved
		var fx: Fx = game.fx
		if f.hit == 0 and f.t > HOLD:
			f.hit = 1
			game.audio.play("break", 1.0 if f.kind == "armour" else 0.6); if f.kind != "armour": game.audio.play("stomp")
			game.audio.play("boom", 1.5 if f.kind == "armour" else (1.0 if f.kind == "giant" else 0.7), -9.0 if f.kind == "armour" else -2.0)
		elif f.hit == 1 and f.t > HOLD + STEP * 4.0:          # it reaches the road
			f.hit = 2
			var big: bool = f.kind != "armour"
			for q in (1 if not big else (3 if f.kind == "giant" else 5)):
				if f.kind == "boss" and q == 2: continue          # what it falls into is to be seen
				var side: float = 0.0 if not big else (q - (1.0 if f.kind == "giant" else 2.0)) * f.size * 0.42
				fx.quad(Vector3(f.x + side, 0.46 * f.size, f.z + 0.45 * f.size), f.size * (0.62 if not big else 0.8), 0.6 if game.state == "play" else 0.3, 5, DUST)
			if big: fx.shake(0.22 if f.kind == "giant" else 0.7); fx.quad(Vector3(f.x, 0.07, f.z), f.size * 1.5, 0.45, 2, DUST)
		if f.kind == "boss" and game.state != "play": f.t = minf(f.t, 1.25)          # what is left of it lies there until the end is shown
		if f.t > GONE: falls.remove_at(i)

const DUST := Color(0.62, 0.58, 0.53, 0.85)

func finish() -> void:
	var lie := {}
	for f in falls: lie.get_or_add(f.kind, []).push_back(f)
	for k in _cards:
		var m: CrowdMesh = _cards[k]; m.begin()
		var all: Array = _hurt[k]
		for f in lie.get(k, []):
			all.push_back([f.z - 0.05, f.x, f.size, 0.0, f.phase, 0.0, 3, Color.WHITE, f.t])
			game.ground.put(f.x, 0.025, f.z, f.size * 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.6 * clampf((GONE - f.t) * 2.5, 0.0, 1.0))
		all.sort_custom(func(a, b): return a[0] < b[0])
		for o in all:
			m.put(o[1], 0.0, o[0], o[2], 1.0, 0.0, o[8] if o.size() > 8 else 0.0, o[3], o[4], o[5]); m.maim(0.25 * o[6]); m.dye(o[7])
		m.finish(); all.clear()
