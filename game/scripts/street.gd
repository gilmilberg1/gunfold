class_name Street
extends Node3D
## The road that carries everything towards the squad: surface, railings and scenery, all driven by one number.

const FAR := 96.0
const BACK := 12.0
var game
var scroll := 0.0
var road: ShaderMaterial
var sea: ShaderMaterial
var rails: CrowdMesh
var rail_len := 2.5
var sides: Array[CrowdMesh] = []
var side_every := 16.0
var riding := []            # [node, metres after which its pattern repeats]
var fires: CrowdMesh
var heaps: CrowdMesh
var burning: Array = []
var extra: Array = []         # fires others ask for, for one frame: [x, z, size, seed]

func setup(g, world: Dictionary, prop_mat: Material) -> void:
	game = g
	var s: Dictionary = world.street
	if world.has("baked"):
		_real(world)
		return
	road = ShaderMaterial.new()
	road.shader = load("res://shaders/road.gdshader")
	for k in ["crowd_lane", "prize_lane", "line_color", "arrow_color"]: road.set_shader_parameter(k, Color(s[k]))
	road.set_shader_parameter("slab", s.slab)
	road.set_shader_parameter("fog_color", Color(world.fog_color))
	road.set_shader_parameter("fog_max", world.fog_max)
	_plane(Vector2(7.2, FAR + BACK), 0.0, road)
	if s.has("foam"):
		sea = ShaderMaterial.new()
		sea.shader = load("res://shaders/sea.gdshader")
		sea.render_priority = -4
		sea.set_shader_parameter("foam", Color(s.foam))
		game.follow_time(sea)
		_plane(Vector2(90, 80), -9.0, sea)
	var n := int((FAR + BACK) / rail_len)
	rails = CrowdMesh.make(self, GMesh.load_mesh(s.rail), prop_mat, n * 2)
	rails.begin()
	for i in n:
		for sx: float in [-1.0, 1.0]: rails.put(sx * 3.62, 0.0, BACK - (i + 0.5) * rail_len, 1.0, 1.0, 0.0, 0, 0, 0, 0)
	rails.finish()
	side_every = s.side_every
	var kinds: int = s.sides.size()
	for k in kinds:
		var m := CrowdMesh.make(self, GMesh.load_mesh(s.sides[k]), prop_mat, 24)
		m.custom_aabb = AABB(Vector3(-30, -20, -130), Vector3(60, 60, 160))
		m.begin()
		var i := k
		while i * side_every < FAR + 20.0:
			for sx: float in [-1.0, 1.0]:
				var j: int = i if sx < 0.0 else i + int(s.get("stagger", 0))
				if j % kinds == k: m.put(sx * float(s.side_x), 0.0, BACK - i * side_every, 1.0, 1.0, 0.0, 0, 0, 0, 0)
				else: sides_extra.push_back([j % kinds, sx * float(s.side_x), BACK - i * side_every])
			i += kinds
		m.finish()
		sides.push_back(m)
	for e in sides_extra:
		sides[e[0]].put(e[1], 0.0, e[2], 1.0, 1.0, 0.0, 0, 0, 0, 0)
	for m in sides: m.finish()

var sides_extra := []

func _plane(size: Vector2, y: float, m: Material) -> void:
	var q := QuadMesh.new()
	q.size = size
	q.orientation = PlaneMesh.FACE_Y
	var i := MeshInstance3D.new()
	i.mesh = q
	i.material_override = m
	i.position = Vector3(0, y, BACK - size.y * 0.5)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

## the painted-light bridge: a repeating road picture, a repeating bay of steel and concrete, and open water
func _real(world: Dictionary) -> void:
	if world.has("square"): _square(world); return
	var b: Dictionary = world.baked
	road = ShaderMaterial.new()
	road.shader = load("res://shaders/deck.gdshader")
	road.set_shader_parameter("deck", load(b.deck))
	road.set_shader_parameter("bay", float(b.get("deck_long", 10.0)))
	if b.has("light"): road.set_shader_parameter("light", load(b.light)); road.set_shader_parameter("gain", Vector3(b.gain[0], b.gain[1], b.gain[2]))
	_plane(Vector2(7.2, float(b.get("far", FAR)) + BACK), 0.0, road)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/baked.gdshader")
	m.set_shader_parameter("atlas", load(b.bay_picture))
	for q in [road, m]:
		q.set_shader_parameter("fog_color", Color(world.fog_color)); q.set_shader_parameter("fog_max", world.fog_max); q.set_shader_parameter("fog_reach", float(world.get("fog_reach", 75.0))); q.set_shader_parameter("fog_from", float(world.get("fog_from", 22.0)))
	if b.has("sun"): _dissolve(m, world)
	side_every = 10.0
	if b.has("still") and game.level.get("game", "") == "hold": _stands(b, m)
	else: _rolls(b, m)
	if b.has("fires"): _burns(b, world)
	if b.has("afloat"): _afloat(b.afloat, world)
	sea = ShaderMaterial.new()
	if world.has("lava"):
		sea.shader = load("res://shaders/lava.gdshader"); sea.set_shader_parameter("lava", load(world.lava)); sea.set_shader_parameter("horizon", Color(b.horizon)); _dissolve(sea, world)
		game.follow_time(sea); _plane(Vector2(2400, 1300), float(b.get("sea_level", -30.0)), sea); return
	sea.shader = load("res://shaders/%s.gdshader" % ("floes" if b.has("floes") else "water"))
	sea.set_shader_parameter("waves", load(b.waves))
	for k in ["deep", "sky_low", "sky_high", "horizon"]: sea.set_shader_parameter(k, Color(b[k]))
	sea.set_shader_parameter("rough", b.rough)
	if b.has("floes"): sea.set_shader_parameter("floes", load(b.floes)); sea.set_shader_parameter("floe_size", float(b.get("floe_size", 100.0)))
	if b.has("sun"):
		sea.set_shader_parameter("sun_dir", Vector3(b.sun[0], b.sun[1], b.sun[2])); sea.set_shader_parameter("sun_color", Color(b.sun_color)); sea.set_shader_parameter("sun_wide", b.sun_wide); sea.set_shader_parameter("sun_much", b.sun_much)
		_dissolve(sea, world)      # the sea fades into whatever the far picture shows just above the waterline
	game.follow_time(sea)
	_plane(Vector2(2400, 1300), float(b.get("sea_level", -30.0)), sea)

