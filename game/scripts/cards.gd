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
	for key in ["foot", "beast", "cadence", "lift", "once", "brittle", "both", "first", "last", "rate", "sway", "hover", "broken", "alive"]:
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
	return CrowdMesh.make(parent, (_lattice(info.hull) if info.has("alive") else _outline(info.hull)) if info.has("hull") else QuadMesh.new(), m, most)

## the same shape in rows, so that hips, back and shoulders can move each in their own way
static func _lattice(hull: Array) -> ArrayMesh:
	var y0 := 9.0; var y1 := -9.0
	for p in hull: y0 = minf(y0, p[1]); y1 = maxf(y1, p[1])
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); const R := 10; const C := 4
	for r in R + 1:
		var y := lerpf(y0, y1, r / float(R)); var a := 9.0; var b := -9.0
		for band in [clampf(y - (y1 - y0) / R * 0.5, y0, y1), y, clampf(y + (y1 - y0) / R * 0.5, y0, y1)]:
			for i in hull.size():
				var p: Array = hull[i]; var q: Array = hull[(i + 1) % hull.size()]
				if (p[1] - band) * (q[1] - band) > 0.0: continue
				var x: float = p[0] if absf(q[1] - p[1]) < 1e-6 else lerpf(p[0], q[0], (band - p[1]) / (q[1] - p[1])); a = minf(a, x); b = maxf(b, x)
		for c in C + 1: var x := lerpf(a, b, c / float(C)); v.push_back(Vector3(x - 0.5, 0.5 - y, 0)); uv.push_back(Vector2(x, y))
		if r > 0: for c in C: var i := (r - 1) * (C + 1) + c; idx.append_array([i, i + 1, i + C + 1, i + 1, i + C + 2, i + C + 1])
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = v; o[Mesh.ARRAY_TEX_UV] = uv; o[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); return m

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
