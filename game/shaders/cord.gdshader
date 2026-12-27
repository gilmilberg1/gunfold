shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, world_vertex_coords;
// The thick thread on which the mothership holds a group of puppets: one line from the hole in her hull down to the knot over their heads.
// The matrix isn't a place: origin = the upper end, x = the lower end, y = (how thick above, below, how far it swings), z = (torn: 0..1, its own number, how solid)
uniform vec3 color : source_color = vec3(1.0, 0.22, 0.18);
uniform float game_time = 0.0;
varying float far;
varying float edge;
varying flat vec3 how;
varying float wide;
void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz, b = MODEL_MATRIX[0].xyz, y = MODEL_MATRIX[1].xyz; how = MODEL_MATRIX[2].xyz;
	float t = UV.x;
	vec4 c = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(a, 1.0)), d = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(b, 1.0));
	vec2 p = c.xy / c.w * VIEWPORT_SIZE, q = d.xy / d.w * VIEWPORT_SIZE, way = q - p; float len = length(way); way /= max(len, 1.0);
	vec2 side = vec2(-way.y, way.x);
	float w = mix(1.0 / c.w, 1.0 / d.w, t), z = mix(c.z / c.w, d.z / d.w, t);                // straight on the screen, and as deep as it should be
	float bow = sin(t * 3.14159) * y.z * sin(game_time * 1.3 + how.y * 5.0) * len;
	if (how.x > 0.0) bow = len * t * t * (0.55 * sin(t * 7.0 - how.x * 17.0 + how.y) * (0.35 + how.x));          // torn: the loose end whips
	wide = mix(y.x, y.y, t) * VIEWPORT_SIZE.y / 1600.0 * 4.0;
	p = mix(p, q, t) + side * (bow + UV2.x * wide);
	POSITION = vec4(p / VIEWPORT_SIZE / w, z / w, 1.0 / w);
	far = t; edge = UV2.x;
}
void fragment() {
	float e = abs(edge), core = smoothstep(0.30, 0.12, e), glow = (1.0 - e) * (1.0 - e);
	float bead = pow(0.5 + 0.5 * sin(far * 21.0 - game_time * 11.0 + how.y * 3.0), 6.0);          // what she wants runs down along it
	float strong = mix(1.15, 0.80, far);
	vec3 c = color * glow * (0.50 + 0.9 * bead) + mix(color, vec3(1.0, 0.86, 0.78), 0.45 + 0.55 * bead) * core * strong;
	float a = clamp(core * 0.9 + glow * 0.28, 0.0, 1.0) * how.z;
	if (how.x > 0.0) { float burnt = smoothstep(1.05 - how.x * 1.25, 1.25 - how.x * 1.25, far); c = mix(c, vec3(1.0, 0.72, 0.30) * (core + glow), smoothstep(0.35, 0.0, abs(far - (1.1 - how.x * 1.25)))) * (1.0 - burnt); a *= 1.0 - burnt; }
	ALBEDO = c * how.z; ALPHA = a;
}
