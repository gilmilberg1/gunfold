shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A beast with its light in the vertex colours. custom: x unused, y hit flash, z phase, w step speed
uniform float game_time = 0.0;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
varying vec3 c;
varying vec2 k;
mat3 rot_x(float a) { float s = sin(a), q = cos(a); return mat3(vec3(1,0,0), vec3(0,q,s), vec3(0,-s,q)); }
void vertex() {
	float hit = INSTANCE_CUSTOM.y;
	float t = game_time * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.z * 6.2832;
	vec3 v = VERTEX;
	int part = int(UV.y + 0.5);
	float s = sin(t);
	if (part == 1 || part == 2) {
		float q = part == 1 ? s : -s;
		vec3 h = vec3(0.0, 0.68, 0.0);
		v = rot_x(q * 0.55) * (v - h) + h;
		v.y += max(-q, 0.0) * 0.1;
	} else if (part >= 3) {
		float q = part == 3 ? -s : s;
		vec3 h = vec3(0.0, 1.15, 0.0);
		v = rot_x(q * 0.45 - hit * 0.5) * (v - h) + h;
	}
	float up = max(v.y - 0.5, 0.0);
	v.x += s * 0.09 * up;
	v.y += abs(cos(t)) * 0.07;
	v.z += sin(t * 2.0) * 0.03 * up - hit * 0.22 * up;
	VERTEX = v;
	c = COLOR.rgb * (0.85 + 0.3 * fract(INSTANCE_CUSTOM.z * 7.31));
	k = vec2(hit, clamp((-(MODELVIEW_MATRIX * vec4(v, 1.0)).z - 22.0) / 75.0, 0.0, 1.0) * fog_max);
}
void fragment() { ALBEDO = mix(mix(c, vec3(1.0, 0.8, 0.55), k.x * k.x * 0.55), fog_color, k.y); }
