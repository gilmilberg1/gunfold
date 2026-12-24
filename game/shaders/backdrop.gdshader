shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// The painted street. The wet road shimmers and light runs along the rails.
global uniform float game_time;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec4 road = vec4(0.5, 0.19, 0.06, 0.58); // centre x, top v, half width at top, half width at bottom
uniform float dim = 0.0;
varying vec2 uv;
void vertex() { uv = UV; }
void fragment() {
	float f = clamp((uv.y - road.y) / (1.0 - road.y), 0.0, 1.0);
	float hw = mix(road.z, road.w, f);
	float on_road = step(road.y, uv.y) * step(abs(uv.x - road.x), hw * 0.9);
	float w = sin(uv.y * 150.0 / (0.4 + f) + game_time * 1.7) * sin(uv.x * 34.0 + game_time * 0.8);
	vec3 c = texture(picture, uv + vec2(w * 0.0035 * f, 0.0) * on_road).rgb;
	// light runs down both rails towards the player
	float rail = smoothstep(0.86, 0.95, abs(uv.x - road.x) / hw) * smoothstep(1.22, 1.08, abs(uv.x - road.x) / hw) * step(road.y, uv.y);
	float run = pow(0.5 + 0.5 * sin(6.0 / (f + 0.12) + game_time * 5.0), 8.0);
	c += c * rail * run * 1.6;
	ALBEDO = c * (1.0 - dim);
}
