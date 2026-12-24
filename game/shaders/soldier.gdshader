shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A person whose light is already in the vertex colours (kept as they look on screen). custom: x phase, y recoil, z sideways lean, w spawn glow
uniform float game_time = 0.0;
uniform float stride = 0.5;
uniform float cadence = 9.0;
uniform float flash = 0.0;
varying vec3 c;
varying float g;
mat3 rot_x(float a) { float s = sin(a), k = cos(a); return mat3(vec3(1,0,0), vec3(0,k,s), vec3(0,-s,k)); }
void vertex() {
	float t = game_time * cadence + INSTANCE_CUSTOM.x * 6.2832;
	float recoil = INSTANCE_CUSTOM.y, lean = INSTANCE_CUSTOM.z;
	float amp = stride + abs(lean) * 0.35;
	vec3 v = VERTEX;
	int part = int(UV.y + 0.5);
	float drop = (1.0 - cos(amp)) * 0.4;
	if (part >= 1 && part <= 4) {
		float side = part <= 2 ? 0.0 : 3.1416;
		if (part == 2 || part == 4) {
			vec3 k = vec3(0.0, 0.5, -0.03);
			v = rot_x(max(cos(t + side), 0.0) * amp * 1.8) * (v - k) + k;
		}
		vec3 h = vec3(0.0, 0.92, 0.0);
		v = rot_x(-sin(t + side) * amp) * (v - h) + h;
	} else {
		float twist = sin(t) * 0.07;
		if (part != 6) { v.x += v.z * twist; v.z -= v.x * twist; }
		if (part == 5) { v.z += recoil * 0.015; }
		if (part == 6) { v.z += recoil * 0.07; v.y += recoil * 0.012 + sin(t * 2.0) * 0.008; }
		if (part == 0) { v.z += recoil * 0.02; }
		v.z -= (v.y - 0.92) * 0.1;                // leaning into the march
	}
	v.y += abs(sin(t)) * 0.045 - drop * 0.5;
	v.x += lean * v.y * 0.16;
	VERTEX = v;
	c = COLOR.rgb;
	g = max(INSTANCE_CUSTOM.w * INSTANCE_CUSTOM.w, flash);
}
void fragment() { ALBEDO = mix(c, vec3(1.0, 0.86, 0.55), g * 0.32); }
