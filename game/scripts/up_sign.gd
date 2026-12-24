class_name UpSign
extends Control
## A small drawing for every upgrade, fusion and risk, readable without words.

const HOT := Color("#ffb52e")
const PALE := Color("#fff1c9")
const RED := Color("#e2412c")
const ICE := Color("#9adcff")
const BOLT := Color("#ffe27a")
var id := ""
var dim := false                # not found yet: only its outline in grey

static func make(parent: Control, what: String, at: Vector2, px: float) -> UpSign:
	var s := UpSign.new(); s.id = what; s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(s); s.position = at; s.size = Vector2(120, 120); s.scale = Vector2.ONE * px / 120.0
	return s

func _draw() -> void:
	var c := Vector2(60, 60)
	if dim: draw_circle(c, 34, Color("#39434a")); draw_circle(c, 26, Color("#1c2226")); return
	match id:
		"pierce": for x in [-26, 6]: draw_circle(c + Vector2(x + 8, 0), 15, RED)
		"bounce": for p in [Vector2(-30, 10), Vector2(2, -22), Vector2(32, 12)]: draw_circle(c + p, 12, RED)
		"split": draw_circle(c + Vector2(0, 8), 13, RED)
		"boom": draw_circle(c, 34, Color(RED, 0.55)); draw_circle(c, 24, HOT); draw_circle(c, 12, PALE)
		"men": for x in [-20, 20]: _man(c + Vector2(x, 0), PALE)
		"drum": draw_rect(Rect2(c + Vector2(-20, -26), Vector2(40, 52)), Color("#6b5a3a")); draw_rect(Rect2(c + Vector2(-20, -12), Vector2(40, 9)), HOT); draw_rect(Rect2(c + Vector2(-20, 8), Vector2(40, 9)), HOT)
		"fire": _fire(c, 1.0)
		"frost": for r in 3: _spike(c + Vector2((r - 1) * 20, 8 - 16 * (r % 2)), ICE)
		"bolt": _bolt(c, 1.0)
		"heavy": _shell(c, 1.0, HOT)
		"inferno": draw_circle(c, 44, Color(RED, 0.45)); for x in [-24, 24]: _fire(c + Vector2(x, 8), 0.62)
		"shatter": for k in 7: _shard(c, k * TAU / 7.0 + 0.2, 20.0, 46.0 if k % 2 else 38.0)
		"storm": for x in [-26, 0, 26]: _bolt(c + Vector2(x, 10 if x == 0 else -8), 0.72)
		"swarm": for k in 5: _arrow(c + Vector2(0, 42), c + Vector2(sin((k - 2) * 0.5) * 40, -22 - 14 * cos((k - 2) * 1.2)), HOT, 5.0)
		"rail": draw_rect(Rect2(c + Vector2(-46, -9), Vector2(92, 18)), Color(ICE, 0.45)); draw_rect(Rect2(c + Vector2(-46, -4), Vector2(92, 8)), Color.WHITE)
		"barrage": for x in [-28, 0, 28]: _shell(c + Vector2(x, -6 if x else 8), -0.62, HOT)
		"pact": _man(c, RED); draw_arc(c, 45, 0, TAU, 40, HOT, 6.0, true)
		"frenzy": for x in [-20, 20]: _horn(c + Vector2(x, 0), signf(x)); draw_circle(c + Vector2(0, 16), 24, RED)
		"bounty": for x in [-26, 26]: _horn(c + Vector2(x, -6), signf(x)); draw_circle(c + Vector2(0, 10), 33, RED); _gem(c + Vector2(0, 12), 20)
		"gem": _gem(c, 40)
	match id:
		"pierce": _arrow(c + Vector2(-42, 0), c + Vector2(40, 0), HOT)
		"bounce": draw_polyline(PackedVector2Array([c + Vector2(-42, 34), c + Vector2(-30, 10), c + Vector2(2, -22)]), HOT, 7.0, true); _arrow(c + Vector2(2, -22), c + Vector2(30, 10), HOT)
		"split": draw_line(c + Vector2(0, 40), c + Vector2(0, 8), HOT, 7.0, true); _arrow(c + Vector2(0, 8), c + Vector2(-30, -26), HOT); _arrow(c + Vector2(0, 8), c + Vector2(30, -26), HOT)
		"fan": for a in [-0.55, 0.0, 0.55]: _arrow(c + Vector2(0, 34), c + Vector2(0, 34) + Vector2(sin(a), -cos(a)) * 66.0, HOT)
		"fast": for y in 3: _arrow(c + Vector2((y - 1) * 22, 32 - 8 * (y % 2)), c + Vector2((y - 1) * 22, -26 - 8 * (y % 2)), HOT)

func _arrow(a: Vector2, b: Vector2, col: Color, w := 7.0) -> void:
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x)
	draw_line(a, b - d * 8.0, col, w, true)
	draw_colored_polygon(PackedVector2Array([b + d * 6.0, b - d * 12.0 + s * 12.0, b - d * 12.0 - s * 12.0]), col)
func _man(p: Vector2, col: Color) -> void:
	draw_circle(p + Vector2(0, -20), 11, col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-17, 30), p + Vector2(-14, -4), p + Vector2(0, -8), p + Vector2(14, -4), p + Vector2(17, 30)]), col)
func _fire(p: Vector2, k: float) -> void:
	draw_colored_polygon(_flame(p, k), RED); draw_colored_polygon(_flame(p + Vector2(0, 10) * k, 0.62 * k), HOT)
func _flame(p: Vector2, k: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in [Vector2(0, -38), Vector2(12, -16), Vector2(24, -8), Vector2(26, 12), Vector2(14, 30), Vector2(-14, 30), Vector2(-26, 12), Vector2(-20, -8), Vector2(-9, -12)]: o.push_back(p + q * k)
	return o
func _bolt(p: Vector2, k: float) -> void:
	var o := PackedVector2Array()
	for q in [Vector2(10, -36), Vector2(-22, 6), Vector2(-3, 6), Vector2(-10, 37), Vector2(23, -8), Vector2(4, -8)]: o.push_back(p + q * k)
	draw_colored_polygon(o, BOLT)
func _shell(p: Vector2, k: float, col: Color) -> void:
	var o := PackedVector2Array()
	for q in [Vector2(-17, 34), Vector2(-17, -8), Vector2(-11, -24), Vector2(0, -36), Vector2(11, -24), Vector2(17, -8), Vector2(17, 34)]: o.push_back(p + q * k)
	draw_colored_polygon(o, col)
func _spike(p: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -28), p + Vector2(10, -4), p + Vector2(0, 28), p + Vector2(-10, -4)]), col)
func _shard(p: Vector2, a: float, r0: float, r1: float) -> void:
	var d := Vector2(cos(a), sin(a)); var s := Vector2(-d.y, d.x) * 8.0
	draw_colored_polygon(PackedVector2Array([p + d * r0 * 0.4, p + d * r0 + s, p + d * r1, p + d * r0 - s]), ICE)
func _horn(p: Vector2, side: float) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(-side * 10, 6), p + Vector2(side * 14, -36), p + Vector2(side * 8, 8)]), PALE)
func _gem(p: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.72, 0), p + Vector2(0, r), p + Vector2(-r * 0.72, 0)]), Color("#22b8ff"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.2, 0), p + Vector2(-r * 0.72, 0)]), Color("#b9f0ff"))
