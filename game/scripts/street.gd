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
		sea.render_priority = -2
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
	var b: Dictionary = world.baked
	road = ShaderMaterial.new()
	road.shader = load("res://shaders/deck.gdshader")
	road.set_shader_parameter("deck", load(b.deck))
	_plane(Vector2(7.2, FAR + BACK), 0.0, road)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/baked.gdshader")
	m.set_shader_parameter("atlas", load(b.bay_picture))
	for q in [road, m]:
		q.set_shader_parameter("fog_color", Color(world.fog_color)); q.set_shader_parameter("fog_max", world.fog_max)
	side_every = 10.0
	var bays := CrowdMesh.make(self, GMesh.load_mesh(b.bay), m, 14)
	bays.custom_aabb = AABB(Vector3(-8, -2, -130), Vector3(16, 14, 160))
	bays.begin()
	for i in 12: bays.put(0, 0, 20.0 - i * side_every, 1.0, 1.0, 0.0, 0, 0, 0, 0)
	bays.finish()
	sides.push_back(bays)
	sea = ShaderMaterial.new()
	sea.shader = load("res://shaders/water.gdshader")
	sea.set_shader_parameter("waves", load(b.waves))
	for k in ["deep", "sky_low", "sky_high", "horizon"]: sea.set_shader_parameter(k, Color(b[k]))
	sea.set_shader_parameter("rough", b.rough)
	game.follow_time(sea)
	_plane(Vector2(2400, 1300), -30.0, sea)

func step(moved: float) -> void:
	scroll += moved
	road.set_shader_parameter("scroll", fmod(scroll, 1000.0))
	if sea: sea.set_shader_parameter("scroll", fmod(scroll, 1000.0))
	if rails: rails.position.z = fmod(scroll, rail_len)
	for m in sides: m.position.z = fmod(scroll, side_every * sides.size())
