shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A person whose light is already in the vertex colours (kept as they look on screen). custom: x phase, y recoil, z sideways lean, w spawn glow
uniform float game_time = 0.0;
uniform float stride = 0.44;
uniform float gait = 1.0;        // 1 marching, 0 standing and firing
uniform float cadence = 10.0;
uniform float flash = 0.0;
uniform vec3 ember = vec3(-0.24, 1.66, -0.3);      // tip of the cigar, where the smoke (part 7) starts
varying vec3 c;
varying float g;
mat3 rot_x(float a) { float s = sin(a), k = cos(a); return mat3(vec3(1,0,0), vec3(0,k,s), vec3(0,-s,k)); }
void vertex() {
	float t = game_time * cadence + INSTANCE_CUSTOM.x * 6.2832;
	float recoil = INSTANCE_CUSTOM.y, lean = INSTANCE_CUSTOM.z;
	float amp = stride * gait + abs(lean) * 0.35;
	vec3 v = VERTEX;
	int part = int(UV.y + 0.5);
	if (part == 7) {
		float k = fract(game_time * 0.55 + UV.x + INSTANCE_CUSTOM.x);
		v = v * (0.022 + 0.055 * k) * smoothstep(1.0, 0.7, k) + ember + vec3(-0.05 * k + 0.035 * sin(k * 7.0 + INSTANCE_CUSTOM.x * 40.0), 0.42 * k, 0.16 * k);
	}
	float drop = (1.0 - cos(amp)) * 0.4;
	if (part >= 1 && part <= 4) {
		float side = part <= 2 ? 0.0 : 3.1416;
		if (part == 2 || part == 4) {
			vec3 k = vec3(0.0, 0.5, -0.02);
			v = rot_x(max(cos(t + side), 0.0) * amp * 2.3) * (v - k) + k;
		}
		vec3 h = vec3(0.0, 0.93, 0.0);
		v = rot_x(-sin(t + side) * amp) * (v - h) + h;
	} else if (part < 7) {
		float twist = sin(t) * 0.14 * amp;
		if (part != 6) { v.x += v.z * twist; v.z -= v.x * twist; }
		if (part == 5) { v.z += recoil * 0.015; }
		if (part == 6) { v.z += recoil * 0.07; v.y += recoil * 0.012 + sin(t * 2.0) * 0.008; }
		if (part == 0) { v.z += recoil * 0.02; }
		v.z -= (v.y - 0.92) * 0.1;                // leaning into the march
	}
	v.y += abs(sin(t)) * 0.09 * amp - drop * 0.5;
	v.x += lean * v.y * 0.16;
	VERTEX = v * (0.96 + 0.08 * fract(INSTANCE_CUSTOM.x * 5.77));
	float who = fract(INSTANCE_CUSTOM.x * 17.31);
	c = COLOR.rgb;
	if (part == 7) { c *= 0.84; }
	if (COLOR.a > 0.5) { c *= who < 0.45 ? vec3(1.0, 0.69, 0.1) : (who < 0.8 ? vec3(1.0) : vec3(0.35, 0.8, 1.0)); }      // trim differs from one fighter to the next
	else { c *= 0.86 + 0.3 * fract(who * 7.7); if (part == 5) { c *= mix(vec3(0.82, 0.86, 0.92), vec3(1.2, 1.14, 1.02), step(0.62, fract(who * 5.3))); } }
	g = max(INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w, flash);
}
void fragment() { ALBEDO = mix(c, vec3(1.0, 0.86, 0.55), g * 0.32); }
