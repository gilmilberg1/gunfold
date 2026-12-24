shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// One of the squad: its run comes from a picture of positions, its light and cloth from a picture of the figure.
// custom: x phase, y recoil, z sideways lean, w spawn glow
uniform sampler2D frames : filter_nearest, repeat_disable;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float count = 16.0;
uniform float game_time = 0.0;
uniform float cadence = 1.55;    // strides a second
uniform float gait = 1.0;        // 1 running, 0 standing and firing
uniform float kick = 0.0;        // how far recoil pushes it back; only the weapon has it
uniform float flash = 0.0;
varying float g;
varying float tone;
void vertex() {
	float f = fract(game_time * cadence + INSTANCE_CUSTOM.x) * count;
	int a = int(f), n = int(count);
	vec3 v = mix(texelFetch(frames, ivec2(VERTEX_ID, a % n), 0).xyz, texelFetch(frames, ivec2(VERTEX_ID, (a + 1) % n), 0).xyz, fract(f));
	v = mix(texelFetch(frames, ivec2(VERTEX_ID, n), 0).xyz, v, gait);
	v.z += INSTANCE_CUSTOM.y * kick;
	v.x += INSTANCE_CUSTOM.z * v.y * 0.16;
	VERTEX = v * (0.96 + 0.08 * fract(INSTANCE_CUSTOM.x * 5.77));
	tone = (0.92 + 0.16 * fract(INSTANCE_CUSTOM.x * 17.31)) * mix(0.84, 1.2, smoothstep(0.5, 1.75, v.y));      // lighter on top, so one stands out from the next
	g = max(INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w, flash);
}
void fragment() { ALBEDO = mix(texture(picture, UV).rgb * tone, vec3(1.0, 0.86, 0.55), g * 0.32); }
