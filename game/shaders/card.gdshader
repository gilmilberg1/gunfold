shader_type spatial;
//BREAK
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_always, cull_disabled, world_vertex_coords;
// A figure drawn from a filmed run: one flat card that always faces the camera, playing its own frame of the sheet.
// custom for a fighter: x phase, y recoil, z sideways lean, w glow. for a beast: x unused, y hit, z phase, w step speed
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(10.0, 2.0);
uniform float count = 20.0;
uniform vec2 extent = vec2(0.9, 1.7);     // metres the frame covers
uniform float foot = 0.9;                 // where in the frame, from the top, the figure stands
uniform float beast = 0.0;
uniform float cadence = 1.9;              // whole strides a second
uniform float gait = 1.0;
uniform float both = 0.0;                 // 1: the sheet holds half a stride, the other half is the same turned over
uniform float first = 1.0;                // of a fall: the first and last picture shown, and how fast
uniform float last = 8.0;
uniform float rate = 15.0;
uniform float once = 0.0;                 // 1: the sheet is a fall, played through once by INSTANCE_CUSTOM.x
uniform float broken = 0.0;               // 1: a strong one coming apart (scripts/wrecks.gd): six steps hurt, six nearly done for, eight of its fall. alpha says which: 0.75, 0.5, 0.25
uniform float flash = 0.0;
uniform float brittle = 0.0;              // 1: made of ice or stone. It doesn't burn away, it breaks and the pieces fly apart
uniform vec3 edge_glow : source_color = vec3(1.0, 0.55, 0.14);
uniform float game_time = 0.0;
uniform vec3 grade = vec3(1.0);
uniform float lift = 1.0;                 // contrast
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.6;
uniform float fog_from = 24.0;
uniform float fog_reach = 75.0;
uniform vec2 core_at = vec2(-1.0);          // the armoured one's burning heart: where on the figure
uniform float core = 1.0;                   // and how hot: low behind his guard, high when it can be hurt
uniform float alive = 0.0;                  // 1: one of ours. His body works while he runs and fires: it rises and sinks, the shoulders swing against the hips, every shot throws him back. alpha: which way he aims
uniform float sway = 0.0;                   // one that walks on many legs: its body leans from side to side over its feet, and sinks at every step
uniform float hover = 0.0;                  // it floats this high, rising and sinking slowly
uniform vec3 set_low = vec3(0.60, 0.63, 0.68);   // the colour of one that stands locked, stone or steel: dark and bright
uniform vec3 set_high = vec3(1.0, 1.0, 1.02);
uniform vec3 wound_glow : source_color = vec3(1.0, 0.55, 0.14);   // what shines out of the cracks of one that is badly hurt
uniform float born = 0.0;                   // beyond this distance figures shrink to nothing, so that nobody pops up
uniform vec3 warm = vec3(1.0);              // light from the left of the picture
uniform vec3 cool = vec3(1.0);              // shade on its right
uniform vec3 rim : source_color = vec3(0.0); // a thin edge of sun
varying vec3 k;      // flash, haze, tone
varying vec2 q;
varying float high;
varying float across;
varying vec3 tint;
varying float rock;       // a beast that stands still as stone
varying vec2 wound;      // how badly it is hurt, and a number of its own
varying float veil;       // the heap fades away
varying float gone;       // a beast that was hit for the last time: 0..1
vec2 toss(vec2 c) { vec3 p = fract(vec3(c.xyx) * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.xx + p.yz) * p.zy); }      // two random numbers for a cell, without a sine
float lump(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1.0, 0.0), vec2(12.9, 78.2)), dot(i + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(i + vec2(1.0), vec2(12.9, 78.2)))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[1].xyz);
	float seed = mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z, beast);
	tint = COLOR.rgb;
	float speed = mix(cadence * mix(0.94 + 0.12 * fract(seed * 3.7), 0.87 + 0.26 * fract(seed * 3.7), alive), INSTANCE_CUSTOM.w / 6.2832, beast);
	float f = floor(fract(game_time * speed * max(gait, 0.001) + seed) * count * (1.0 + both));
	bool turned = f >= count; if (turned) f -= count;
	if (once > 0.5) { f = min(last, first + floor(INSTANCE_CUSTOM.x * rate)); turned = false; }      // pictures that lie flat with the arms spread are never shown: it is gone before
	float down = 0.0; veil = 1.0;
	if (broken > 0.5) {
		float state = floor((1.0 - COLOR.a) * 4.0 + 0.5), t = INSTANCE_CUSTOM.x;
		turned = false;
		if (state < 2.5) f = floor(fract(game_time * speed + seed) * 6.0) + 6.0 * max(0.0, state - 1.0);
		else { f = t < 0.17 ? 12.0 : min(19.0, 13.0 + floor((t - 0.17) / 0.062)); down = smoothstep(0.17, 0.42, t); veil = 1.0 - smoothstep(1.3, 1.75, t); }
	}
	s *= mix(0.95 + 0.1 * fract(seed * 5.77), 0.925 + 0.15 * fract(seed * 5.77), alive);
	vec2 c = UV;                                   // 0..1, from the top left of the frame
	vec2 p = vec2(c.x - 0.5, foot - c.y) * extent * s;
	if (beast > 0.5 && (fract(seed * 9.13) > 0.5) != turned) c.x = 1.0 - c.x;       // half of them lead with the other arm
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz, to = CAMERA_POSITION_WORLD - o;
	float hit = abs(INSTANCE_CUSTOM.y);            // its sign says to which side a beast is thrown
	wound = vec2(beast * clamp(1.0 - COLOR.a, 0.0, 1.0) * (1.0 - broken), seed * 40.0);
	gone = beast * INSTANCE_CUSTOM.x * (1.0 - broken);
	rock = (beast > 0.5 && gone <= 0.0 && INSTANCE_CUSTOM.w < 0.01 && !(broken > 0.5 && COLOR.a < 0.3)) ? 1.0 : 0.0;
	if (once > 0.5) { p.y += sin(min(gone * 1.9, 1.0) * 3.1416) * 0.30 * s; gone = max(0.001, (gone - 0.46) * 1.85); }      // a short flight, drawn; embers only once it lies
	else if (gone > 0.0) {               // thrown off its feet
		float turn = (fract(seed * 7.7) > 0.5 ? 1.0 : -1.0) * gone * (0.5 + 0.7 * fract(seed * 3.1));
		p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
		p.y += sin(gone * 3.1416) * 0.45 * s;
	}
	p.x += mix(INSTANCE_CUSTOM.z * 0.10, 0.0, beast) * max(p.y, 0.0);
	p.x += beast * INSTANCE_CUSTOM.y * 0.17 * max(p.y, 0.0);
	p.y -= hit * mix(0.05, 0.08, beast) * p.y;
	if (alive > 0.5) {
		float w = 6.2832 * (game_time * speed * max(gait, 0.001) + seed), y = clamp(foot - c.y, 0.0, 1.0) / foot, x = p.x / s;
		float upper = smoothstep(0.42, 0.78, y), hips = smoothstep(0.20, 0.48, y) * (1.0 - upper), run = mix(0.45, 1.0, gait);
		float aim = (COLOR.a - 0.5) * 2.0, kick = hit * hit;
		p.y += s * run * (0.078 * (abs(sin(w)) - 0.5) * smoothstep(0.10, 0.50, y) + 0.095 * sin(w) * x * 2.0 * upper);          // up and down with each step, one shoulder after the other
		p.x += s * (run * sin(w) * (0.046 * upper - 0.024 * hips) + 0.030 * upper * sin(game_time * (0.7 + 0.5 * fract(seed * 7.1)) + seed * 40.0) + aim * (0.15 * upper + 0.04 * hips) * y);
		p.x += s * upper * x * (0.07 * kick - 0.10 * abs(aim));          // squared up against the blow; narrower when he turns away
		p.y -= s * upper * (0.085 * kick + 0.10 * kick * x);
		p.x += s * upper * 0.045 * kick * (fract(seed * 11.3) > 0.5 ? 1.0 : -0.6);
	}
	if (broken > 0.5 && COLOR.a < 0.3 && INSTANCE_CUSTOM.x < 0.17) p.x += 0.02 * s * sin(INSTANCE_CUSTOM.x * 150.0);          // it trembles before it gives way
	else if (sway > 0.0 && down <= 0.0) { float w = 6.2832 * (game_time * speed * max(gait, 0.001) + seed); p.x += sin(w) * sway * p.y; p.y *= 1.0 - 0.35 * sway * cos(w * 2.0); }
	if (hover > 0.0) p.y += (hover + 0.10 * sin(game_time * 1.9 + seed)) * s * (1.0 - down * down);
	o.z += mix(hit * 0.07, -hit * 0.22, beast);
	float d = length(to), near = 0.55;             // a little closer to the eye, so that feet don't sink in the road
	VERTEX = o + to / d * near + (right * p.x + up * p.y) * (d - near) / d;
	if (born > 0.0) VERTEX = mix(VERTEX, o, smoothstep(born, born + 9.0, d));
	NORMAL = vec3(0.0, 1.0, 0.0);
	high = 1.0 - UV.y; across = UV.x;
	q = (vec2(mod(f, grid.x), floor(f / grid.x)) + clamp(c, 0.004, 0.996)) / grid;
	k = vec3(mix(max(INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w, flash), min(1.4, hit * hit * 1.7), beast), mix(0.0, clamp((d - fog_from) / fog_reach, 0.0, 1.0) * fog_max, beast), mix(0.93 + 0.14 * fract(seed * 17.31), 0.84 + 0.25 * fract(seed * 17.31), alive));
}
void fragment() {
	vec2 at = q;
	float crack = 0.0;
#ifdef BREAK
	if (gone > 0.0 && brittle > 0.5) {           // every piece keeps its own bit of the picture and drifts away with it, shrinking
		vec2 g = UV * vec2(5.0, 7.0), home = vec2(0.0); float best = 9.0, next = 9.0;
		float open = gone * 0.9;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 c = floor(g) + vec2(float(x), float(y));
			vec2 r = toss(c);
			vec2 way = (c + 0.5 - vec2(2.5, 3.2)) * 0.28 + (r - 0.5) * 0.9;
			vec2 p = c + 0.2 + 0.6 * r + way * open - vec2(0.0, (0.9 - 1.6 * gone) * open);
			float d = length(g - p);
			if (d < best) { next = best; best = d; home = p - (c + 0.2 + 0.6 * r); } else if (d < next) next = d;
		}
		if (best > 0.72 * (1.0 - gone * gone)) discard;
		crack = smoothstep(0.16, 0.02, next - best) * smoothstep(0.0, 0.1, gone);
		vec2 u = clamp(UV - home / vec2(5.0, 7.0), 0.004, 0.996);
		at = q + (u - clamp(UV, 0.004, 0.996)) * vec2(sign(dFdx(q.x) * dFdx(UV.x) + 1e-9), 1.0) / grid;
	}
