class_name Arcade
extends Node3D
## The common part of the three small games that ask one question: which act makes you want another run?
## Each game (blast.gd, hold.gd, merge.gd) lives on the same standing bridge with the same figures.
## main.gd calls begin / step / draw / input / story; everything a game needs from the scene it takes from `game`.

const SAVE := "user://arcade.cfg"
const NAMES := ["blast", "hold", "merge"]
var game
var id := ""
var score := 0
var best := 0
var over := ""                  # why the run ended: a key in the texts
var linger := 0.0                # seconds more before the end is shown, for something worth watching
var fresh := false              # this run is the new best
var busy := false               # the game waits for a choice; nothing moves
var acted := false              # the player has found out what to do
var eye := Vector3(0, 9.0, 11.6)
var show_z := -14.0
var ceasefire := false          # the squad holds its fire, and nobody can hurt it
var rng := RandomNumberGenerator.new()
var ui: Control
var volley: Volley               # shots that can do more, for the games that need them
var _line: Label                # "BEST 120"
var _pops: Array = []           # numbers that jump out of the scene
var _pop := 0

static func open(name: String) -> Arcade:
	return load("res://scripts/%s.gd" % name).new()

## how often each game was started and its best result: {runs, best}. Kept on this device only.
static func record(name: String) -> Dictionary:
	var c := ConfigFile.new()
	c.load(SAVE)
	return {"runs": int(c.get_value("runs", name, 0)), "best": int(c.get_value("best", name, 0))}

static func saved(section: String, name: String) -> int:
	var c := ConfigFile.new()
	c.load(SAVE)
	return int(c.get_value(section, name, 0))

static func _keep(section: String, name: String, value: int) -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value(section, name, value)
	c.save(SAVE)

func setup(g, name: String) -> void:
	game = g; id = name
	for i in 16:
		var l := Label3D.new()
		l.font = game.hud.title; l.font_size = 96; l.outline_size = 26; l.pixel_size = 0.011
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; l.no_depth_test = true; l.render_priority = 6; l.outline_render_priority = 5
		l.outline_modulate = Color("#14181d"); l.visible = false
		add_child(l)
		_pops.push_back({"l": l, "t": 9.0, "p": Vector3.ZERO, "s": 1.0, "life": 1.0})
	game.street.burning = game.world.baked.fires.slice(1, 4)          # nothing burns in front of what matters
	ui = Control.new(); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.layout_direction = Control.LAYOUT_DIRECTION_LTR
	game.hud.play_only.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line = game.hud._text(ui, "", 26, Rect2(0, 0, 10, 10))
	_line.anchor_left = 0.5; _line.anchor_right = 0.5; _line.offset_left = -200; _line.offset_right = 200; _line.offset_top = 148; _line.offset_bottom = 184
	game.hud._outline(_line, 8); _line.modulate = Color("#ffdfa0")

func _use_volley() -> void:
	volley = Volley.new(); add_child(volley); volley.setup(game)

func _exit_tree() -> void:
	game.street.burning = game.world.baked.fires
	if is_instance_valid(ui): ui.queue_free()

## everything this game may show later is drawn once behind the title, so that nothing is made ready in the middle of a fight
func warm(_on: bool) -> void: pass

func begin() -> void:
	score = 0; over = ""; fresh = false; busy = false; acted = false; linger = 0.0
	if not Pilot.wanted() and Stages.visit == 0 and game.state == "play": _keep("runs", id, int(record(id).runs) + 1)
	best = int(record(id).best)
	if Pilot.wanted(): rng.seed = Pilot.seed_()
	else: rng.randomize()
	for p in _pops: p.t = 9.0; p.l.visible = false
	_tell()

func _tell() -> void:
	game.hud.wave.text = shown(score)
	_line.text = Words.say("arcade.best", shown(maxi(best, score))) if best > 0 else ""

