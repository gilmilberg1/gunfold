shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// The painted street. Wet road shimmers, windows blink, light runs along the rails.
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
	vec2 cell = floor(uv * vec2(46.0, 76.0));
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float blink = 1.0 - 0.75 * step(0.9, h) * step(0.55, fract(game_time * (0.12 + h * 0.3) + h * 17.0));
	c *= mix(blink, 1.0, max(on_road, step(uv.y, 0.02)));
	ALBEDO = c * (1.0 - dim);
}
