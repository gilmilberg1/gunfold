shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, cull_disabled, world_vertex_coords;
// a round on its way: a streak from the middle of the copy along its own z axis, turned so that its flat side meets the eye. custom.x: how bright
varying float much;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, d = MODEL_MATRIX[2].xyz, to = CAMERA_POSITION_WORLD - o;
	vec3 side = normalize(cross(d, to)) * length(MODEL_MATRIX[0].xyz);
	VERTEX = o + d * (UV.y - 0.5) + side * (UV.x - 0.5);
	much = INSTANCE_CUSTOM.x;
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0, k = smoothstep(1.0, 0.0, x) * smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALBEDO = (vec3(1.0, 0.52, 0.12) * k + vec3(1.0, 0.92, 0.7) * k * k * smoothstep(0.55, 0.0, x)) * much;
}
