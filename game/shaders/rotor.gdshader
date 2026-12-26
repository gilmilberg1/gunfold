shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// a helicopter's five blades as they sweep round: each sharp in front and smeared out behind. Five, so that no two ever stand in one line

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = fract((atan(q.y, q.x) + TIME * 9.5) / 6.2832 * 5.0) / 5.0 * 6.2832;          // how far behind the front of the nearest blade
	float wide = 0.105 / max(r, 0.12);
	float blade = smoothstep(0.0, 0.02 / max(r, 0.1), a) * smoothstep(wide, wide * 0.72, a);
	float smear = exp(-a * 3.2) * 0.42 * smoothstep(0.12, 0.5, r);
	float inside = smoothstep(1.0, 0.975, r) * smoothstep(0.03, 0.07, r);
	float tip = smoothstep(0.86, 0.88, r) * smoothstep(0.965, 0.95, r);
	vec3 c = mix(vec3(0.13, 0.135, 0.14), vec3(0.40, 0.40, 0.39), smoothstep(wide * 0.45, 0.0, a));          // light along the front edge
	c = mix(c, vec3(0.92, 0.72, 0.16), tip * blade);
	float hub = smoothstep(0.075, 0.06, r);
	ALBEDO = mix(mix(vec3(0.20), c, blade), vec3(0.16, 0.165, 0.17), hub);
	ALPHA = max(hub, inside * max(blade * 0.94, max(smear, 0.07)));
}
