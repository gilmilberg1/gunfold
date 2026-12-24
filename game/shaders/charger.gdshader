shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A monster on its way: its charge comes from a picture of positions, its light and hide from a picture of the figure.
// custom: x unused, y hit flash, z phase, w step speed
uniform sampler2D frames : filter_nearest, repeat_disable;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float count = 16.0;
uniform float game_time = 0.0;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
varying vec2 k;
varying float tone;
void vertex() {
	float hit = INSTANCE_CUSTOM.y;
	float f = fract(game_time * INSTANCE_CUSTOM.w / 6.2832 + INSTANCE_CUSTOM.z) * count;
	int a = int(f), n = int(count);
	vec3 v = mix(texelFetch(frames, ivec2(VERTEX_ID, a % n), 0).xyz, texelFetch(frames, ivec2(VERTEX_ID, (a + 1) % n), 0).xyz, fract(f));
	float up = max(v.y - 0.5, 0.0);
	v.z -= hit * 0.3 * up;                 // thrown back by what hits it
	v.y -= hit * 0.06 * up;
	VERTEX = v;
	tone = 0.84 + 0.3 * fract(INSTANCE_CUSTOM.z * 7.31);
	k = vec2(hit, clamp((-(MODELVIEW_MATRIX * vec4(v, 1.0)).z - 22.0) / 75.0, 0.0, 1.0) * fog_max);
}
void fragment() { ALBEDO = mix(mix(texture(picture, UV).rgb * tone, vec3(1.0, 0.8, 0.55), k.x * k.x * 0.4), fog_color, k.y); }
