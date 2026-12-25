shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// The saw blade, flat on the road and turning so fast that its teeth smear.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform float game_time = 0.0;
void fragment() {
	vec2 q = UV - 0.5;
	vec4 t = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		float a = game_time * 26.0 + float(i) * 0.07;
		t += texture(picture, vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a)) + 0.5);
	}
	t /= 3.0;
	float r = length(q) * 2.0;
	ALBEDO = t.rgb / max(t.a, 0.05) + vec3(1.0, 0.55, 0.2) * smoothstep(0.78, 0.98, r) * 0.5;
	ALPHA = t.a;
}