## fires along the road, and what they burn on
func _burns(b: Dictionary, world: Dictionary) -> void:
	burning = b.fires
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flame.gdshader"); fm.render_priority = -1
	fm.set_shader_parameter("clouds", load(b.clouds)); fm.set_shader_parameter("fog_color", Color(world.fog_color))
	game.follow_time(fm)
	fires = CrowdMesh.make(self, QuadMesh.new(), fm, 24)
	fires.custom_aabb = AABB(Vector3(-8, -1, -100), Vector3(16, 16, 120))
	if b.has("pyre"):
		var hm := ShaderMaterial.new(); hm.shader = load("res://shaders/sprite.gdshader"); hm.render_priority = -3; hm.set_shader_parameter("picture", load(b.pyre)); hm.set_shader_parameter("nudge", 0.6)
		for k in ["fog_max", "fog_from", "fog_reach"]: hm.set_shader_parameter(k, float(world.get(k, 60.0)))
		hm.set_shader_parameter("fog_color", Color(world.fog_color))
		var hq := QuadMesh.new(); hq.size = Vector2(1.5, 0.75); hq.center_offset = Vector3(0, 0.26, 0)
		heaps = CrowdMesh.make(self, hq, hm, 12)

## a street that is one picture: ground, a row of houses on both sides and the far end, all of them looking it up from where the squad's eye is
var skywar: SkyWar
func _square(world: Dictionary) -> void:
	var q: Dictionary = world.square; var eye := Vector3(0, 9.0, 9.2); var v := PackedVector3Array(); var idx := PackedInt32Array(); var wide := float(q.wide); var far := float(q.far)
	for c in [[Vector3(-wide, 0, 14), Vector3(wide, 0, 14), Vector3(wide, 0, -far), Vector3(-wide, 0, -far)], [Vector3(-wide, 0, 14), Vector3(-wide, 0, -far), Vector3(-wide, 60, -far), Vector3(-wide, 60, 14)],
			[Vector3(wide, 0, -far), Vector3(wide, 0, 14), Vector3(wide, 60, 14), Vector3(wide, 60, -far)], [Vector3(-wide, 0, -far), Vector3(wide, 0, -far), Vector3(wide, 60, -far), Vector3(-wide, 60, -far)]]:
		var i := v.size(); v.append_array(PackedVector3Array(c)); idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/square.gdshader"); m.set_shader_parameter("picture", load(q.picture)); m.render_priority = -10
	var o := MeshInstance3D.new(); o.mesh = mesh; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	_burns(world.baked, world)
	skywar = SkyWar.new(); add_child(skywar); skywar.setup(world, eye, float(world.camera.down))

## the whole bridge in one piece for every picture, without what can't be seen from where the squad stands (tools/still.py)
func _stands(b: Dictionary, m: ShaderMaterial) -> void:
	for i in b.still.size():
		var o := MeshInstance3D.new(); o.mesh = GMesh.load_flat(b.still[i]); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
		if i > 0: o.material_override = m.duplicate(); o.material_override.set_shader_parameter("atlas", load(b.spans[i - 1].picture))

