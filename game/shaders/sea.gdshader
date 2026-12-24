shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// Foam lines sliding past far below the bridge.
uniform float scroll = 0.0;
uniform float game_time = 0.0;
uniform vec3 foam : source_color = vec3(1.0);
varying vec3 p;
varying float vz;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vz = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	vec2 q = vec2(p.x, p.z - scroll) * 0.32;
	q += vec2(sin(q.y * 1.7 + game_time * 0.7), sin(q.x * 2.1 - game_time * 0.5)) * 0.45;
	float w = sin(q.x * 2.3 + sin(q.y * 1.3)) * sin(q.y * 2.9 + sin(q.x * 1.9) * 1.4);
	float f = smoothstep(0.55, 0.62, w) * (1.0 - smoothstep(0.72, 0.8, w));
	ALBEDO = foam;
	ALPHA = f * 0.5 * clamp(1.0 + (vz + 20.0) / 50.0, 0.0, 1.0);
}
