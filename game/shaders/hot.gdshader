shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, world_vertex_coords;
// The place where the beam eats into something: a white heart, a halo in the beam's colour, and thin rays that flicker. custom: x seed, y strength
uniform float game_time = 0.0;
varying vec2 q;
varying vec2 s;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[0].xyz);
	q = UV * 2.0 - 1.0; s = INSTANCE_CUSTOM.xy;
	VERTEX = o + (INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y) * size * (0.92 + 0.12 * sin(game_time * 47.0 + s.x * 30.0));
}
void fragment() {
	float d = length(q), a = atan(q.y, q.x);
	float rays = pow(abs(sin(a * 3.5 + s.x * 9.0 + floor(game_time * 24.0) * 1.7)), 14.0) * smoothstep(1.0, 0.15, d);
	float heart = smoothstep(0.30, 0.10, d);
	float glow = pow(max(0.0, 1.0 - d), 2.2);
	ALBEDO = (vec3(1.0, 0.98, 0.92) * heart * 1.2 + vec3(0.30, 0.85, 1.0) * glow * 0.9 + vec3(1.0, 0.62, 0.22) * (rays * 0.8 + glow * 0.25)) * s.y;
}
