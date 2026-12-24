shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled;
// One shot. "solid" decides whether it glows over a dark road or covers a bright one; "ball" turns the streak into a round shell with a tail.
uniform vec3 color : source_color = vec3(0.6, 0.96, 1.0);
uniform vec3 core : source_color = vec3(1.0);
uniform vec2 extent = vec2(0.055, 1.0); // half width, length
uniform float solid = 0.0;
uniform float ball = 0.0;
varying vec2 q;
void vertex() {
	q = UV * 2.0 - 1.0;
	float s = VERTEX.z * extent.y;
	VERTEX = vec3(VERTEX.x * extent.x * 5.0, VERTEX.z * -0.25 * extent.x * 5.0, s);
}
void fragment() {
	vec3 c; float a;
	if (ball < 0.5) {
		float taper = mix(1.0, 0.3, smoothstep(-0.7, 1.0, q.y));
		float d = abs(q.x) / taper;
		float ends = smoothstep(1.0, 0.8, abs(q.y));
		float mid = smoothstep(0.34, 0.2, d) * ends;
		float trail = mix(1.0, smoothstep(1.0, -0.6, q.y), solid);      // a tracer burns out behind its tip
		mid *= trail;
		float body = smoothstep(0.62, 0.4, d) * ends * trail;
		float halo = max(0.0, 1.0 - d); halo *= halo * ends;
		c = mix(color * halo * 1.3 + mix(color * 1.1, core, 0.3) * mid, mix(color, core, mid) * body, solid);
		a = body * solid;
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
