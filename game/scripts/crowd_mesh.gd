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
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	c.multimesh = mm
	c.material_override = mat
	c.custom_aabb = AABB(Vector3(-8, -1, -80), Vector3(16, 14, 90))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.buf.resize(capacity * 16)
	parent.add_child(c)
	return c

func begin() -> void:
	used = 0

## yaw_c / yaw_s: cosine and sine of the turn around the vertical axis
func put(x: float, y: float, z: float, size: float, yaw_c: float, yaw_s: float, a: float, b: float, c: float, d: float) -> void:
	if used >= cap:
		return
	var k := used * 16
	used += 1
	buf[k] = size * yaw_c; buf[k + 1] = 0.0; buf[k + 2] = size * yaw_s; buf[k + 3] = x
	buf[k + 4] = 0.0; buf[k + 5] = size; buf[k + 6] = 0.0; buf[k + 7] = y
	buf[k + 8] = -size * yaw_s; buf[k + 9] = 0.0; buf[k + 10] = size * yaw_c; buf[k + 11] = z
	buf[k + 12] = a; buf[k + 13] = b; buf[k + 14] = c; buf[k + 15] = d

func finish() -> void:
	if used > 0:
		multimesh.buffer = buf
	multimesh.visible_instance_count = used
