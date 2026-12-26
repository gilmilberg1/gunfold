shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// A handful of splinters knocked off somebody who was hit and still stands. One copy is the whole handful:
// every splinter keeps its way in COLOR and its own middle in UV2 and UV. custom: x birth, y life, z seed, w glow. The colour is that of the hide.
uniform float game_time = 0.0;
varying vec3 tint;
void vertex() {
	float t = mod(game_time - INSTANCE_CUSTOM.x * 8.0, 8.0);
	float age = t / INSTANCE_CUSTOM.y;
	vec3 d = (UV2.x > 0.5 ? vec3(1.0) : vec3(0.7)) * (NORMAL);
	float a = INSTANCE_CUSTOM.z * 6.2832, r = age * 9.0 + a + UV.x * 20.0;
	d.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d.xz;
	d.z = abs(d.z) + 0.25;                       // towards the squad, off the side that was hit
	vec3 v = VERTEX;
	v.xy = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * v.xy;
	v.yz = mat2(vec2(cos(r * 0.7), sin(r * 0.7)), vec2(-sin(r * 0.7), cos(r * 0.7))) * v.yz;
	vec3 p = d * vec3(2.6, 3.4, 2.2) * t; p.y -= 6.5 * t * t;
	float s = (age < 0.0 || age >= 1.0) ? 0.0 : 1.0 - age * age;
	VERTEX = v * s + p;
	float hot = max(0.0, 1.0 - age * 3.0);
	tint = COLOR.rgb * (0.55 + 0.9 * UV2.y) * (1.0 + hot * INSTANCE_CUSTOM.w);
}
void fragment() { ALBEDO = tint; }
