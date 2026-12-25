shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A river of lava far below: dark plates adrift with fire between them. It takes the place of the water.
uniform sampler2D lava : filter_linear_mipmap_anisotropic, repeat_enable;       // red the crust, green the heat, blue large patches
uniform float size = 120.0;           // metres one picture covers
uniform float scroll = 0.0;
uniform float game_time = 0.0;
uniform vec3 crust : source_color = vec3(0.16, 0.10, 0.10);
uniform vec3 glow : source_color = vec3(1.0, 0.30, 0.04);
uniform vec3 core : source_color = vec3(1.0, 0.80, 0.32);
uniform sampler2D far_picture : source_color, filter_linear, repeat_disable;
uniform vec4 far_at = vec4(0.0);
uniform float far_tall = 0.9;
uniform vec3 horizon : source_color = vec3(0.6, 0.3, 0.2);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = vec2(wp.x, wp.z - scroll) / size;
	vec3 t = texture(lava, g + vec2(0.0, game_time * 0.0045)).rgb;
	float breath = 0.82 + 0.26 * sin(game_time * 0.9 + t.b * 19.0);
	float h = t.g * breath;
	vec3 c = crust * (0.35 + 2.1 * t.r) + glow * (0.10 + 0.16 * t.b);
	c = mix(c, glow * 1.05, smoothstep(0.14, 0.55, h));
	c = mix(c, core, smoothstep(0.62, 1.05, h));
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec3 edge = far_at.w > 0.5 ? texture(far_picture, vec2(SCREEN_UV.x * far_at.x + far_at.y, min(((SCREEN_UV.y - 0.5) * far_tall + 0.5) / far_at.z, 0.995))).rgb : horizon;
	ALBEDO = mix(c, edge, smoothstep(200.0, 430.0, dist));
}
