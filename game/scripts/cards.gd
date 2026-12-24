class_name Cards
## Crowds of flat figures cut from filmed runs (tools/keyed: sheet of frames). Drawn far to near, since their edges are soft.

static func make(game, parent: Node, info: Dictionary, most: int, order: int) -> CrowdMesh:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/card.gdshader")
	m.set_shader_parameter("sheet", load(info.sheet))
	m.set_shader_parameter("grid", Vector2(info.grid[0], info.grid[1]))
	m.set_shader_parameter("count", float(info.count))
	m.set_shader_parameter("extent", Vector2(info.extent[0], info.extent[1]))
	for key in ["foot", "beast", "cadence", "lift"]:
		if info.has(key): m.set_shader_parameter(key, float(info[key]))
	if info.has("grade"): m.set_shader_parameter("grade", Vector3(info.grade[0], info.grade[1], info.grade[2]))
	for key in ["warm", "cool"]:
		if info.has(key): m.set_shader_parameter(key, Vector3(info[key][0], info[key][1], info[key][2]))
	if info.has("core_at"): m.set_shader_parameter("core_at", Vector2(info.core_at[0], info.core_at[1]))
	if info.has("rim"): m.set_shader_parameter("rim", Color(info.rim))
	m.set_shader_parameter("fog_color", Color(game.world.fog_color))
	m.set_shader_parameter("fog_max", game.world.fog_max)
	m.set_shader_parameter("fog_from", float(game.world.get("fog_from", 24.0))); m.set_shader_parameter("fog_reach", float(game.world.get("fog_reach", 75.0)))
	m.set_shader_parameter("born", float(game.world.get("born", 0.0)))
	m.render_priority = order
	game.follow_time(m)
	var quad := QuadMesh.new()
	return CrowdMesh.make(parent, quad, m, most)

## who is farthest comes first
static func far_first(z: PackedFloat32Array, n: int) -> PackedInt64Array:
	var keys := PackedInt64Array(); keys.resize(n)
	for i in n: keys[i] = (int((z[i] + 500.0) * 1000.0) << 10) | i
	keys.sort()
	for i in n: keys[i] &= 1023
	return keys
