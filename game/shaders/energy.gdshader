shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// An energy field held between two metal posts: a honeycomb that glows towards its rim, circuit traces and a slow scan.
uniform vec3 tint : source_color = vec3(0.1, 0.5, 1.0);
uniform float hit = 0.0;
uniform float fade = 1.0;
uniform float pick = 0.5;      // 1: the squad is heading through this one
uniform float full = 0.0;      // loaded as far as it goes: a second frame closes round it
uniform float lean = 0.34;     // leans back as the figures do, so that nobody sticks through it
uniform float game_time = 0.0;
uniform vec2 span = vec2(3.0, 2.3);
varying float far;
void vertex() { VERTEX.z -= (VERTEX.y + span.y * 0.5) * lean; far = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - 44.0) / 26.0, 0.0, 1.0); }
float hexes(vec2 p) {       // distance to the nearest wall of a honeycomb cell
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5, b = mod(p + s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(g.x, dot(g, vec2(0.5, 0.8660254)));
}
void fragment() {
	vec2 m = UV * span;
	vec2 e = min(m, span - m);
	float side = min(e.x, e.y);
	float h = hexes(m * 4.6);
	float wall = smoothstep(0.09, 0.0, h);
	float rim = 1.0 - smoothstep(0.02, 0.055, side);
	float glow = exp(-side * 3.6);
	float mid = length((UV - 0.5) * vec2(1.7, 1.5));
	float scan = smoothstep(0.8, 1.0, fract(UV.y * 1.3 - game_time * 0.45));
	// two traces with their corners cut, running along the top and the foot
	float tr = min(abs(e.y - 0.17 - 0.12 * smoothstep(0.55, 0.67, e.x)), abs(e.x - 0.16) + step(0.75, e.y) * 9.0);
	float trace = smoothstep(0.018, 0.004, tr) * 0.7;
	float pulse = smoothstep(0.12, 0.0, abs(fract(m.x * 0.33 - game_time * 0.7) - 0.5)) * smoothstep(0.03, 0.0, tr);
	float light = wall * (0.12 + 0.5 * glow + 0.25 * scan) + rim * 0.9 + trace * 0.5 + pulse * 0.8 + glow * 0.30 + hit * 0.5 + (pick - 0.5) * (0.10 + rim * 0.5 + glow * 0.35);
	light += full * smoothstep(0.03, 0.0, abs(side - 0.13)) * 1.2;
	ALBEDO = mix(tint * (0.30 + 0.45 * smoothstep(1.0, 0.1, mid)), mix(tint, vec3(1.0), 0.45) * 1.12, clamp(light, 0.0, 1.0));
	ALPHA = clamp(0.60 + 0.12 * UV.y + light * 0.5, 0.0, 0.96) * fade * (1.0 - far) * mix(0.72, 1.0, pick);
}
