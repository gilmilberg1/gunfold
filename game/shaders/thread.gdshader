shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// Threads of red light on which a puppet hangs: from its wrists and its head up out of sight, or to the hands of the one who holds it.
// UV.x: which thread, UV.y: how far along, UV2.x: which edge. custom: where they lead to, from its feet (x, y, z), and w its own time
uniform vec3 color : source_color = vec3(1.0, 0.22, 0.18);
uniform float game_time = 0.0;
varying float far;
varying float edge;
varying float held;
void vertex() {
	float size = length(MODEL_MATRIX[1].xyz), k = UV.x, t = UV.y, own = INSTANCE_CUSTOM.w * 6.283;
	vec3 foot = MODEL_MATRIX[3].xyz, up = INSTANCE_CUSTOM.xyz;
	held = up.y < 5.0 ? 1.0 : 0.0;
	float run = game_time * 9.5 + own;
	vec3 a = foot + size * (k < 0.5 ? vec3(-0.50, 0.86 + 0.05 * sin(run), 0.05) : k < 1.5 ? vec3(0.50, 0.86 - 0.05 * sin(run), 0.05) : vec3(0.02, 1.42, 0.0));
	vec3 b = foot + up + vec3((k - 1.0) * mix(0.30, 0.55, held) + 0.25 * sin(game_time * 1.7 + own + k), 0.0, 0.0);
	vec3 p = mix(a, b, t); p.x += sin(t * 3.14159) * 0.10 * sin(game_time * 3.1 + own + k * 2.0);
	vec4 c = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0)), d = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(b, 1.0)), e = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(a, 1.0));
	vec2 way = normalize((d.xy / d.w - e.xy / e.w) * VIEWPORT_SIZE + vec2(0.0, 1e-4));
	c.xy += vec2(-way.y, way.x) * UV2.x * (1.5 + 14.0 / c.w) / VIEWPORT_SIZE * c.w;
	POSITION = c; far = t; edge = UV2.x;
}
void fragment() {
	float pulse = 0.72 + 0.28 * sin(far * 16.0 - game_time * 9.0);
	ALBEDO = mix(color, vec3(1.0, 0.80, 0.72), 0.45 * (1.0 - abs(edge)));
	ALPHA = pulse * (1.0 - 0.55 * abs(edge)) * mix((1.0 - far) * (1.0 - far) * 0.95, 0.85, held);
}
