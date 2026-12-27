shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// The thin threads of one puppet: from its wrists and its head up to the knot of the thick one (shaders/cord.gdshader), or to the hands of the one who holds it.
// UV.x: which thread, UV.y: how far along, UV2.x: which edge. custom: where they lead to, from its feet (x, y, z), and w its own time. colour's red: how far apart they end
uniform vec3 color : source_color = vec3(1.0, 0.22, 0.18);
uniform float game_time = 0.0;
varying float far;
varying float edge;
varying float solid;
void vertex() {
	float size = length(MODEL_MATRIX[1].xyz), k = UV.x, t = UV.y, own = INSTANCE_CUSTOM.w * 6.283;
	vec3 foot = MODEL_MATRIX[3].xyz, up = INSTANCE_CUSTOM.xyz;
	float run = game_time * 9.5 + own, limp = COLOR.g;
	vec3 a = foot + size * (k < 0.5 ? mix(vec3(-0.50, 0.90 + 0.07 * sin(run), 0.05), vec3(-0.40, 0.78, 0.05), limp) : k < 1.5 ? mix(vec3(0.50, 0.90 - 0.07 * sin(run), 0.05), vec3(0.40, 0.78, 0.05), limp) : mix(vec3(0.02, 1.44, 0.0), vec3(0.0, 1.50, 0.0), limp));
	vec3 b = foot + up + vec3((k < 0.5 ? -1.0 : k < 1.5 ? 1.0 : 0.0) * COLOR.r, 0.0, 0.0);
	vec3 p = mix(a, b, t);
	vec4 c = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0)), d = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(b, 1.0)), e = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(a, 1.0));
	vec2 way = normalize((d.xy / d.w - e.xy / e.w) * VIEWPORT_SIZE + vec2(0.0, 1e-4));
	c.xy += vec2(-way.y, way.x) * UV2.x * (1.3 + 30.0 / c.w) * (VIEWPORT_SIZE.y / 1600.0) / VIEWPORT_SIZE * c.w;
	POSITION = c; far = t; edge = UV2.x; solid = COLOR.b;
}
void fragment() {
	float bead = pow(0.5 + 0.5 * sin((1.0 - far) * 7.0 - game_time * 11.0), 5.0);
	ALBEDO = mix(color, vec3(1.0, 0.86, 0.78), (0.25 + 0.6 * bead) * (1.0 - abs(edge)));
	ALPHA = (0.62 + 0.38 * bead) * (1.0 - 0.6 * abs(edge)) * mix(0.75, 1.0, far) * solid;
}
