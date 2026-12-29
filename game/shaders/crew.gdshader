shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_always, cull_disabled, world_vertex_coords;
// One of our men: running legs with an upper body on them that turns to where he aims (tools/crew_upper.py). Both parts are in one mesh, legs first.
// custom: x his number (and step), y recoil, z sideways lean, w glow. colour's alpha: where he aims, 0 left, 0.5 ahead, 1 right
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 up_uv[4];                    // ahead, left, right, right leaning into the shot: corner and size in the sheet
uniform vec4 up_box[4];                   // the same in metres around his belt: left, low, right, high
uniform vec4 legs_uv;
uniform vec4 legs_box;                    // metres around his feet
uniform vec2 hug[37];                     // how far each drawing reaches to either side, at the eight rows of its mesh, so that empty picture costs nothing; the legs' five rows come last
uniform vec2 belt[20];                    // where the belt is at every step
uniform float cadence = 1.5;
uniform float gait = 1.0;
uniform float game_time = 0.0;
uniform float flash = 0.0;
uniform vec3 grade = vec3(1.0);
uniform float lift = 1.0;
uniform vec3 warm = vec3(1.0);
uniform vec3 cool = vec3(1.0);
uniform vec3 rim : source_color = vec3(0.0);
varying vec2 at;                          // in the sheet
varying vec2 at2;                         // and in the pose he is turning to
varying flat vec4 cell;
varying flat vec4 cell2;
varying flat vec2 mixed;                  // how far he has turned to it; and whether this is the upper body
varying vec2 lit;                         // height, and from left to right
varying flat vec2 k;                      // flash, tone
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[1].xyz), seed = INSTANCE_CUSTOM.x, part = UV2.x;
	s *= 0.925 + 0.15 * fract(seed * 5.77);
	float beat = game_time * cadence * (0.87 + 0.26 * fract(seed * 3.7)) * max(gait, 0.001) + seed, w = 6.2832 * beat, run = mix(0.35, 1.0, gait);
	int f = min(int(fract(beat) * 20.0), 19);
	float aim = (COLOR.a - 0.5) * 2.0, hit = abs(INSTANCE_CUSTOM.y), kick = hit * hit;
	float sw = sin(w), rise = 0.05 * run * (abs(sw) - 0.5);
	vec2 b = belt[f], p; b.x += -0.020 * run * sw; b.y += rise;
	mixed = vec2(0.0, part); cell = legs_uv; cell2 = legs_uv;
	if (part < 0.5) {
		vec2 g = hug[32 + int(UV.y * 4.0 + 0.5)], c = vec2(mix(g.x, g.y, UV.x), UV.y);
		p = mix(legs_box.xw, legs_box.zy, c);
		float y = clamp(p.y / belt[f].y, 0.0, 1.2); p += vec2(-0.020 * run * sw, rise) * smoothstep(0.35, 0.95, y);
		vec2 u = (f > 9 ? vec2(float(f - 10), 1.0) : vec2(float(f), 0.0)) + clamp(c, 0.004, 0.996); at = legs_uv.xy + legs_uv.zw * u; at2 = at;
		cell = vec4(0.0, 0.0, 1.0, 1.0);
	} else {
		float side = abs(aim); int to = aim < 0.0 ? 1 : (hit > 0.35 ? 3 : 2);          // while the shot throws him he leans into it, if there is a drawing for it
		float turn = smoothstep(0.42, 0.62, side);
		int A = turn >= 1.0 ? to : 0; vec4 box = up_box[A], ub = up_uv[A], to_box = up_box[to], uc = up_uv[to];
		if (turn >= 1.0) turn = 0.0;
		int row = int(UV.y * 7.0 + 0.5); vec2 g = mix(box.xx, box.zz, hug[A * 8 + row]); vec4 all = box;
		if (turn > 0.0) { all = vec4(min(box.xy, to_box.xy), max(box.zw, to_box.zw)); g = all.xz; }
		p = vec2(mix(g.x, g.y, UV.x), mix(all.w, all.y, UV.y));
		at = ub.xy + ub.zw * vec2((p.x - box.x) / (box.z - box.x), (box.w - p.y) / (box.w - box.y));
		at2 = uc.xy + uc.zw * vec2((p.x - to_box.x) / (to_box.z - to_box.x), (to_box.w - p.y) / (to_box.w - to_box.y));
		cell = vec4(ub.xy, ub.xy + ub.zw); cell2 = vec4(uc.xy, uc.xy + uc.zw); mixed.x = turn;
		float h = clamp(p.y / 0.75, 0.0, 1.1), upper = smoothstep(0.05, 0.75, h), way = fract(seed * 11.3) > 0.5 ? 1.0 : -0.6;
		p.y += upper * 0.10 * run * sw * p.x;                                         // one shoulder after the other, against the hips
		p.x *= 1.0 + upper * (0.05 * kick - 0.035 * run * abs(cos(w)) * (1.0 - side));
		p.x += upper * (0.040 * run * sw + 0.022 * sin(game_time * (0.7 + 0.5 * fract(seed * 7.1)) + seed * 40.0));
		float still = side > 0.5 ? sign(aim) * (side - 0.8) : aim;                         // what the drawing doesn't show of his turn, he leans
		float r = still * 0.16 * h + 0.03 * run * sin(w + 0.6);
		p = vec2(p.x + p.y * r, p.y - p.x * r);
		p += kick * vec2((side > 0.5 ? -sign(aim) * 0.055 : 0.03 * way) * (0.25 + 0.75 * h), -0.035 - 0.045 * h);    // the shot pushes him away from the barrel, and down
		p += b;
	}
	p *= s;
	p.x += INSTANCE_CUSTOM.z * 0.10 * max(p.y, 0.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz, to_eye = CAMERA_POSITION_WORLD - o;
	float d = length(to_eye), near = 0.55 + 0.03 * part;
	VERTEX = o + to_eye / d * near + (right * p.x + up * p.y) * (d - near) / d;
	NORMAL = vec3(0.0, 1.0, 0.0);
	lit = vec2(p.y / (1.75 * s), p.x / (0.8 * s) + 0.5);
	k = vec2(max(INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w, flash), 0.84 + 0.25 * fract(seed * 17.31));
}
void fragment() {
	vec4 t = texture(sheet, at);
	if (mixed.x > 0.0) {          // turning: one drawing gives way to the next
		vec2 i = step(cell.xy, at) * step(at, cell.zw), j = step(cell2.xy, at2) * step(at2, cell2.zw);
		vec4 u = textureLod(sheet, at2, 0.0); t.a *= i.x * i.y; u.a *= j.x * j.y;
		float a = mix(t.a, u.a, mixed.x); t = vec4(mix(t.rgb * t.a, u.rgb * u.a, mixed.x) / max(a, 0.01), a);
	}
	if (t.a < 0.1) discard;
	vec3 c = clamp((t.rgb * grade - 0.22) * lift + 0.22, 0.0, 1.0) * k.y * mix(0.66, 1.07, smoothstep(0.08, 0.78, lit.x));
	c *= mix(warm, cool, smoothstep(0.2, 0.8, lit.y));
	if (rim.r > 0.0) c += rim * clamp(t.a - texture(sheet, at - vec2(0.0028, 0.0)).a, 0.0, 1.0) * smoothstep(0.1, 0.5, lit.x) * 0.6;
	ALBEDO = mix(c, vec3(1.0, 0.86, 0.55), k.x * 0.38);
	ALPHA = smoothstep(0.1, 0.75, t.a);
}
