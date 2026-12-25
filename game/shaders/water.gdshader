shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Open water far below: two drifting layers of waves tilt a sky reflection over a deep colour, with sun glitter.
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform float scroll = 0.0;
uniform float game_time = 0.0;
uniform vec3 deep : source_color = vec3(0.05, 0.2, 0.3);
uniform vec3 sky_low : source_color = vec3(0.85, 0.9, 0.9);
uniform vec3 sky_high : source_color = vec3(0.4, 0.6, 0.8);
uniform float rough = 1.0;
uniform vec3 sun_dir = vec3(-0.35, 0.42, -0.84);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.8);
uniform float sun_wide = 90.0;
uniform float sun_much = 0.9;
uniform sampler2D far_picture : source_color, filter_linear, repeat_disable;
uniform vec4 far_at = vec4(0.0);       // how to find the far picture's waterline on the screen: scale, offset, share of the view it covers, on
uniform float far_tall = 0.9;
uniform vec3 horizon : source_color = vec3(0.6, 0.75, 0.8);
uniform sampler2D floes : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_transparent;       // ice adrift on it; none in the warm worlds
uniform float floe_size = 0.0;         // metres one floe picture covers, 0 for open water
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = vec2(wp.x, wp.z - scroll) * 0.021;
	vec2 a = texture(waves, q + game_time * vec2(0.006, 0.009)).rg - 0.5;
	vec2 b = a.yx;
	if (floe_size <= 0.0) b = texture(waves, q * 2.7 + game_time * vec2(-0.013, 0.012)).rg - 0.5;          // between floes one layer of waves is enough
	vec3 to_eye = CAMERA_POSITION_WORLD - wp;
	float dist = length(to_eye);
	to_eye /= dist;
	float calm = 1.0 / (1.0 + dist * 0.012);
	vec3 n = normalize(vec3((a.x + b.x * 0.7) * rough * calm, 1.0, (a.y + b.y * 0.7) * rough * calm));
	float f = 0.03 + 0.97 * pow(1.0 - max(dot(n, to_eye), 0.0), 5.0);
	vec3 r = reflect(-to_eye, n);
	vec3 c = mix(deep * (1.0 + 2.2 * max(a.y + b.y, 0.0)), mix(sky_low, sky_high, clamp(r.y * 1.6, 0.0, 1.0)), clamp(f * 1.6, 0.0, 1.0));
	float sun = pow(max(dot(r, normalize(sun_dir)), 0.0), sun_wide);
	c += sun_color * sun * sun_much;
	if (floe_size > 0.0) {
		vec2 g = vec2(wp.x, wp.z - scroll) / floe_size;
		vec4 ice = texture(floes, g + (a + b) * 0.0015);
		float wide = 0.5 + 0.5 * sin(g.x * 4.7 + 1.3 * sin(g.y * 3.1)) * sin(g.y * 5.3 + 1.7);          // slow light and dark patches keep the picture from showing its repeat
		float lit = 0.80 + 0.24 * wide + 0.5 * sun;
		c = mix(c, ice.rgb * lit, ice.a * smoothstep(-0.1, 0.25, wide));
	}
	vec3 edge = far_at.w > 0.5 ? texture(far_picture, vec2(SCREEN_UV.x * far_at.x + far_at.y, min(((SCREEN_UV.y - 0.5) * far_tall + 0.5) / far_at.z, 0.995))).rgb : horizon;
	ALBEDO = mix(c, edge, far_at.w > 0.5 ? smoothstep(230.0, 430.0, dist) : smoothstep(150.0, 1150.0, dist));
}
