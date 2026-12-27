shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// A piece that is thrown through the air, turning in the picture's plane. custom: x how far it has turned, y how much of it is still there
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
varying float there;
void vertex() {
	float a = INSTANCE_CUSTOM.x, s = length(MODEL_MATRIX[1].xyz); there = INSTANCE_CUSTOM.y;
	vec2 v = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a)) * s;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0) + vec4(v, 0.0, 0.0));
}
void fragment() { vec4 t = texture(picture, UV); ALBEDO = t.rgb; ALPHA = t.a * there; }