## and in pieces that come round again, for a road that moves
func _rolls(b: Dictionary, m: ShaderMaterial) -> void:
	var bays := CrowdMesh.make(self, GMesh.load_mesh(b.bay), m, 14)
	bays.custom_aabb = AABB(Vector3(-8, -2, -130), Vector3(16, 14, 160))
	bays.begin()
	var near: Array = [1, 2] if b.has("bay_far") else range(12)          # a bay with much small work on it is only drawn close by; further off, and behind the eye, a plainer one takes over
	for i in near: bays.put(0, 0, 20.0 - i * side_every, 1.0, 1.0, 0.0, 0, 0, 0, 0)
	bays.finish()
	riding.push_back([bays, 10.0])
	if near.size() < 12:
		bays = CrowdMesh.make(self, GMesh.load_mesh(b.bay_far), m, 14)
		bays.custom_aabb = AABB(Vector3(-8, -2, -130), Vector3(16, 14, 160))
		bays.begin()
		for i in range(12): if not near.has(i): bays.put(0, 0, 20.0 - i * side_every, 1.0, 1.0, 0.0, 0, 0, 0, 0)
		bays.finish()
		riding.push_back([bays, 10.0])
	if b.has("tail"):            # deep in the haze one stretched piece stands in for all the rest
		var t := MeshInstance3D.new(); t.mesh = bays.multimesh.mesh; t.material_override = m; t.position.z = -104.0 - 130.0; t.scale = Vector3(1, 1, 26); add_child(t)
	for part in b.get("spans", []):
		var pm: ShaderMaterial = m.duplicate()
		pm.set_shader_parameter("atlas", load(part.picture))
		for far in ([false, true] if part.has("far") else [false]):
			var c := CrowdMesh.make(self, GMesh.load_mesh(part.far if far else part.mesh), pm, 8)
			c.custom_aabb = AABB(Vector3(-12, -4, -400), Vector3(24, 40, 480))
			c.begin()
			for i in range(2 if far else 0, 2 if part.has("far") and not far else int(part.count)): c.put(0, 0, float(part.get("shift", 0.0)) + 60.0 - i * 60.0, 1.0, 1.0, 0.0, 0, 0, 0, 0)
			c.finish()
			riding.push_back([c, 60.0])

func step(moved: float, dt := 0.0) -> void:
	scroll += moved
	if skywar: skywar.step(dt); skywar.draw()
	if road: road.set_shader_parameter("scroll", fmod(scroll, 1080.0))
	if sea: sea.set_shader_parameter("scroll", fmod(scroll, 1000.0))
	if rails: rails.position.z = fmod(scroll, rail_len)
	for m in sides: m.position.z = fmod(scroll, side_every * sides.size())
	for r in riding: r[0].position.z = fmod(scroll, r[1])
	if fires:
		var put := []
		for f in burning:
			var z := fmod(scroll + float(f[1]), 60.0)
			for lap in 2:
				var at: float = z - 60.0 * lap + 6.0
				if at < 4.0: put.push_back([at, f])
		for e in extra: put.push_back([e[1], [e[0], 0.0, e[2], e[3], 1]])
		extra.clear()
		put.sort_custom(func(a, b): return a[0] < b[0])
		fires.begin()
		if heaps: heaps.begin()
		for p in put:
			var f: Array = p[1]
			fires.put(f[0] * 0.93, 0.03, p[0] + 0.3, f[2], 1.0, 0.0, f[3], 2.0, 1.0, 0.0)
			if heaps and f.size() < 5: heaps.put(f[0] * 0.97, 0.0, p[0], f[2] * 0.75, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0)
			if p[0] > -58.0 and game.perf.step == 0: fires.put(f[0], 0.1, p[0] - 0.05, f[2] * 1.0, 1.0, 0.0, f[3], 1.0, 1.0, 0.0)
			fires.put(f[0], 0.02, p[0], f[2], 1.0, 0.0, f[3], 0.0, 1.0, 0.0)
		fires.finish()
		if heaps: heaps.finish()

## big things that stand in the river: all of them one mesh, since they never move
func _afloat(a: Dictionary, world: Dictionary) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var level := float(world.baked.get("sea_level", -30.0)); var n := float(a.cells)
	for t in a.at:
		var w: float = t[3] * float(a.get("wide", 1.0)); var i := v.size()
		for c in [[-0.5, 1.0, 0.0, 0.0], [0.5, 1.0, 1.0, 0.0], [0.5, 0.0, 1.0, 1.0], [-0.5, 0.0, 0.0, 1.0]]: v.push_back(Vector3(t[1] + c[0] * w, level + c[1] * t[3], t[2] - c[1] * t[3] * 0.25)); uv.push_back(Vector2((t[0] + c[2]) / n, c[3]))
		idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/afloat.gdshader"); s.set_shader_parameter("picture", load(a.picture)); s.render_priority = -6; _dissolve(s, world); game.follow_time(s)
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = s; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)

## tells a material where the far picture stands on the screen, so that distant things can melt into it
func _dissolve(m: ShaderMaterial, world: Dictionary) -> void:
	var tall := tan(deg_to_rad(30.0)) / tan(deg_to_rad(float(world.backdrop_fov) * 0.5))
	var wide := tall * 0.45 / float(world.backdrop_aspect)
	m.set_shader_parameter("far_picture", load(world.backdrop))
	m.set_shader_parameter("far_tall", tall)
	m.set_shader_parameter("far_at", Vector4(wide, 0.5 - wide * 0.5, float(world.backdrop_part), 1.0))
