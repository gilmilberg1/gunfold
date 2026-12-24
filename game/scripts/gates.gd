class_name Gates
extends Node3D
## The screens across the road: walk through a blue one and the squad grows, through a red one and it shrinks.
## Shooting a screen raises its number, so a red one can be turned blue in time.

const TALL := 2.5
var game
var items: Array[Dictionary] = []
var font: Font
var look: Dictionary

func setup(g, words_look: Dictionary) -> void:
	game = g
	look = words_look
	font = load("res://fonts/SecularOne.ttf")

func clear() -> void:
	for it in items: it.node.queue_free()
	items.clear()

static func say(n: int) -> String:
	return Words.say("gate_more", n) if n >= 0 else Words.say("gate_less", -n)

## n: soldiers it gives (below zero: takes); gain: how much a squad as strong as this one can raise it on the way; x, w: middle and half width
func gate(n: int, gain: float, x: float, w: float, z: float) -> void:
	var node := Node3D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/screen.gdshader")
	m.render_priority = 1
	game.follow_time(m)
	var q := QuadMesh.new()
	q.size = Vector2(w * 2.0, TALL)
	var i := MeshInstance3D.new()
	i.mesh = q
	i.material_override = m
	i.position = Vector3(0, TALL * 0.5 + 0.05, 0)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(i)
	var l := Label3D.new()
	l.font = font; l.font_size = 150; l.outline_size = 40; l.pixel_size = 0.0066
	l.outline_modulate = Color("#0b1420")
	l.position = Vector3(0, TALL * 0.5 + 0.1, 0.08)
	l.shaded = false; l.render_priority = 4; l.outline_render_priority = 3
	l.line_spacing = -46.0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.add_child(l)
	node.position = Vector3(x, 0, z)
	add_child(node)
	var it := {"node": node, "mat": m, "label": l, "n": n, "most": n + maxi(1, roundi(gain * 1.4)), "x": x, "w": w, "z": z, "gain": gain, "per": 0.0, "got": 0.0, "bump": 0.0, "used": false, "turn": 0.0}
	items.push_back(it)
	_paint(it)

func _paint(it: Dictionary) -> void:
	it.label.text = say(it.n)
	it.mat.set_shader_parameter("tint", Color(look.good) if it.n >= 0 else Color(look.bad))

func shot(x: float, z0: float, z1: float, damage: float) -> bool:
	for it in items:
		if not it.used and absf(x - it.x) < it.w and z1 <= it.z + 0.1 and z0 >= it.z - 0.3:
			if it.per <= 0.0: it.per = maxf(0.5, game.squad.power() * 3.2 / maxf(1.0, it.gain))       # set by the first hit: about three seconds of full fire bring the whole gain
			it.got += damage
			it.bump = 1.0
			var was: int = it.n
			while it.got >= it.per and it.n < it.most:
				it.got -= it.per
				it.n += 1
				if it.n == 0: it.n = 1
			if it.n != was:
				_paint(it)
				game.audio.play("tick", 1.5, -8.0)
				if was < 0 and it.n > 0:
					it.turn = 1.0
					game.audio.play("double", 1.3, -4.0)
			return true
	return false

func step(dt: float, moved: float) -> void:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		it.z += moved
		it.bump = maxf(0.0, it.bump - dt * 8.0)
		it.turn = maxf(0.0, it.turn - dt * 2.5)
		var node: Node3D = it.node
		node.position.z = it.z
		it.label.scale = Vector3.ONE * (1.0 + 0.1 * it.bump + 0.35 * it.turn)
		it.mat.set_shader_parameter("hit", maxf(it.bump * 0.35, it.turn))
		it.label.position.y = TALL * 0.5 + 0.1 + 2.0 * smoothstep(-13.0, -4.0, it.z)          # up and out from behind the squad
		var clear_ := clampf((it.z + 38.0) / 6.0, 0.0, 1.0)
		it.label.modulate.a = clear_; it.label.outline_modulate.a = clear_
		if not it.used and it.z > game.squad.front + 0.4:
			_pass(it)
		if it.z > 6.0:
			items.remove_at(i)
			game.clocked.erase(it.mat)
			node.queue_free()
		i -= 1

## the squad goes through the screen its middle is in front of
func _pass(it: Dictionary) -> void:
	it.used = true
	var through: bool = absf(game.squad.x - it.x) <= it.w
	var tw := create_tween()
	tw.tween_method(func(v): it.mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.3 if through else 0.6)
	it.label.hide()
	if through: game.gate_passed(it.n, it.x)
