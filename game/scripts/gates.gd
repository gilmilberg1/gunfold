class_name Gates
extends Node3D
## The screens across the road: walk through a blue one and the squad grows, through a red one and it shrinks.
## Shooting a screen raises its number, so a red one can be turned blue in time.

const TALL := 2.5
const POST := 2.95
var game
var items: Array[Dictionary] = []
var font: Font
var look: Dictionary
var posts: CrowdMesh
var field: Shader

func setup(g, words_look: Dictionary) -> void:
	game = g
	look = words_look
	font = load("res://fonts/Anton.ttf")
	field = load("res://shaders/energy.gdshader" if look.has("post") else "res://shaders/screen.gdshader")
	if look.has("post"):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/gatepost.gdshader"); m.render_priority = 1
		m.set_shader_parameter("sheet", load(look.post)); m.set_shader_parameter("fog_color", Color(game.world.fog_color)); m.set_shader_parameter("fog_max", game.world.fog_max); m.set_shader_parameter("fog_from", float(game.world.get("fog_from", 22.0))); m.set_shader_parameter("fog_reach", float(game.world.get("fog_reach", 75.0)))
		var q := QuadMesh.new(); q.size = Vector2(POST * 0.25, POST); q.center_offset = Vector3(0, POST * 0.5, 0)
		posts = CrowdMesh.make(self, q, m, 24)

func clear() -> void:
	if posts: posts.begin(); posts.finish()
	for it in items: it.node.queue_free()
	items.clear()

static func say(n: int) -> String:
	return Words.say("gate_more", n) if n >= 0 else Words.say("gate_less", -n)

## n: soldiers it gives (below zero: takes); gain: how much a squad as strong as this one can raise it on the way; x, w: middle and half width
func gate(n: int, gain: float, x: float, w: float, z: float) -> Dictionary:
	var node := Node3D.new()
	var m := ShaderMaterial.new()
	m.shader = field
	m.set_shader_parameter("span", Vector2(w * 2.0, TALL))
	m.render_priority = 0 if posts else 1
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
	l.font = font; l.font_size = 150; l.outline_size = 40; l.pixel_size = 0.0058
	l.outline_modulate = Color("#0b1420")
	if posts: l.modulate = Color("#f1f7fb")
	l.position = Vector3(0, TALL * 0.5 + 0.1, 0.08)
	l.shaded = false; l.render_priority = 4; l.outline_render_priority = 3; l.no_depth_test = true
	l.line_spacing = -46.0
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.add_child(l)
	node.position = Vector3(x, 0, z)
	add_child(node)
	var it := {"node": node, "mat": m, "label": l, "n": n, "most": n + maxi(1, roundi(gain * 1.4)), "x": x, "w": w, "z": z, "gain": gain, "per": 0.0, "got": 0.0, "bump": 0.0, "used": false, "veil": 0.0, "turn": 0.0}
	items.push_back(it)
	_paint(it)
	return it

## a screen that gives something other than soldiers, or that has just been told its rules
func dress(it: Dictionary) -> void:
	if it.has("gift"):
		var info: Array = game.world.prize.pictures[it.gift]
		var p: MeshInstance3D = game.props._picture([info[0], info[1] * 1.45, info[2] * 1.45], game.props._sheet(0.4, 1))
		p.position = Vector3(0, TALL * 0.5 + 0.55, 0.1)
		it.node.add_child(p)
		it.label.pixel_size = 0.0040
	_paint(it)

## is there a screen standing in front of something at z in this lane?
func before(z: float, x: float) -> bool:
	for it in items:
		if not it.used and it.z > z and it.z < z + 20.0 and absf(x - it.x) < it.w + 0.6: return true
	return false

func _paint(it: Dictionary) -> void:
	if it.has("gift"):
		it.label.text = "\n" + Words.say("%s.%s.1" % [game.world.words, it.gift])
		it.mat.set_shader_parameter("tint", Color("#ff9c1a"))
		if posts: it.label.outline_modulate = Color("#3a1c02")
		return
	it.label.text = say(it.n)
	it.mat.set_shader_parameter("tint", Color(look.good) if it.n >= 0 else Color(look.bad))
	if posts: it.label.outline_modulate = Color(look.good if it.n >= 0 else look.bad).darkened(0.62)

