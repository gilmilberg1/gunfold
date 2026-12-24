shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// per robot: x phase, y recoil, z sideways lean, w spawn glow
uniform float jog = 0.42;
uniform float gait = 1.0;
uniform float jog_speed = 9.0;

void vertex() {
	float t = game_time * jog_speed + INSTANCE_CUSTOM.x * 6.2832;
	float recoil = INSTANCE_CUSTOM.y;
	float lean = INSTANCE_CUSTOM.z;
	float amp = jog * gait + abs(lean) * 0.5;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	int part = int(UV.y + 0.5);
	if (part >= 1 && part <= 4) {
		float side = part <= 2 ? 0.0 : 3.1416;
		float swing = sin(t + side) * amp;
		float knee = max(cos(t + side), 0.0) * amp * 1.7;
		if (part == 2 || part == 4) {
			mat3 k = rot_x(knee);
			vec3 pk = vec3(0.0, 0.38, -0.05);
			v = k * (v - pk) + pk; n = k * n;
		}
		mat3 r = rot_x(-swing);
		vec3 ph = vec3(0.0, 0.64, 0.0);
		v = r * (v - ph) + ph; n = r * n;
	} else {
		float bob = abs(sin(t)) * 0.05 * (amp / 0.42);
		v.y += bob;
		if (part == 5) { v.y += abs(sin(t - 0.5)) * 0.02; v.z += recoil * 0.03; }
		if (part == 6) { v.z += recoil * 0.13; v.y += recoil * 0.03 + sin(t) * 0.012; }
		if (part == 0) { v.z += recoil * 0.04; }
	}
	v.x += lean * v.y * 0.22;
	float glow = INSTANCE_CUSTOM.w;
	VERTEX = v * (1.0 + glow * 0.18);
	NORMAL = n;
	tile_uv = tile_origin(UV.x);
	tint = COLOR.rgb;
	look = vec3(COLOR.a, glow, 0.0);
}
void fragment() {
	vec3 c = sheet_color(NORMAL);
	ALBEDO = mix(c, vec3(0.75, 1.0, 1.0), look.y);
}
