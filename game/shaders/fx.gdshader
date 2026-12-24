shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, world_vertex_coords;
// One quad per effect; everything it does follows from when it was born.
// custom: x birth (on an 8 second dial), y life, z seed, w kind (0 flash, 1 splat, 2 ring, 3 glow, 4 warning circle)
uniform float game_time = 0.0;
uniform float road_speed = 0.0; // marks on the ground ride along with it
uniform float solid = 0.0;      // 1 on a bright road, where light alone would not show
uniform float sharp = 0.0;      // small ragged muzzle flames and flying sparks in place of round blots
varying vec2 q;
varying vec3 col;
varying vec4 k; // age 0..1, kind, seed, size
void vertex() {
	float age = mod(game_time - INSTANCE_CUSTOM.x * 8.0, 8.0) / INSTANCE_CUSTOM.y;
	float kind = INSTANCE_CUSTOM.w;
	q = UV * 2.0 - 1.0;
	col = COLOR.rgb;
	vec3 o = MODEL_MATRIX[3].xyz;
	if (kind > 0.5 && kind < 2.5) { o.z += age * INSTANCE_CUSTOM.y * road_speed; }
	float s = length(MODEL_MATRIX[0].xyz);
	if (age < 0.0 || age >= 1.0) { s = 0.0; }
	float grow = 1.0;
	if (kind < 0.5) { grow = 0.7 + 0.6 * age; }
	else if (kind < 1.5) { grow = 0.45 + 0.55 * min(1.0, age * 9.0); }
	else if (kind < 2.5) { grow = 0.15 + 0.85 * sqrt(age); }
	else if (kind > 5.5) { grow = 0.35 + 0.75 * pow(age, 0.35); o.y += age * 0.8; }
	else if (kind > 4.5) { grow = 0.45 + 0.7 * sqrt(age); o.y += age * 0.7; o.z += age * INSTANCE_CUSTOM.y * road_speed; }
	vec2 p = q * s * grow;
	if ((kind > 0.5 && kind < 2.5) || (kind > 3.5 && kind < 4.5)) { VERTEX = o + vec3(p.x, 0.0, p.y); }
	else { VERTEX = o + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y; }
	if (kind > 5.5 || (kind > 2.5 && kind < 3.5)) { vec3 to = CAMERA_POSITION_WORLD - VERTEX; VERTEX += normalize(to) * min(s * 1.3, length(to) * 0.3); }      // in front of the road it would otherwise sink into
	k = vec4(age, kind, INSTANCE_CUSTOM.z, s);
	if (sharp > 0.5 && kind > 1.5 && kind < 2.5) col *= vec3(1.0, 0.80, 0.60);
}
void fragment() {
	float r = length(q);
	float a = atan(q.y, q.x);
	float left = 1.0 - k.x;
	vec3 c = vec3(0.0);
	float al = 0.0;
	if (k.y < 0.5 && sharp > 0.5) {
		if (k.w > 0.46 && k.w < 0.6) {      // a muzzle: a ragged flame that opens away from the shooter, never a star
			vec2 p = vec2(q.x, -q.y + 0.35);
			float d = length(p), ang = atan(p.x, p.y);          // 0 points up the road
			float lobe = 0.34 + 0.40 * exp(-ang * ang * 3.2) + 0.13 * sin(ang * 5.0 + k.z * 40.0) * exp(-ang * ang) + 0.07 * sin(ang * 11.0 - k.z * 70.0);
			float on = smoothstep(lobe, lobe * 0.25, d);
			c = mix(col, vec3(1.0, 0.95, 0.74), smoothstep(0.35, 0.95, on)) * on + col * max(0.0, 1.0 - d) * 0.22; al = on * 0.7;
		} else {                            // a hit: sparks fly outwards at uneven angles
			float on = smoothstep(0.36 + 0.06 * sin(a * 3.0 + k.z * 20.0) + 0.04 * sin(a * 7.0 - k.z * 33.0), 0.0, r) * left * 1.1;
			for (int i = 0; i < 5; i++) {
				float t = (float(i) + fract(k.z * 7.0 + float(i) * 0.618) * 0.7) * 1.2566 + k.z * 6.0;
				float reach_ = 0.45 + 0.5 * fract(k.z * 31.0 + float(i) * 0.377);
				vec2 d = vec2(cos(t), sin(t));
				float along = dot(q, d), off = abs(q.x * d.y - q.y * d.x), tip = reach_ * (0.45 + 0.55 * k.x);
				on += smoothstep(k.w > 0.6 ? 0.025 : 0.05, 0.0, off) * smoothstep(tip - 0.22, tip, along) * step(along, tip) * left;
			}
			on = min(on, 1.0);
			c = mix(col, vec3(1.0, 0.96, 0.78), on) * on; al = on * 0.75;
		}
	} else if (k.y < 0.5) {            // flash
		// a ragged blot of light: lobes of uneven length, never thin rays
		float w = 0.76 + 0.09 * sin(a * 2.0 + k.z * 40.0) + 0.06 * sin(a * 3.0 - k.z * 23.0) + 0.03 * sin(a * 9.0 + k.z * 70.0);
		float star = smoothstep(w, w * 0.4, r);
		c = mix(col, vec3(1.0), 0.65) * star * left + col * max(0.0, 1.0 - r) * 0.4 * left;
		al = star * left * solid; c = mix(c, mix(col, vec3(1.0), smoothstep(0.6, 0.1, r)) * al, solid);
	} else if (k.y < 1.5) {     // jelly puddle
		float w = 0.78 + 0.09 * sin(a * 3.0 + k.z * 20.0) + 0.06 * sin(a * 5.0 - k.z * 31.0) + 0.03 * sin(a * 9.0 + k.z * 50.0);
		float body = smoothstep(w, w - 0.12, r);
		float shine = smoothstep(0.2, 0.05, length(q - vec2(-0.18, -0.22)));
		al = body * 0.55 * smoothstep(1.0, 0.55, k.x);
		c = (col * (0.45 + 0.5 * smoothstep(0.2, w, r)) + shine * 0.5) * al;
	} else if (k.y < 2.5) {     // shock ring
		float b = smoothstep(0.84, 0.95, r) * smoothstep(1.0, 0.96, r);
		c = (col + 0.12) * b * left * 0.9;
		al = b * left * solid; c = mix(c, col * al, solid);
	} else if (k.y < 3.5) {     // soft glow
		float g = max(0.0, 1.0 - r);
		c = col * g * g * left;
	} else if (k.y > 5.5) {     // a ball of fire that turns to smoke
		float n = sin(q.x * 5.0 + k.z * 50.0 + sin(q.y * 4.0 + k.z * 31.0) * 1.6) * sin(q.y * 5.5 - k.z * 41.0 + k.x * 3.0 + sin(q.x * 6.0) * 1.3);
		n += 0.5 * sin(q.x * 13.0 - k.z * 17.0 + n * 2.0) * sin(q.y * 12.0 + k.z * 23.0 + k.x * 4.0);
		float body = 1.0 - r * r * 1.15 + n * 0.20;
		float on = smoothstep(0.02 + k.x * 0.55, 0.30 + k.x * 0.75, body);
		float heat = clamp(body * 1.5 + n * 0.25 - k.x * 1.75, 0.0, 1.0);
		vec3 f = mix(vec3(0.10, 0.07, 0.06), vec3(0.85, 0.22, 0.03), smoothstep(0.02, 0.32, heat));
		f = mix(f, vec3(1.0, 0.62, 0.14), smoothstep(0.30, 0.62, heat)); f = mix(f, vec3(1.0, 0.95, 0.72), smoothstep(0.62, 0.95, heat));
		al = on * smoothstep(1.0, 0.55, k.x); c = f * al;
	} else if (k.y > 4.5) {     // a puff of dust
		float w = 0.8 + 0.08 * sin(a * 2.0 + k.z * 30.0) + 0.05 * sin(a * 3.0 - k.z * 51.0) + 0.03 * sin(a * 8.0 + k.z * 17.0);
		al = smoothstep(w, w * 0.25, r) * left * left * 0.62;
		c = col * (0.8 + 0.35 * -q.y) * al;
	} else {                    // a throw is about to land here
		float edge = smoothstep(0.84, 0.9, r) * smoothstep(1.0, 0.95, r);
		float fill = smoothstep(k.x + 0.02, k.x - 0.02, r) * 0.35;
		al = (edge + fill + step(r, 0.95) * 0.12) * 0.9;
		c = col * al * (0.8 + 0.4 * sin(k.x * 40.0));
	}
	ALBEDO = c;
	ALPHA = al;
}
