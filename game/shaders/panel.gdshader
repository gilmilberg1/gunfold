shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled;
// The glass of a multiplier gate. It fills with light as shots land.
global uniform float game_time;
uniform vec3 color : source_color = vec3(0.1, 0.62, 1.0);
uniform float fill = 0.0;
uniform float flash = 0.0;
varying vec2 uv;
void vertex() { uv = UV; }
void fragment() {
	float y = 1.0 - uv.y;
	float wave = 0.012 * sin(uv.x * 22.0 + game_time * 6.0);
	float full = smoothstep(fill + wave + 0.01, fill + wave - 0.01, y);
	float line_ = smoothstep(0.03, 0.0, abs(y - fill - wave)) * step(0.004, fill);
	float edge = max(smoothstep(0.03, 0.0, min(uv.x, 1.0 - uv.x)), smoothstep(0.035, 0.0, min(uv.y, 1.0 - uv.y)));
	float sheen = smoothstep(0.1, 0.0, abs(fract(uv.x * 0.6 + uv.y * 0.35 - game_time * 0.22) - 0.5)) * 0.12;
	vec3 c = color * (0.32 + 0.35 * full) + color * edge * 0.6 + sheen + vec3(0.8, 1.0, 1.0) * line_ + flash * 0.35;
	ALBEDO = c;
	ALPHA = 0.42 + 0.2 * full;
	PREMUL_ALPHA_FACTOR = 1.0;
}