func shot(x: float, z0: float, z1: float, damage: float) -> bool:
	for it in items:
		if not it.used and absf(x - it.x) < it.w and z1 <= it.z + 0.1 and z0 >= it.z - 0.3:
			if it.has("rule"):          # test level: only the screen the squad faces takes fire
				if not it.loads or (it.side != 0 and it.side != game.trial.chosen): continue
				if it.per <= 0.0: it.per = game.trial.scaled(it.unit)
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
				if it.has("rule"):
					it.turn = maxf(it.turn, 0.22)
					if it.n >= it.most: it.turn = 1.0; game.audio.play("ready", 1.0, -2.0)      # full: the frame closes round it
				game.audio.play("tick", 1.0 + 0.9 * float(it.n) / maxf(1.0, it.most), -8.0)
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
		it.mat.set_shader_parameter("hit", maxf(it.bump * (0.12 if it.has("rule") else 0.35), it.turn))
		if it.has("rule"):
			var mine: bool = it.side == 0 or it.side == game.trial.chosen
			it["pick"] = move_toward(it.get("pick", 0.5), 1.0 if mine else 0.0, dt * 7.0)
			it.mat.set_shader_parameter("pick", it.pick)
			it.mat.set_shader_parameter("full", 1.0 if it.loads and it.n >= it.most else 0.0)
		it.label.position.y = it.low if it.has("low") else TALL * 0.5 + 0.1 + (0.55 if posts else 1.7) * smoothstep(-12.0, -4.0, it.z)          # up and out from behind the squad
		var open := true                 # a barrel or a nearer screen in front keeps this one's words back
		for p in game.props.items:
			if p.z > it.z and p.z < it.z + 13.0 and p.z < game.squad.front and absf(p.x - it.x) < 2.0: open = false
		for t in game.trial.trucks:             # a fuel truck, too: its front must not look labelled
			if t.z > it.z and t.z < it.z + 13.0 and absf(t.x - it.x) < 2.0: open = false
		for g in items:
			if not g.used and g.z > it.z + 1.0 and g.z < it.z + (22.0 if not it.has("siege") else 4.0): open = false
		it.veil = move_toward(it.veil, 1.0 if open else 0.0, dt * 6.0)
		var clear_: float = it.veil * clampf((it.z + (38.0 if not it.has("head") else 62.0)) / 6.0, 0.0, 1.0)
		it.label.modulate.a = clear_; it.label.outline_modulate.a = clear_
		if it.has("head"):               # an offer: legible from far away
			var far_ := clampf((9.2 - it.z) / 23.0, 1.0, 2.5)
			it.head.scale = Vector3.ONE * far_; it.label.scale *= minf(far_, 1.7); it.head.visible = clear_ > 0.05 and not it.used
			for l in it.words: l.modulate.a = clear_; l.outline_modulate.a = clear_
		if not it.used and it.z > game.squad.front + 0.4:
			_pass(it)
		if it.z > 6.0:
			items.remove_at(i)
			game.clocked.erase(it.mat)
			node.queue_free()
		i -= 1
	if posts: _stand_posts()

## his painted posts, one at each side of every screen; the farthest drawn first
func _stand_posts() -> void:
	posts.begin()
	for i in range(items.size() - 1, -1, -1):
		var it := items[i]
		var kind := 4.0 if it.has("price") else (0.0 if it.n >= 0 else 2.0)
		for s: float in [-1.0, 1.0]:
			posts.put(it.x + s * (it.w - 0.12), 0.0, it.z + 0.03, 1.0, 1.0, 0.0, kind + (0.0 if s < 0.0 else 1.0), float(it.get("lit", 1.0)) * lerpf(0.45, 1.25, it.get("pick", 0.7)), it.bump * 0.5, clampf(1.0 - (it.z - 0.5) / 2.5, 0.0, 1.0) * (float(it.get("lit", 1.0)) if it.used else 1.0))
	posts.finish()

## the squad goes through the screen its middle is in front of
func _pass(it: Dictionary) -> void:
	it.used = true
	var through: bool = absf(game.squad.x - it.x) <= it.w
	if it.has("siege"): through = game.arcade.siege.passed(it)
	if it.get("pair", false): through = (it.side > 0) == (game.squad.x > 0.0)       # exactly one of the two, by the squad's middle
	var tw := create_tween()
	tw.tween_method(func(v): it.mat.set_shader_parameter("fade", v); it["lit"] = v, 1.0, 0.0, 0.3 if through else 0.6)
	it.label.hide()
	if through and it.has("rule"):
		game.trial.passed(it)
		if it.has("gift"): game.prize_landed(it.gift, 1)
		else: game.gate_passed(it.n, it.x, float(it.side) if it.side != 0 else -1.0)
	elif through and not it.has("siege"): game.gate_passed(it.n, it.x)
