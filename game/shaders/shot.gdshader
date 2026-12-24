shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, cull_disabled;
uniform vec3 color : source_color = vec3(0.6, 0.96, 1.0);
uniform vec2 extent = vec2(0.055, 1.0); // half width, length
varying vec2 q;
void vertex() {
	q = UV * 2.0 - 1.0;
	VERTEX = vec3(VERTEX.x * extent.x * 5.0, VERTEX.z * -0.25 * extent.x * 5.0, VERTEX.z * extent.y);
}
void fragment() {
	float taper = mix(1.0, 0.35, smoothstep(-1.0, 1.0, q.y));
	float d = abs(q.x) / taper;
	float ends = smoothstep(1.0, 0.82, abs(q.y));
	float core = smoothstep(0.3, 0.16, d);
	float halo = max(0.0, 1.0 - d);
	ALBEDO = (color * halo * halo * 0.9 + mix(color * 1.3, vec3(1.0), 0.6) * core) * ends;
}
