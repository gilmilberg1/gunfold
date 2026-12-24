shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, world_vertex_coords;
// One quad per effect; everything it does follows from when it was born.
// custom: x birth (on an 8 second dial), y life, z seed, w kind (0 flash, 1 splat, 2 ring, 3 glow, 4 warning circle)
uniform float game_time = 0.0;
uniform float road_speed = 0.0; // marks on the ground ride along with it
uniform float solid = 0.0;      // 1 on a bright road, where light alone would not show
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
	else if (kind > 4.5) { grow = 0.45 + 0.7 * sqrt(age); o.y += age * 0.7; o.z += age * INSTANCE_CUSTOM.y * road_speed; }
	vec2 p = q * s * grow;
	if ((kind > 0.5 && kind < 2.5) || (kind > 3.5 && kind < 4.5)) { VERTEX = o + vec3(p.x, 0.0, p.y); }
	else { VERTEX = o + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y; }
	k = vec4(age, kind, INSTANCE_CUSTOM.z, s);
}
void fragment() {
	float r = length(q);
	float a = atan(q.y, q.x);
	float left = 1.0 - k.x;
	vec3 c = vec3(0.0);
	float al = 0.0;
	if (k.y < 0.5) {            // flash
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
