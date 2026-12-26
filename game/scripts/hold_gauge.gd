class_name HoldGauge
extends Control
## In front of the squad, wherever it stands: how long the beam still burns and when the next one comes, and how many hits the shield still takes.

var hold
var game
var _said := false
const CYAN := Color("#39d4ff")
const WIDE := 150.0

func setup(h) -> void:
	hold = h; game = h.game; mouse_filter = Control.MOUSE_FILTER_IGNORE; size = Vector2(WIDE + 60, 70)

## how full the beam's bar is, 0 to 1, and whether it is burning now
func beam() -> Array:
	var e: Extras = hold.extras
	if e._on > 0.0: return [clampf(e._on / e.burns(), 0.0, 1.0), true]
	var all := e.pause()
	return [clampf(1.0 - float(e._t.get("laser", all)) / all, 0.0, 1.0), false]

func step() -> void:
	var e: Extras = hold.extras
	var on: bool = (e.own.get("laser", 0) > 0 or e.own.get("shield", 0) > 0) and game.state == "play" and not hold.busy
	visible = on
	if not on: return
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	var at := cam.unproject_position(Vector3(game.squad.x, 0.0, game.squad.front - 2.0))
	var box: Vector2 = get_parent_control().size
	position = Vector2(clampf(at.x - size.x * 0.5, 6.0, box.x - size.x - 6.0), at.y - 46.0)
	var b := beam()
	var soon: bool = e.own.laser > 0 and not b[1] and float(e._t.get("laser", 9.0)) < 0.5 and (game.horde.n > 0 or not hold.siege.boss.is_empty())
	if soon and not _said: game.audio.play("ready", 1.5, -4.0)
	_said = soon
	queue_redraw()

func _draw() -> void:
	if not visible: return
	var e: Extras = hold.extras
	var y := 0.0
	if e.own.laser > 0:
		var b := beam()
		var left := float(e._t.get("laser", 9.0))
		var beat: float = 0.5 + 0.5 * sin(game.time * 26.0) if not b[1] and left < 0.5 else 0.0
		_bar(y, "laser", b[0], Color.WHITE.lerp(CYAN, 0.35) if b[1] else CYAN.darkened(0.28).lerp(Color.WHITE, beat), b[1])
		y += 36.0
	if e.own.shield > 0:
		_icon("shield", y)
		var n := e._most()
		var w := (WIDE - 4.0 * (n - 1)) / n
		for i in n:
			var r := Rect2(40 + i * (w + 4.0), y + 5, w, 20)
			draw_rect(r.grow(2.0), Color(0.02, 0.03, 0.045, 0.8)); draw_rect(r, Color("#4f9dff") if i < e.charges else Color(0.16, 0.19, 0.24, 0.9))
			if i < e.charges: draw_rect(Rect2(r.position, Vector2(w, 5)), Color(0.8, 0.92, 1.0, 0.75))

func _icon(what: String, y: float) -> void: draw_texture_rect(Steel.offer(what), Rect2(0, y - 4, 36, 36), false)

func _bar(y: float, what: String, k: float, c: Color, hot: bool) -> void:
	_icon(what, y)
	var r := Rect2(40, y + 5, WIDE, 20)
	draw_rect(r.grow(3.0 if hot else 2.0), CYAN if hot else Color(0.02, 0.03, 0.045, 0.8)); draw_rect(r, Color(0.05, 0.08, 0.11, 0.95))
	draw_rect(Rect2(r.position, Vector2(WIDE * k, 20)), c)
	draw_rect(Rect2(r.position, Vector2(WIDE * k, 5)), Color(1, 1, 1, 0.45))
