shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
// Marks on the road. kind 0: how far a fuel truck's blast reaches; it lights up as enemies walk into it.
// kind 1: the half of the road an armoured enemy is about to charge through.
uniform float kind = 0.0;
uniform float game_time = 0.0;
uniform float radius = 4.4;
uniform float heat = 0.0;
uniform float fill = 0.0;
uniform float seen = 1.0;
uniform float ours = 0.0;                 // gold: help is coming down here, nothing to run from
void fragment() {
	if (kind < 0.5) {
		vec2 p = (UV - 0.5) * radius * 2.1;
		float r = length(p), a = atan(p.y, p.x);
		float thick = max(0.09, fwidth(r) * 1.6);          // never thinner than a few pixels, so it can be read from far away
		float edge = smoothstep(thick * 1.5, thick * 0.6, abs(r - radius + 0.16));
		float dash = smoothstep(-0.15, 0.05, sin(a * 14.0 + game_time * 1.5));
		float in_ = step(r, radius - 0.1);
		float pulse = 0.5 + 0.5 * sin(game_time * 14.0);
		vec3 c = mix(vec3(1.0, 0.62, 0.16), vec3(1.0, 0.25, 0.08), heat);
		c = mix(c, mix(vec3(1.0, 0.80, 0.22), vec3(1.0, 0.93, 0.55), heat), ours);
		ALBEDO = mix(c, vec3(1.0, 0.95, 0.8), heat * pulse * 0.6 * edge);
		ALPHA = (edge * mix(dash * 0.95, 1.0, heat) + in_ * (0.30 - 0.14 * ours + heat * (0.12 + 0.12 * pulse))) * seen;
	} else {
		vec2 e = min(UV, 1.0 - UV) * vec2(3.1, 19.0);
		float rim = smoothstep(0.12, 0.05, min(e.x, e.y));
		float down = UV.y * 19.0;
		float arrow = smoothstep(0.0, 0.08, 0.32 - abs(fract((down - abs(UV.x - 0.5) * -2.4 - game_time * 9.0) / 2.6) - 0.5) );
		float run = step(UV.y, fill);
		ALBEDO = mix(vec3(0.95, 0.12, 0.06), vec3(1.0, 0.5, 0.25), rim);
		ALPHA = clamp(rim * 0.9 + 0.16 + arrow * 0.20 + run * 0.24, 0.0, 0.9);
	}
}
