class_name GMesh
## Reads the .gmesh files written by tools/gmesh.py.

static var _cache := {}

static func load_mesh(path: String) -> ArrayMesh:
	if _cache.has(path):
		return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing mesh " + path)
	f.get_buffer(4)
	var nv := f.get_32()
	var ni := f.get_32()
	var d := f.get_buffer(nv * 48).to_float32_array()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	pos.resize(nv); nor.resize(nv); uv.resize(nv); col.resize(nv)
	for i in nv:
		var k := i * 12
		pos[i] = Vector3(d[k], d[k + 1], d[k + 2])
		nor[i] = Vector3(d[k + 3], d[k + 4], d[k + 5])
		uv[i] = Vector2(d[k + 6], d[k + 7])
		col[i] = Color(d[k + 8], d[k + 9], d[k + 10], d[k + 11])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[path] = m
	return m

## places and pictures only, in whole blocks (tools/still.py)
static func load_flat(path: String) -> ArrayMesh:
	if _cache.has(path): return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing mesh " + path)
	f.get_buffer(4)
	var nv := f.get_32(); var ni := f.get_32()
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
	arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[path] = m
	return m
