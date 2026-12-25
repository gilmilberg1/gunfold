shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
// What a demon of fire leaves on the road. fill 0..1: the place is marked while his embers roll there; then it burns, life 1..0 until it is black.
uniform sampler2D lava : filter_linear_mipmap, repeat_enable;
uniform float game_time = 0.0;
uniform float fill = 0.0;
uniform float life = 0.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.3;
	float a = atan(p.y, p.x), r = length(p);
	vec3 t = texture(lava, UV * 0.46 + seed + vec2(game_time * 0.006, 0.0)).rgb;
	float rough = 0.91 + 0.035 * sin(a * 3.0 + seed * 40.0) + 0.03 * sin(a * 5.0 - seed * 23.0) + 0.02 * sin(a * 11.0 + seed * 61.0) + 0.05 * (t.r - 0.35);
	float in_ = smoothstep(rough, rough - 0.10, r);
	float ring = smoothstep(0.13, 0.05, abs(r - rough + 0.03));
	float beat = 0.5 + 0.5 * sin(game_time * 15.0);
	if (life <= 0.0) {
		float reach = smoothstep(fill * 1.02, fill * 1.02 - 0.06, r / rough);
		ALBEDO = mix(vec3(1.0, 0.16, 0.04), vec3(1.0, 0.72, 0.30), ring * (0.35 + 0.5 * beat));
		ALPHA = clamp(ring * 0.95 + in_ * (0.16 + 0.34 * reach), 0.0, 0.95);
	} else {
		float cool = smoothstep(0.0, 0.28, life);
		float h = clamp(t.g * 1.05 + 0.20 + 0.10 * sin(game_time * 5.0 + t.b * 25.0) - 0.45 * r * r, 0.0, 1.2) * cool;
		vec3 c = mix(vec3(0.07, 0.045, 0.04) + 0.12 * t.r, vec3(1.0, 0.27, 0.03), smoothstep(0.10, 0.45, h));
		c = mix(c, vec3(1.0, 0.86, 0.42), smoothstep(0.55, 1.0, h));
		c = mix(c, vec3(1.0, 0.55, 0.16), ring * cool * (0.6 + 0.4 * beat));
		ALBEDO = c;
		ALPHA = max(in_ * 0.96, ring * cool) * smoothstep(0.0, 0.10, life);
	}
}
