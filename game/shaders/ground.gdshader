shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never;
// soft pool under a character: rgb is light added to the road, w is how much it darkens
varying vec4 k;
varying vec2 q;
void vertex() { k = INSTANCE_CUSTOM; q = UV * 2.0 - 1.0; }
void fragment() {
	float a = max(0.0, 1.0 - dot(q, q));
	ALBEDO = k.rgb * a;
	ALPHA = k.a * a * a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
