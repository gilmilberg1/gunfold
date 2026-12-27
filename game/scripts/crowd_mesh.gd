class_name CrowdMesh
extends MultiMeshInstance3D
## Many copies of one mesh, refilled every frame from one flat array.

var buf := PackedFloat32Array()
var used := 0
var cap := 0

static func make(parent: Node, mesh: Mesh, mat: Material, capacity: int) -> CrowdMesh:
	var c := CrowdMesh.new()
	c.cap = capacity
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true          # stays white; without it the phone renderer multiplies by garbage
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	c.multimesh = mm
	c.material_override = mat
	c.custom_aabb = AABB(Vector3(-8, -1, -80), Vector3(16, 14, 90))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.buf.resize(capacity * 20)
	for i in capacity:
		for k in 4:
			c.buf[i * 20 + 12 + k] = 1.0
	parent.add_child(c)
	return c

func begin() -> void:
	used = 0

## yaw_c / yaw_s: cosine and sine of the turn around the vertical axis
func put(x: float, y: float, z: float, size: float, yaw_c: float, yaw_s: float, a: float, b: float, c: float, d: float) -> void:
	if used >= cap:
		return
	var k := used * 20
	used += 1
	buf[k] = size * yaw_c; buf[k + 1] = 0.0; buf[k + 2] = size * yaw_s; buf[k + 3] = x
	buf[k + 4] = 0.0; buf[k + 5] = size; buf[k + 6] = 0.0; buf[k + 7] = y
	buf[k + 8] = -size * yaw_s; buf[k + 9] = 0.0; buf[k + 10] = size * yaw_c; buf[k + 11] = z
	buf[k + 15] = 1.0; buf[k + 16] = a; buf[k + 17] = b; buf[k + 18] = c; buf[k + 19] = d

## one that lies along a line: from its middle, `along` its whole length (its z axis), `wide` across
func aim(at: Vector3, along: Vector3, wide: float, a: float) -> void:
	if used >= cap: return
	var k := used * 20
	used += 1
	var x := Vector3(-along.z, 0, along.x).normalized() * wide
	buf[k] = x.x; buf[k + 1] = 0.0; buf[k + 2] = along.x; buf[k + 3] = at.x
	buf[k + 4] = x.y; buf[k + 5] = 1.0; buf[k + 6] = along.y; buf[k + 7] = at.y
	buf[k + 8] = x.z; buf[k + 9] = 0.0; buf[k + 10] = along.z; buf[k + 11] = at.z
	buf[k + 15] = 1.0; buf[k + 16] = a

## a line from a to b; what the other two mean is up to its shader (shaders/cord.gdshader)
func line(a: Vector3, b: Vector3, y: Vector3, z: Vector3) -> void:
	if used >= cap: return
	var k := used * 20
	used += 1
	buf[k] = b.x; buf[k + 1] = y.x; buf[k + 2] = z.x; buf[k + 3] = a.x
	buf[k + 4] = b.y; buf[k + 5] = y.y; buf[k + 6] = z.y; buf[k + 7] = a.y
	buf[k + 8] = b.z; buf[k + 9] = y.z; buf[k + 10] = z.z; buf[k + 11] = a.z

## colours the one that was put last (white: as it is)
func dye(c: Color) -> void:
	if used == 0: return
	var k := (used - 1) * 20 + 12
	buf[k] = c.r; buf[k + 1] = c.g; buf[k + 2] = c.b

## how badly the one that was put last is hurt, 0 to 1
func maim(how: float) -> void:
	if used > 0: buf[(used - 1) * 20 + 15] = 1.0 - how

func finish() -> void:
	if used > 0:
		multimesh.buffer = buf
	multimesh.visible_instance_count = used
