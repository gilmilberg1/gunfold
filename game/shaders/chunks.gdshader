shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A burst of fragments in plain sunlight. custom: x birth, y life, z seed, w which colour
uniform float game_time = 0.0;
uniform vec3 palette[6] : source_color;
varying vec3 c;
void vertex() {
	float t = mod(game_time - INSTANCE_CUSTOM.x * 8.0, 8.0);
	float age = t / INSTANCE_CUSTOM.y;
	vec3 d = COLOR.rgb * 2.0 - 1.0;
	float a = INSTANCE_CUSTOM.z * 6.2832;
	d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	vec3 p = d * vec3(3.2, 4.4, 3.2) * t;
	p.y -= 11.0 * t * t;
	p.y = max(p.y, -0.42);
	float s = COLOR.a * (1.0 - age * age) * 0.85;
	if (age < 0.0 || age >= 1.0) { s = 0.0; }
	VERTEX = VERTEX * s + p;
	c = palette[int(INSTANCE_CUSTOM.w + 0.5)] * (0.45 + 0.65 * max(dot(NORMAL, normalize(vec3(-0.45, 0.72, 0.5))), 0.0));
	c = mix(c, vec3(1.0, 0.72, 0.35), max(0.0, 1.0 - age * 7.0) * 0.7);
}
void fragment() { ALBEDO = c; }
