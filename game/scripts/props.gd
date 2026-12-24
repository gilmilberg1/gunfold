class_name Props
extends Node3D
## The prizes. Each one rides down its lane on a barrel with a number; every hit lowers the number, and at zero it is yours.

var game
var items: Array[Dictionary] = []
var fly: Array[Dictionary] = []
var mat: ShaderMaterial
var look: Dictionary
var font: Font
var _suits := {}

func setup(g, sheet_mat: ShaderMaterial, prize_look: Dictionary) -> void:
	game = g
	mat = sheet_mat
	look = prize_look
	font = load("res://fonts/SecularOne.ttf")

static func times_word(n: int) -> String:
	return Words.say("times%d" % n) if n < 4 else Words.say("times", n)

func clear() -> void:
	for it in items: it.node.queue_free()
	for it in fly: it.node.queue_free()
	items.clear(); fly.clear()

func _mesh(path: String, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = GMesh.load_mesh(path)
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

## a member of the squad, whole and facing the player
func _someone(who: int) -> MeshInstance3D:
	var folder: String = game.world.crew.people
	var i := MeshInstance3D.new()
	var path := folder + "fig_%d_0.vmesh" % who
	i.mesh = VMesh.load_mesh(path).mesh
	if not _suits.has(who):
		_suits[who] = VMesh.skin(game, path, folder + "fig_%d.webp" % who)
		_suits[who].set_shader_parameter("gait", 0.0)
	i.material_override = _suits[who]
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

## a flat painted piece: [picture, metres wide, metres tall]
func _picture(info: Array, m: ShaderMaterial, part := Rect2(0, 0, 1, 1)) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(info[1], info[2]); q.center_offset = Vector3(0, float(info[2]) * float(info[3]) if info.size() > 3 else 0.0, 0)
	i.mesh = q
	m.set_shader_parameter("picture", load(info[0])); m.set_shader_parameter("part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

func _sheet(nudge := 0.0, order := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sprite.gdshader"); m.render_priority = order
	m.set_shader_parameter("nudge", nudge)
	m.set_shader_parameter("fog_color", Color(game.world.fog_color)); m.set_shader_parameter("fog_max", game.world.fog_max)
	m.set_shader_parameter("fog_from", float(game.world.get("fog_from", 26.0))); m.set_shader_parameter("fog_reach", float(game.world.get("fog_reach", 90.0)))
	return m

func _label(text: String, height: float, pos: Vector3, color := "#ffffff", outline := "") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 150
	l.pixel_size = height / 110.0
	l.outline_size = 36
	l.modulate = Color(color)
	l.outline_modulate = Color(outline if outline != "" else look.outline)
	l.position = pos
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.render_priority = 3
	l.outline_render_priority = 2
	return l

## one of the filmed fighters, standing still
func _filmed(who: int) -> MeshInstance3D:
	var c: Dictionary = game.world.crew.cards[who - 1] if game.world.crew.cards is Array else game.world.crew.cards
	return _picture([c.sheet, c.extent[0], c.extent[1], float(c.foot) - 0.5], _sheet(1.2, -1), Rect2(0, 0, 1.0 / c.grid[0], 1.0 / c.grid[1]))

## what: "rank" (everyone rises to rank n), "times" (n times as many) or a weapon's name
func prize(what: String, n: int, need: float, x: float, z: float) -> void:
	var node := Node3D.new()
	var flat: bool = look.has("pictures")
	var m: ShaderMaterial = _sheet(0.8, -1) if flat else game.follow_time(mat.duplicate())
	node.add_child(_picture(look.pictures.barrel, m) if flat else _mesh(look.barrel, m))
	var top := Node3D.new()
	top.position = Vector3(0, 1.56, 0)
	node.add_child(top)
	var sign_: Label3D
	if what == "rank" or what == "times":
		var many := 1 if what == "rank" else 2
		var who: int = n if what == "rank" else game.squad.rank
		var tall := (0.98 if what == "rank" else 0.8) * float(game.squad.ranks[who - 1].scale)
		for i in many:
			var p := _filmed(who) if flat and game.world.crew.has("cards") else _someone(who) if game.world.crew.has("people") else _mesh(Squad.figure(game.world, who), m)
			p.position = Vector3((i - (many - 1) * 0.5) * 0.62, 0.0, 0.0 if i % 2 == 0 else -0.25)
			p.scale = Vector3.ONE * tall
			top.add_child(p)
		sign_ = _label(Words.say("%s.rank%d" % [game.world.words, n]) if what == "rank" else times_word(n), 0.72, Vector3(0, 3.55 if what == "times" else 1.95 + 1.95 * tall + 0.25, 0.1), look.sign, look.sign_outline)
	else:
		var gun := _picture(look.pictures[what], _sheet(1.4, -1)) if flat else _mesh(game.world.weapons[what].pickup, m)
		gun.position = Vector3(0, 0.95, 0)
		gun.scale = Vector3.ONE * 1.5
		top.add_child(gun)
		sign_ = _label(Words.say("%s.%s.1" % [game.world.words, what]), 0.62, Vector3(0, 3.5, 0.1), look.sign, look.sign_outline)
	node.add_child(sign_)
	var num := _label(str(int(need)), 1.0, Vector3(0, 0.74, 0.9))
	node.add_child(num)
	node.position = Vector3(x, 0, z)
	add_child(node)
	items.push_back({"node": node, "what": what, "n": n, "x": x, "z": z, "w": 1.05, "need": need, "left": need, "shown": int(need), "top": top, "num": num, "sign": sign_, "mat": m, "flash": 0.0, "bump": 0.0, "seed": game.rng.randf() * 6.0, "high": sign_.position.y, "veil": 0.0})

## a shot moved from z0 to z1 at x; true when something here stopped it
func shot(x: float, z0: float, z1: float, damage: float) -> bool:
	for it in items:
		if absf(x - it.x) < it.w and z1 <= it.z + 0.9 and z0 >= it.z - 0.6:
			if it.left <= 0.0: return false
			it.left -= damage
			it.flash = 1.0
			it.bump = 1.0
			game.audio.play("tick", 0.9 + 0.9 * (1.0 - it.left / it.need), -7.0)
			return true
	return false

func step(dt: float, moved: float) -> void:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		it.z += moved
		it.flash = maxf(0.0, it.flash - dt * 9.0)
		it.bump = maxf(0.0, it.bump - dt * 9.0)
		var n: Node3D = it.node
		n.position = Vector3(it.x, 0.0, it.z)
		n.scale = Vector3(1.0 + 0.05 * it.bump, 1.0 - 0.04 * it.bump, 1.0 + 0.05 * it.bump)
		it.mat.set_shader_parameter("flash", it.flash * 0.5)
		var left := ceili(maxf(0.0, it.left))
		if left != it.shown:
			it.shown = left
			it.num.text = str(left)
		it.num.scale = Vector3.ONE * (1.0 + 0.22 * it.bump)
		var t: float = game.time + it.seed
		if it.what == "rank" and it.n <= game.squad.rank:       # nothing here he doesn't already have
			game.fx.quad(n.position + Vector3(0, 1.2, 0), 2.6, 0.5, 5, Color("#b5aa9c"))
			items.remove_at(i); game.clocked.erase(it.mat); n.queue_free()
			i -= 1
			continue
		it.top.position.y = 1.56 + absf(sin(t * 4.0)) * (0.12 if it.what in ["rank", "times"] else 0.0)
		if not it.what in ["rank", "times"]:
			it.top.rotation.y = 1.1 + t * 1.6
			it.top.position.y = 1.62 + sin(t * 3.0) * 0.1
		it.sign.position.y = it.high + sin(t * 3.0) * 0.06
		var hidden: bool = game.gates.before(it.z, it.x)          # behind a screen no shot can reach it, and its number would cover the screen's
		it.veil = move_toward(it.veil, 0.0 if hidden else 1.0, dt * 6.0)
		var seen: float = it.veil * clampf((it.z + (22.0 if i > 0 else 30.0)) / 4.0, 0.0, 1.0)      # signs further off would only pile up
		it.sign.modulate.a = seen; it.sign.outline_modulate.a = seen
		var clear_: float = it.veil * clampf((it.z + (17.0 if i > 0 else 34.0)) / 4.0, 0.0, 1.0)
		it.num.modulate.a = clear_; it.num.outline_modulate.a = clear_
		if it.z > -30.0:
			game.ground.put(it.x, 0.02, it.z + 0.15, 2.7, 1.0, 0.0, 1.0 if game.world.has("baked") else 0.0, 0.0, 0.0, 0.6)
		if it.left <= 0.0:
			items.remove_at(i)
			_won(it)
		elif it.z > game.squad.front + 0.3:
			items.remove_at(i)
			game.clocked.erase(it.mat)
			game.prop_missed(it)
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
			tw.tween_callback(n.queue_free)
		i -= 1
	i = fly.size() - 1
	while i >= 0:
		var f: Dictionary = fly[i]
		f.t += dt / f.life
		var k: float = minf(1.0, f.t)
		var to := Vector3(game.squad.x + f.off, 0.3, game.squad.front + 0.9)
		f.node.position = f.from.lerp(to, k) + Vector3(0, sin(k * PI) * 2.6, 0)
		if f.spin: f.node.rotation.y += dt * 14.0
		f.node.scale = Vector3.ONE * lerpf(f.size, f.size * 0.75, k)
		if k >= 1.0:
			f.node.queue_free()
			fly.remove_at(i)
			if f.last: game.prize_landed(f.what, f.n)
		i -= 1

func _won(it: Dictionary) -> void:
	var c := Color(look.color)
	var p := Vector3(it.x, 0.9, it.z)
	for k in 3: game.fx.burst(p + Vector3((k - 1) * 0.5, 0.2, 0.2), 1.7, float(look.tile), 0.6)
	game.fx.quad(p + Vector3(0, 0.4, 0.8), 2.1, 0.2, 0, c)
	game.fx.quad(Vector3(it.x, 0.06, it.z), 4.2, 0.45, 2, c)
	game.audio.play("crate_open")
	game.fx.shake(0.4)
	var parts: Array = it.top.get_children()
	var spin: bool = not it.what in ["rank", "times"]
	for k in parts.size():
		var part: MeshInstance3D = parts[k]
		var from := part.global_position
		it.top.remove_child(part)
		add_child(part)
		part.position = from
		fly.push_back({"node": part, "from": from, "t": -0.06 * k, "life": 0.42, "what": it.what, "n": it.n, "off": (k - (parts.size() - 1) * 0.5) * 0.5, "spin": spin, "size": 1.5 if spin else 0.9, "last": k == parts.size() - 1})
	it.node.queue_free()
	game.clocked.erase(it.mat)
	it.mat.set_shader_parameter("flash", 0.0)
