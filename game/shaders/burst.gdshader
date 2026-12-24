shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// One copy is a whole splash: each little drop carries its direction in COLOR.
// custom: x birth, y life, z seed, w colour tile
void vertex() {
	float t = mod(game_time - INSTANCE_CUSTOM.x * 8.0, 8.0);
	float age = t / INSTANCE_CUSTOM.y;
	vec3 d = COLOR.rgb * 2.0 - 1.0;
	float a = INSTANCE_CUSTOM.z * 6.2832;
	d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	vec3 p = d * vec3(3.4, 5.2, 3.4) * t;
	p.y -= 11.0 * t * t;
	float flat_ = step(p.y, -0.42);
	p.y = max(p.y, -0.42);
	float s = COLOR.a * (1.0 - age * age);
	if (age < 0.0 || age >= 1.0) { s = 0.0; }
	VERTEX = VERTEX * s * mix(vec3(1.0), vec3(1.35, 0.35, 1.35), flat_) + p;
	tile_uv = tile_origin(INSTANCE_CUSTOM.w);
	tint = vec3(1.15);
	look = vec3(1.0, max(0.0, 1.0 - age * 9.0), 0.0);
}
void fragment() {
	vec3 c = sheet_color(NORMAL);
	ALBEDO = mix(c, vec3(1.0), look.y);
}
