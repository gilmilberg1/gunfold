class_name VMesh
## Reads the .vmesh files written by tools/crowdify.py: a mesh, and where each of its points is in every frame of its run.
## The frames go to the graphics chip as a picture, one row to a frame, so a whole crowd runs without any work here.

static var _cache := {}

static func load_mesh(path: String) -> Dictionary:
	if _cache.has(path): return _cache[path]
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing mesh " + path)
	f.get_buffer(4)
	var nv := f.get_32()
	var ni := f.get_32()
	var nf := f.get_32()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var frames := Image.create_from_data(nv, nf, false, Image.FORMAT_RGBAH, f.get_buffer(nv * nf * 8))
	var pos := PackedVector3Array()
	pos.resize(nv)
	for i in nv:                       # the last row is the resting pose, good enough for a figure that stands still
		var c := frames.get_pixel(i, nf - 1)
		pos[i] = Vector3(c.r, c.g, c.b)
	arr[Mesh.ARRAY_VERTEX] = pos
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var o := {"mesh": m, "frames": ImageTexture.create_from_image(frames), "count": nf - 1}
	_cache[path] = o
	return o

## a material that plays the frames of this mesh
static func skin(game, path: String, picture: String, shader := "runner") -> ShaderMaterial:
	var d := load_mesh(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("frames", d.frames)
	m.set_shader_parameter("count", float(d.count))
	m.set_shader_parameter("picture", load(picture))
	m.set_shader_parameter("fog_color", Color(game.world.fog_color))
	m.set_shader_parameter("fog_max", game.world.fog_max)
	return game.follow_time(m)
