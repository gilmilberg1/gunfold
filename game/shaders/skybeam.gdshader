shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled;
// The beam of a ship over a city, its glow where it leaves and where it strikes, and what it breaks off. UV2.x: 0 beam, 1 glow, 2 piece, 3 spark; UV2.y: which one
uniform vec3 color : source_color = vec3(0.3, 1.0, 0.5);
uniform vec3 hot : source_color = vec3(0.9, 1.0, 0.92);
uniform vec3 chunk : source_color = vec3(0.3, 0.24, 0.18);
uniform float unit = 1.0;
uniform float game_time = 0.0;
varying flat vec2 kind;
varying flat float power;      // how strongly it burns just now
varying flat float life;
void vertex() {
	kind = UV2;
	float beat = pow(0.5 + 0.5 * sin(game_time * 2.3), 6.0);
	power = 0.80 + 0.10 * sin(game_time * 31.0) + 0.07 * sin(game_time * 47.3) + 0.45 * beat;
	life = 0.0;
	if (kind.x > 1.5) {
		float s = kind.y, rate = 0.42 + 0.35 * fract(s * 7.31), run = game_time * rate + s, turn = floor(run);
		life = fract(run);
		float r1 = fract(sin((s + turn) * 91.7) * 4375.5), r2 = fract(sin((s + turn) * 37.1) * 9137.3);
		float spark = step(2.5, kind.x), a = mix(-0.5, 3.6, r1), far = mix(46.0, 105.0, r2) * mix(0.85, 1.3, spark);
		vec2 way = vec2(cos(a), sin(a)), p = way * far * (1.0 - (1.0 - life) * (1.0 - life)) - vec2(0.0, 1.0) * 95.0 * life * life;
		float t = s * 20.0 + game_time * mix(-5.0, 5.0, r2); vec2 c = UV - 0.5;
		if (spark > 0.5) { t = atan(way.y - 1.6 * life, way.x); c *= vec2(13.0, 3.0); } else c *= vec2(5.0 + 9.0 * r1, 2.5 + 3.5 * r2);
		c = vec2(c.x * cos(t) - c.y * sin(t), c.x * sin(t) + c.y * cos(t));
		VERTEX.xy += (p + c) * unit;
	}
}
void fragment() {
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind.x < 0.5) {
		float y = abs(UV.y - 0.5) * 2.0, u = UV.x, wave = 0.5 + 0.5 * sin(u * 42.0 + game_time * 26.0);
		float wide = 0.17 + 0.03 * wave + 0.02 * sin(u * 90.0 - game_time * 60.0);
		float core = smoothstep(wide, wide * 0.35, y), halo = exp(-y * y * 9.0) - 0.0002;
		c = (mix(color, hot, core) * core + color * halo * (0.42 + 0.16 * wave)) * power;
		a = core * 0.75;
	} else if (kind.x < 1.5) {
		vec2 p = (UV - 0.5) * 2.0; float d = length(p), g = atan(p.y, p.x);
		float rays = 0.75 + 0.25 * sin(g * 7.0 + game_time * 3.0) * sin(g * 11.0 - game_time * 5.0);
		float soft = max(exp(-d * d * 7.0) - 0.0012, 0.0) * rays, heart = exp(-d * d * 60.0);
		c = (color * soft * 0.85 + hot * heart) * power * (1.0 - kind.y); a = heart * 0.6;
	} else if (kind.x < 2.5) {
		float on = smoothstep(1.0, 0.75, life); a = on; c = mix(mix(color, hot, 0.3), chunk, smoothstep(0.0, 0.30, life)) * on;
	} else {
		float y = abs(UV.y - 0.5) * 2.0; c = mix(hot, color, life) * (1.0 - life) * (1.0 - y) * 1.5; a = 0.0;
	}
	ALBEDO = c; ALPHA = a;
}
