shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, depth_test_disabled, cull_disabled;
// A beam lying along the road: a white heart, a coloured glow, pulses racing up it.
uniform vec3 tint : source_color = vec3(0.25, 0.85, 1.0);
uniform float power = 1.0;
uniform float game_time = 0.0;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float beat = 0.82 + 0.18 * sin(UV.y * 60.0 + game_time * 70.0);
	float heart = smoothstep(0.17 * power, 0.05, x);
	float glow = pow(1.0 - x, 2.6) * 0.75 * beat;
	float ends = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.985, UV.y);
	ALBEDO = (vec3(1.0) * heart + tint * glow) * power * ends;
}
