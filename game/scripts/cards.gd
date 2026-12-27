class_name Cards
## Crowds of flat figures cut from filmed runs (tools/keyed: sheet of frames). Drawn far to near, since their edges are soft.

static func make(game, parent: Node, info: Dictionary, most: int, order: int) -> CrowdMesh:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/card.gdshader")
	if (info.has("once") or info.has("loose")) and info.has("brittle"):          # only the drawn falls pay for breaking into loose pieces
		var s := Shader.new(); s.code = m.shader.code.replace("//BREAK", "#define BREAK"); m.shader = s
	m.set_shader_parameter("sheet", load(info.sheet))
	m.set_shader_parameter("grid", Vector2(info.grid[0], info.grid[1]))
	m.set_shader_parameter("count", float(info.count))
	m.set_shader_parameter("extent", Vector2(info.extent[0], info.extent[1]))
	for key in ["foot", "beast", "cadence", "lift", "once", "brittle", "both", "first", "last", "rate", "sway", "hover", "strung", "broken"]:
		if info.has(key): m.set_shader_parameter(key, float(info[key]))
	if info.has("grade"): m.set_shader_parameter("grade", Vector3(info.grade[0], info.grade[1], info.grade[2]))
	for key in ["warm", "cool", "set_low", "set_high"]:
		if info.has(key): m.set_shader_parameter(key, Vector3(info[key][0], info[key][1], info[key][2]))
	if info.has("core_at"): m.set_shader_parameter("core_at", Vector2(info.core_at[0], info.core_at[1]))
	if info.has("edge_glow"): m.set_shader_parameter("edge_glow", Color(info.edge_glow))
	m.set_shader_parameter("wound_glow", Color(game.world.get("chips", {}).get("glow", "#ff8c24")))
	if info.has("rim"): m.set_shader_parameter("rim", Color(info.rim))
	m.set_shader_parameter("fog_color", Color(game.world.fog_color))
	m.set_shader_parameter("fog_max", game.world.fog_max)
	m.set_shader_parameter("fog_from", float(game.world.get("fog_from", 24.0))); m.set_shader_parameter("fog_reach", float(game.world.get("fog_reach", 75.0)))
	m.set_shader_parameter("born", float(game.world.get("born", 0.0)))
	m.render_priority = order
	game.follow_time(m)
	return CrowdMesh.make(parent, _outline(info.hull) if info.has("hull") else QuadMesh.new(), m, most)

## our own men: running legs and an upper body that turns, two parts of one mesh (shaders/crew.gdshader)
static func men(game, parent: Node, info: Dictionary, most: int, order: int) -> CrowdMesh:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/crew.gdshader"); m.render_priority = order
	m.set_shader_parameter("sheet", load(info.sheet)); var four := func(a: Array) -> Vector4: return Vector4(a[0], a[1], a[2], a[3])
	for key in ["cadence", "lift"]: m.set_shader_parameter(key, float(info[key]))
	for key in ["grade", "warm", "cool"]: m.set_shader_parameter(key, Vector3(info[key][0], info[key][1], info[key][2]))
	m.set_shader_parameter("rim", Color(info.rim))
	for key in ["uv", "box"]: m.set_shader_parameter("up_" + key, info.upper.map(func(u): return four.call(u[key])))
	var hug := PackedVector2Array(); for u in info.upper: for q in u.hug: hug.push_back(Vector2(q[0], q[1]))
	for q in info.legs_hug: hug.push_back(Vector2(q[0], q[1]))
	m.set_shader_parameter("hug", hug)
	m.set_shader_parameter("legs_uv", four.call(info.legs)); m.set_shader_parameter("legs_box", four.call(info.legs_box))
	m.set_shader_parameter("belt", PackedVector2Array(info.belt.map(func(b): return Vector2(b[0], b[1]))))
	game.follow_time(m)
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var which := PackedVector2Array(); var idx := PackedInt32Array()
	for part in 2:
		var rows: int = [4, 7][part]; var cols: int = [1, 4][part]
		for r in rows + 1:
			for c in cols + 1:
				var u := Vector2(c / float(cols), r / float(rows)); v.push_back(Vector3(u.x - 0.5, 0.5 - u.y, 0)); uv.push_back(u); which.push_back(Vector2(part, 0))
				if r < rows and c < cols: var i := v.size() - 1; idx.append_array([i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1])
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = v; o[Mesh.ARRAY_TEX_UV] = uv; o[Mesh.ARRAY_TEX_UV2] = which; o[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	return CrowdMesh.make(parent, mesh, m, most)

## a flat shape that hugs the figure, so that the empty rest of its picture costs nothing; the shader only reads the UVs
static func _outline(hull: Array) -> ArrayMesh:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	for p in hull: v.push_back(Vector3(p[0] - 0.5, 0.5 - p[1], 0)); uv.push_back(Vector2(p[0], p[1]))
	for i in range(1, hull.size() - 1): idx.append_array([0, i, i + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## who is farthest comes first
static func far_first(z: PackedFloat32Array, n: int) -> PackedInt64Array:
	var keys := PackedInt64Array(); keys.resize(n)
	for i in n: keys[i] = (int((z[i] + 500.0) * 1000.0) << 10) | i
	keys.sort()
	for i in n: keys[i] &= 1023
	return keys
