shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// a helicopter's two blades at speed: a faint disc and two smears of light that sweep round
uniform float game_time = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q), a = atan(q.y, q.x) + game_time * 23.0;
	float disc = smoothstep(1.0, 0.95, r) * smoothstep(0.02, 0.09, r);
	float smear = pow(abs(cos(a)), 14.0);
	float rim = smoothstep(0.86, 0.95, r) * smoothstep(1.0, 0.96, r);
	float bands = 0.5 + 0.5 * sin(r * 34.0);          // the grain of blades too fast to see
	ALBEDO = mix(vec3(0.16, 0.16, 0.17), vec3(0.88, 0.84, 0.78), smear * 0.55 + rim * 0.6 + bands * 0.10);
	ALPHA = disc * (0.44 + smear * 0.36 + rim * 0.30);
}
