shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// Large painted things that stand in the river far below; the far air lies over them, and they glow slowly from within.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D far_picture : source_color, filter_linear, repeat_disable;
uniform vec4 far_at = vec4(0.0);
uniform float far_tall = 0.9;
uniform float game_time = 0.0;
varying float hz;
void vertex() { hz = clamp((length(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) - 100.0) / 700.0, 0.0, 0.5); }
void fragment() {
	vec4 t = texture(picture, UV);
	vec3 air = texture(far_picture, vec2(SCREEN_UV.x * far_at.x + far_at.y, min(((SCREEN_UV.y - 0.5) * far_tall + 0.5) / far_at.z, 0.995))).rgb;
	ALBEDO = mix(t.rgb * (1.08 + 0.10 * sin(game_time * 1.3 + UV.x * 9.0)), air, hz);
	ALPHA = t.a;
}