## how a result of this game is written
func shown(v: int) -> String: return written(id, v)
static func written(name: String, v: int) -> String: return Words.say("arcade.seconds", v / 10.0) if name == "hold" else str(v)
func step(_dt: float) -> void: pass
func draw() -> void: pass
func input(_e: InputEvent) -> void: pass
func line() -> Array: return [game.squad.x, game.squad.front, game.squad.half]       # what the demons go for: middle, front, half width
func touched(_i: int) -> void: pass
func killed(_x: float, _z: float, _size: float) -> void: pass
func auto(_dt: float) -> void: pass            # how the test pilot plays it
func near() -> String: return ""                # the "so close" line of the end screen
func rows() -> Array: return []

func gain(n: int) -> void:
	score += n
	if score > best and best > 0 and not fresh:
		fresh = true
		game.hud.banner(Words.say("arcade.new_best"), Color("#ffcf5c"), 0.5)
	_tell()

func end(why: String) -> void:
	if over != "": return
	over = why
	fresh = score > best
	if fresh and not Pilot.wanted() and Stages.visit == 0: _keep("best", id, score)
	game.lose()

## a word or number that leaps up at a place in the scene
func pop(p: Vector3, text: String, size := 1.0, color := Color.WHITE, life := 0.8, slot := -1) -> int:
	if slot < 0: slot = _pop; _pop = (_pop + 1) % _pops.size()
	var o: Dictionary = _pops[slot]        # a known slot: the new word takes the place of the last one
	o.p = p; o.t = 0.0; o.s = size; o.life = life
	o.l.text = text; o.l.modulate = color; o.l.visible = true
	return slot

func _step_pops(dt: float) -> void:
	for o in _pops:
		if o.t >= 1.0: continue
		o.t += dt / o.life
		if o.t >= 1.0: o.l.visible = false; continue
		var k: float = o.t
		o.l.position = o.p + Vector3(0, 1.5 * (1.0 - pow(1.0 - k, 3.0)), 0)
		var far: float = clampf(game.cam.global_position.distance_to(o.p) / 24.0, 0.7, 1.9)
		o.l.scale = Vector3.ONE * o.s * far * (1.0 + 0.7 * maxf(0.0, 1.0 - k * 6.0))
		o.l.modulate.a = clampf((1.0 - k) * 3.0, 0.0, 1.0); o.l.outline_modulate.a = o.l.modulate.a

## where a point of the screen touches the road
func ground(at: Vector2) -> Vector3:
	var from: Vector3 = game._cam_base.origin
	var dir: Vector3 = game.cam.project_ray_normal(at)
	if dir.y > -0.02: return Vector3(at.x / 120.0 - 3.0, 0, -60)
	return from + dir * (-from.y / dir.y)

## fire, dust, light and noise in proportion
func bang(x: float, z: float, r: float, loud := 1.0, pitch := 1.0) -> void:
	var fx: Fx = game.fx
	game.perf.mark("blast")
	fx.quad(Vector3(x, r * 0.45, z + 0.4), r * 1.35, 0.55, 6, Color.WHITE)
	fx.quad(Vector3(x, 0.07, z), r * 1.15, 0.4, 2, Color("#ffd27a"))
	fx.quad(Vector3(x, r * 0.3, z + 0.6), r * 1.7, 0.22, 3, Color("#ff9a3a"))
	fx.burst(Vector3(x, 0.4, z), r * 0.8, float(game.world.prize.tile), 0.6)
	fx.shake(0.16 * loud * r)
	game.audio.play("boom", pitch, 3.0 * loud)

## everyone within r of a point; returns how many it brought down
func strike(x: float, z: float, r: float, damage: float) -> int:
	var h: Horde = game.horde
	var down := 0
	for i in h.n:
		var dx := h.px[i] - x
		var dz := h.pz[i] - z
		if dx * dx + dz * dz < (r + 0.25) * (r + 0.25) and h.hp[i] > 0.0:
			if h.damage(i, damage): down += 1
	return down
