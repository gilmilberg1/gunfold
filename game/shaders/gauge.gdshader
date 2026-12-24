shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled;
// The fuel sign over a truck: a drop and three blocks that go out one by one as it is hit.
uniform float left = 3.0;
uniform float seen = 1.0;
float box(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
void vertex() {
	mat4 m = MODELVIEW_MATRIX;
	m[0].xyz = vec3(1.0, 0.0, 0.0); m[1].xyz = vec3(0.0, 1.0, 0.0); m[2].xyz = vec3(0.0, 0.0, 1.0);
	MODELVIEW_MATRIX = m;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.9, 0.72);
	float plate = box(p, vec2(0.92, 0.33), 0.09);
	vec3 c = mix(vec3(0.05, 0.06, 0.07), vec3(1.0, 0.62, 0.14), smoothstep(-0.045, -0.03, plate));
	float a = smoothstep(0.01, -0.01, plate);
	vec2 q = p - vec2(-0.62, 0.05);                 // the drop: a circle drawn up to a point
	float drop = length(q) - 0.15;
	if (q.y < 0.0) drop = max(abs(q.x) - 0.15 * (1.0 + q.y / 0.30), -q.y - 0.30);
	c = mix(c, vec3(1.0, 0.62, 0.14), smoothstep(0.01, -0.01, drop));
	for (int i = 0; i < 3; i++) {
		float b = box(p - vec2(-0.20 + 0.40 * float(i), 0.0), vec2(0.155, 0.20), 0.03);
		vec3 on = mix(vec3(0.17, 0.18, 0.19), vec3(1.0, 0.36, 0.10), step(float(i) + 0.5, left));
		c = mix(c, on, smoothstep(0.01, -0.01, b));
	}
	ALBEDO = c;
	ALPHA = a * 0.94 * seen;
}
