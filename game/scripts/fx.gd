class_name Fx
extends Node3D
## Flashes, splashes, puddles, rings. Each is written once when it starts; the graphics chip animates it.

const QUADS := 150
const BURSTS := 46
var game
var quads: MultiMesh
var bursts: MultiMesh
var _q := 0
var _b := 0
var _sparked := 0
var trauma := 0.0
var shaky := int(Arcade.saved("set", "still")) == 0      # the player may switch the shaking off
var mat: ShaderMaterial
var _quad_end := PackedFloat32Array()
var _burst_end := PackedFloat32Array()
const AWAY := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -50, 0))

func setup(g, sheet: Material) -> void:
	game = g
	mat = ShaderMaterial.new()
	var painted: bool = game.world.has("fx_sheet")
	mat.shader = load("res://shaders/fx_sheet.gdshader" if painted else "res://shaders/fx.gdshader")
	if painted: mat.set_shader_parameter("sheet", load(game.world.fx_sheet))
	game.follow_time(mat)
	mat.set_shader_parameter("solid", float(game.world.get("bright", 0.0)))
	mat.set_shader_parameter("sharp", float(game.world.get("sharp", 0.0)))
	mat.render_priority = 2
	var quad := QuadMesh.new()
	quads = _make(quad, mat, QUADS)
	bursts = _make(_drops(), sheet, BURSTS)
	_quad_end.resize(QUADS); _burst_end.resize(BURSTS)

func _make(mesh: Mesh, mat: Material, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, AWAY)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(-100, 1, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-9, -1, -80), Vector3(18, 16, 92))
	add_child(mi)
	return mm

func _drops() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ball := SphereMesh.new()
	ball.radial_segments = 6; ball.rings = 3; ball.radius = 1.0; ball.height = 2.0
	var src := ball.get_mesh_arrays()
	var pos := PackedVector3Array(); var nor := PackedVector3Array(); var col := PackedColorArray(); var idx := PackedInt32Array()
	for k in 11:
		var a := k * 2.4
		var d := Vector3(cos(a) * rng.randf_range(0.3, 0.9), rng.randf_range(0.1, 0.95), sin(a) * rng.randf_range(0.3, 0.9))
		var base := pos.size()
		for i in src[Mesh.ARRAY_VERTEX].size():
			pos.push_back(src[Mesh.ARRAY_VERTEX][i]); nor.push_back(src[Mesh.ARRAY_NORMAL][i])
			col.push_back(Color(d.x * 0.5 + 0.5, d.y * 0.5 + 0.5, d.z * 0.5 + 0.5, rng.randf_range(0.09, 0.24) * (0.42 if game.world.has("sharp") else 1.0)))
		for i in src[Mesh.ARRAY_INDEX]:
			idx.push_back(base + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## how many effects are in the air
func busy() -> int:
	var o := 0
	for i in QUADS: if _quad_end[i] > 0.0: o += 1
	return o

func quad(p: Vector3, size: float, life: float, kind: int, color: Color) -> void:
	if kind == 5 and game.perf.step > 0 and game.rng.randf() < 0.6: return          # a slow phone does without most of the dust
	var i := _q
	_q = (_q + 1) % QUADS
	quads.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size, size)), p))
	quads.set_instance_color(i, color)
	quads.set_instance_custom_data(i, Color(fmod(game.time, 8.0) / 8.0, life, game.rng.randf(), kind))
	_quad_end[i] = game.time + life

func burst(p: Vector3, size: float, tile: float, life := 0.55) -> void:
	var i := _b
	_b = (_b + 1) % BURSTS
	bursts.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size, size, size)), p))
	bursts.set_instance_custom_data(i, Color(fmod(game.time, 8.0) / 8.0, life, game.rng.randf(), tile))
	_burst_end[i] = game.time + life

func new_frame() -> void:
	_sparked = 0
	# the phone renderer keeps these numbers in 16 bits, so births are stored on an 8 second dial
	# and a finished effect has to be put away before the dial comes round again
	var now: float = game.time
	for i in QUADS:
		if _quad_end[i] > 0.0 and now > _quad_end[i]:
			_quad_end[i] = 0.0
			quads.set_instance_transform(i, AWAY)
	for i in BURSTS:
		if _burst_end[i] > 0.0 and now > _burst_end[i]:
			_burst_end[i] = 0.0
			bursts.set_instance_transform(i, AWAY)

func spark(x: float, y: float, z: float, color: Color) -> void:
	if _sparked >= 4: return
	_sparked += 1
	quad(Vector3(x, y, z), 0.42 if game.world.has("sharp") else 0.34, 0.16 if game.world.has("sharp") else 0.12, 0, color)

func muzzle(x: float, y: float, z: float, color: Color) -> void:
	if _sparked >= 8: return
	_sparked += 1
	quad(Vector3(x, y, z), 0.50 if game.world.has("sharp") else 0.62 if game.world.has("baked") else 0.36, 0.06, 0, color)

func splash(p: Vector3, size: float, tile: float, color: Color) -> void:
	burst(p, size, tile)
	if game.world.has("baked"):
		quad(p + Vector3(0, 0.1, 0.2), size * 1.5, 0.6, 5, color)
		return
	quad(Vector3(p.x, 0.035 + game.rng.randf() * 0.01, p.z), size * 0.85, 0.9, 1, color)
	quad(p + Vector3(0, 0.1, 0.4), size * 1.0, 0.16, 0, color.lightened(0.35))

func shake(amount: float) -> void:
	if shaky: trauma = minf(1.0, trauma + amount)

func ride(pace: float) -> void:
	mat.set_shader_parameter("road_speed", pace)
