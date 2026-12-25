shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A freezing river far below: broken ice adrift on dark water. Little of the water shows, so it is painted simply.
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform sampler2D floes : source_color, filter_linear_mipmap, repeat_enable;       // white plates, clear where the water shows
uniform float floe_size = 100.0;       // metres one picture covers
uniform float scroll = 0.0;
uniform float game_time = 0.0;
uniform vec3 deep : source_color = vec3(0.05, 0.2, 0.3);
uniform vec3 sky_low : source_color = vec3(0.85, 0.9, 0.9);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.8);
uniform sampler2D far_picture : source_color, filter_linear, repeat_disable;
uniform vec4 far_at = vec4(0.0);
uniform float far_tall = 0.9;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 at = vec2(wp.x, wp.z - scroll);
	vec2 a = texture(waves, at * 0.040 + game_time * vec2(0.006, 0.010)).rg - 0.5;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec3 c = mix(deep * (1.0 + 2.6 * max(a.y, 0.0)), sky_low, clamp(0.05 + dist * 0.0016 + a.x * 0.55, 0.0, 0.8));
	c += sun_color * smoothstep(0.20, 0.42, a.x + a.y) * 0.22;
	vec2 g = at / floe_size;
	vec4 ice = textureLod(floes, g + a * 0.002, max(0.0, log2(dist * 0.0105)));
	float wide = 0.5 + 0.5 * sin(g.x * 4.7 + 1.3 * sin(g.y * 3.1)) * sin(g.y * 5.3 + 1.7);          // slow light and dark patches keep the picture from showing its repeat
	c = mix(c, ice.rgb * (0.80 + 0.24 * wide), ice.a * smoothstep(-0.1, 0.25, wide));
	vec3 edge = texture(far_picture, vec2(SCREEN_UV.x * far_at.x + far_at.y, min(((SCREEN_UV.y - 0.5) * far_tall + 0.5) / far_at.z, 0.995))).rgb;
	ALBEDO = mix(c, edge, smoothstep(230.0, 430.0, dist));
}
