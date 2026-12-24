class_name Props
extends Node3D
## Multiplier gates and weapon crates that ride down the street and react to being shot.

const SPEED := 1.75
const START := -34.0
var game
var items: Array[Dictionary] = []
var fly: Array[Dictionary] = []
var mat: ShaderMaterial
var font: Font

func setup(g, sheet_mat: ShaderMaterial) -> void:
	game = g
	mat = sheet_mat
	font = load("res://fonts/SecularOne.ttf")

func clear() -> void:
	for it in items:
		it.node.queue_free()
		if it.has("glass"): game.clocked.erase(it.glass)
	for it in fly: it.node.queue_free()
	items.clear(); fly.clear()

func _mesh(path: String, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = GMesh.load_mesh(path)
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

func _label(text: String, height: float, pos: Vector3, outline := "#07306e") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 160
	l.pixel_size = height / 160.0
	l.outline_size = 34
	l.modulate = Color("#f4feff")
	l.outline_modulate = Color(outline)
	l.position = pos
	l.shaded = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.render_priority = 3
	l.outline_render_priority = 2
	return l

func gate(side: String, times: int, need: float) -> void:
	var node := Node3D.new()
	var m: ShaderMaterial = mat.duplicate()
	node.add_child(_mesh(game.world.gate_mesh, m))
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.9, 2.55)
	glass.mesh = q
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/panel.gdshader")
	gm.render_priority = 1
	game.follow_time(gm)
	glass.material_override = gm
	glass.position = Vector3(0, 1.5, 0)
	node.add_child(glass)
	var word: String = {2: "כפול", 3: "פי שלוש", 4: "פי ארבע"}.get(times, "פי")
	node.add_child(_label(word, 0.62, Vector3(0, 2.32, 0.1)))
	var num := _label(str(times), 1.7, Vector3(0, 1.2, 0.12))
	node.add_child(num)
	add_child(node)
	items.push_back({"node": node, "type": "gate", "x": -1.78 if side == "left" else 1.78, "z": START, "w": 1.62, "need": need, "left": need, "times": times, "glass": gm, "num": num, "mat": m, "flash": 0.0, "bump": 0.0})

func crate(side: String, weapon: String, need: float) -> void:
	var node := Node3D.new()
	var m: ShaderMaterial = mat.duplicate()
	node.add_child(_mesh(game.world.crate_mesh, m))
	var gun := _mesh(game.world.weapons[weapon].pickup, m)
	gun.position = Vector3(0, 2.1, 0)
	gun.scale = Vector3.ONE * 1.25
	node.add_child(gun)
	var num := _label(str(int(need)), 0.95, Vector3(0, 0.8, 0.95), "#3a1650")
	node.add_child(num)
	add_child(node)
	items.push_back({"node": node, "type": "crate", "x": -2.0 if side == "left" else 2.0, "z": START, "w": 0.95, "need": need, "left": need, "weapon": weapon, "gun": gun, "num": num, "mat": m, "flash": 0.0, "bump": 0.0})

## a shot moved from z0 to z1 at x; true when something here stopped it
func shot(x: float, z0: float, z1: float, damage: float) -> bool:
	for it in items:
		if absf(x - it.x) < it.w and z1 <= it.z + 0.3 and z0 >= it.z - 0.5:
			if it.left <= 0.0:
				return false
			it.left -= damage
			it.flash = 1.0
			it.bump = 1.0
			game.audio.play("tick" if it.type == "gate" else "clank", 1.0 + 0.6 * (1.0 - it.left / it.need), -9.0)
			return true
	return false

func step(dt: float) -> void:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		it.z += SPEED * dt * (1.0 if it.z > -13.0 else 2.4)
		it.flash = maxf(0.0, it.flash - dt * 8.0)
		it.bump = maxf(0.0, it.bump - dt * 7.0)
		var n: Node3D = it.node
		n.position = Vector3(it.x, 0.0, it.z)
		n.scale = Vector3.ONE * (1.0 + 0.035 * it.bump)
		it.mat.set_shader_parameter("flash", it.flash * 0.45)
		if it.type == "gate":
			it.glass.set_shader_parameter("fill", 1.0 - maxf(0.0, it.left) / it.need)
			it.glass.set_shader_parameter("flash", it.flash)
			it.num.scale = Vector3.ONE * (1.0 + 0.1 * it.bump)
		else:
			it.num.text = str(ceili(maxf(0.0, it.left)))
			it.gun.rotation = Vector3(0.24, 1.08 + game.time * 1.1, 0.0)
			it.gun.position.y = 2.1 + sin(game.time * 2.6) * 0.09
		if it.left <= 0.0:
			items.remove_at(i)
			if it.has("glass"): game.clocked.erase(it.glass)
			_won(it)
		elif it.z > 0.2:
			items.remove_at(i)
			if it.has("glass"): game.clocked.erase(it.glass)
			game.prop_missed(it)
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
			tw.tween_callback(n.queue_free)
		i -= 1
	i = fly.size() - 1
	while i >= 0:
		var f: Dictionary = fly[i]
		f.t += dt / 0.55
		var k: float = minf(1.0, f.t)
		var to := Vector3(game.squad.x, 1.4, 0.4)
		f.node.position = f.from.lerp(to, k * k) + Vector3(0, sin(k * PI) * 2.4, 0)
		f.node.rotation.y += dt * 14.0
		f.node.scale = Vector3.ONE * lerpf(1.5, 0.6, k)
		if k >= 1.0:
			f.node.queue_free()
			fly.remove_at(i)
			game.weapon_taken(f.weapon)
		i -= 1

func _won(it: Dictionary) -> void:
	var p := Vector3(it.x, 1.3, it.z)
	if it.type == "gate":
		for k in 7:
			game.fx.quad(p + Vector3(game.rng.randf_range(-1.4, 1.4), game.rng.randf_range(-1.0, 1.2), 0.3), 0.7, 0.35, 0, Color("#9ff6ff"))
		game.fx.quad(Vector3(it.x, 0.05, it.z), 4.0, 0.5, 2, Color("#35d5ff"))
		it.node.queue_free()
		game.gate_won(it)
	else:
		game.fx.quad(Vector3(it.x, 0.05, it.z), 3.2, 0.5, 2, Color("#ffb23a"))
		game.fx.quad(p, 2.2, 0.35, 0, Color("#ffd27a"))
		var gun: MeshInstance3D = it.gun
		var from := gun.global_position
		it.node.remove_child(gun)
		add_child(gun)
		gun.position = from
		it.node.queue_free()
		fly.push_back({"node": gun, "from": from, "t": 0.0, "weapon": it.weapon})
		game.audio.play("crate_open")
	game.fx.shake(0.35)
