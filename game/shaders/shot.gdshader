shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled;
// One shot. "solid" decides whether it glows over a dark road or covers a bright one; "ball" turns the streak into a round shell with a tail.
uniform vec3 color : source_color = vec3(0.6, 0.96, 1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec2 extent = vec2(0.055, 1.0); // half width, length
uniform float solid = 0.0;
uniform float ball = 0.0;
varying vec2 q;
varying float much;
// custom: x how far it has flown (its trail is no longer than that), y how bright
void vertex() {
	q = UV * 2.0 - 1.0; much = INSTANCE_CUSTOM.y;
	float far = length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz), wide = extent.x * 5.0 * (1.0 + 0.035 * max(0.0, far - 8.0));      // never thinner than the screen can show
	float s = ball > 0.5 ? VERTEX.z * extent.y : (VERTEX.z + 0.5) * min(extent.y * 1.5, INSTANCE_CUSTOM.x / max(0.2, length(MODEL_MATRIX[0].xyz)) + 0.12) - 0.06;      // from its hot tip backwards
	VERTEX = vec3(VERTEX.x * wide, VERTEX.z * -0.25 * wide, s);
}
void fragment() {
	vec3 c; float a;
	if (ball < 0.5) {
		float t = q.y * 0.5 + 0.5, tip = smoothstep(0.0, 0.05, t), left = 1.0 - t;       // t: 0 at the tip, 1 where the trail ends
		float w = abs(q.x) / mix(0.32, 1.0, left), burn = left * left;
		float mid = smoothstep(0.40, 0.10, w) * tip * smoothstep(0.0, 0.45, left - 0.40);
		float trail = smoothstep(0.62, 0.0, w) * tip * burn;
		float halo = max(0.0, 1.0 - w); halo *= halo * tip * burn;
		float body = max(mid, trail);
		c = mix(color * (halo * 1.1 + trail * 1.0) + mix(color, core, 0.65) * mid, mix(color, core, mid) * body, solid) * much;
		a = body * solid * much;
	} else {
		vec2 r = vec2(q.x, (q.y + 0.55) * extent.y / (extent.x * 5.0));
		float d = length(r);
		float round_ = smoothstep(0.62, 0.54, d);
		float mid = smoothstep(0.42, 0.1, length(r - vec2(0.1, -0.12)));
		float tail = max(0.0, 1.0 - abs(q.x) / mix(0.34, 0.04, clamp((q.y + 0.55) / 1.5, 0.0, 1.0))) * smoothstep(-0.6, -0.4, q.y) * smoothstep(1.0, -0.4, q.y);
		float halo = max(0.0, 1.0 - d); 
		c = mix(color, core, mid) * round_ + color * tail * 0.7 * (1.0 - round_) + color * halo * halo * 0.6 * (1.0 - solid);
		a = max(round_, tail * 0.7) * solid;
	}
	ALBEDO = c;
	ALPHA = a;
}
