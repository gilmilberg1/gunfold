shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
// The shadow a body throws in this light. custom: x 0 = a person or beast (painted shape), 1 = a drum; w strength
uniform sampler2D shape : filter_linear_mipmap, repeat_disable;
uniform vec2 cast = vec2(0.0);      // where the tip of a figure's shadow falls, when a low sun makes it long
varying vec2 k;
varying vec2 q;
void vertex() {
	k = vec2(INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.x);
	q = VERTEX.xz;
	if (cast.x != 0.0) { q = VERTEX.xz * 1.9; VERTEX.xz = q + cast * 0.5; q += cast * 0.5; }
	else VERTEX.xz = VERTEX.xz + vec2(0.32, -0.39) * (1.0 - k.y) + vec2(0.18, -0.24) * k.y;
}
void fragment() {
	float a;
	if (cast.x != 0.0) {
		float h = clamp(dot(q, cast) / dot(cast, cast), 0.0, 1.0);
		float d = length(q - cast * h);
		a = smoothstep(mix(0.30, 0.40, h) + k.y * 0.14, mix(0.12, 0.02, h) + k.y * 0.14, d) * mix(1.0, 0.35, h);
	} else {
		a = texture(shape, UV).a;
		if (k.y > 0.5) {
			vec2 p = q + vec2(0.18, -0.24);
			vec2 d = vec2(0.40, -0.52);
			float h = clamp(dot(p, d) / dot(d, d), 0.0, 1.0);
			a = smoothstep(0.36, 0.26, length(p - d * h));
		}
	}
	ALBEDO = vec3(0.03, 0.04, 0.07);
	ALPHA = a * k.x;
}