#else
	if (gone > 0.0 && brittle > 0.5) {           // the many and the far ones: the same idea without looking at the neighbouring pieces
		vec2 g = abs(fract(UV * vec2(5.0, 7.0)) - 0.5) * 2.0; float e = max(g.x, g.y) - (1.0 - gone * gone);
		if (e > 0.0) discard;
		crack = smoothstep(-0.25, 0.0, e) * smoothstep(0.0, 0.1, gone);
	}
#endif
	vec4 t = texture(sheet, at);
	if (t.a < 0.1) discard;
	float ember = 0.0;
	if (gone > 0.0 && brittle < 0.5) {
		float l = lump(UV * vec2(9.0, 14.0)) * 0.7 + lump(UV * vec2(23.0, 35.0)) * 0.3 - gone * 1.15 + 0.12;
		if (l < 0.0) discard;
		ember = smoothstep(0.16, 0.0, l);
	}
	vec3 c = clamp((t.rgb * grade - 0.22) * lift + 0.22, 0.0, 1.0) * k.z * mix(0.66, 1.07, smoothstep(0.08, 0.78, high));      // darker towards the feet, so one stands out from the next
	if (rock > 0.5) {
		float v = dot(c, vec3(0.46, 0.26, 0.28));          // its own green light goes out
		c = mix(set_low, set_high, smoothstep(0.05, 0.62, v)) * (0.42 + 1.05 * v);
	}
	c *= tint;
	c *= mix(warm, cool, smoothstep(0.25, 0.75, across));
	if (wound.x > 0.02 && gone <= 0.0) {         // the hide has cracked, and what it is made of shines through
		vec2 g = (UV + 0.03 * vec2(lump(UV * 17.0), lump(UV * 17.0 + 5.0))) * vec2(4.6, 6.0) + wound.y;
		float best = 9.0, next = 9.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 i = floor(g) + vec2(float(x), float(y));
			float d = length(g - i - 0.1 - 0.8 * toss(i));
			if (d < best) { next = best; best = d; } else if (d < next) next = d;
		}
		float open = smoothstep(0.80 - 0.50 * wound.x, 0.62 - 0.50 * wound.x, lump(UV * 4.0 + wound.y));
		float wide = (0.03 + 0.055 * wound.x) * open;
		c *= 1.0 - 0.7 * smoothstep(wide * 3.0 + 0.001, wide, next - best) * open;
		c = mix(c, wound_glow * (1.2 + 0.35 * sin(game_time * 7.0 + wound.y)) + 0.25, smoothstep(wide + 0.001, wide * 0.35, next - best) * open);
	}
	if (rim.r > 0.0) c += rim * clamp(t.a - texture(sheet, q - vec2(0.028, -0.006) / grid).a, 0.0, 1.0) * smoothstep(0.1, 0.5, high) * 0.6;
	ALBEDO = mix(mix(c, mix(vec3(1.0, 0.86, 0.55), vec3(0.72, 0.96, 1.0), brittle), clamp(k.x, 0.0, 1.4) * 0.38), fog_color, k.y);
	if (core_at.x > 0.0) {
		float on = smoothstep(0.075, 0.035, length(UV - core_at)) * smoothstep(0.25, 0.5, t.r - t.b * 0.6);
		ALBEDO *= mix(1.0, core, on);
		ALBEDO += vec3(1.0, 0.45, 0.1) * max(core - 1.0, 0.0) * 1.3 * smoothstep(0.20, 0.0, length(UV - core_at));
	}
	if (gone > 0.0) ALBEDO = brittle > 0.5 ? mix(ALBEDO, edge_glow, crack * 0.8 + 0.25 * smoothstep(0.25, 0.0, gone)) : mix(ALBEDO * (1.0 - 0.45 * gone), edge_glow, ember);
	ALPHA = smoothstep(0.1, 0.75, t.a) * veil;
}
