shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// per monster: x colour tile, y hit flash, z phase, w step speed
uniform float hop = 0.3;
uniform float squash = 0.16;
uniform float shade = 0.42;
uniform vec3 hit_color : source_color = vec3(1.0, 0.92, 0.98);

void vertex() {
	float hit = INSTANCE_CUSTOM.y;
	float t = game_time * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.z * 6.2832;
	float s = sin(t);
	float sy = 1.0 + squash * s - hit * 0.16;
	float sx = 1.0 - squash * 0.55 * s + hit * 0.14;
	vec3 v = VERTEX;
	float up = max(v.y, 0.0);
	float arm = smoothstep(0.42, 0.72, abs(v.x)) * step(0.3, v.y);
	v.y += arm * sin(t * 2.0 + sign(v.x) * 1.3) * 0.13;
	v.x += sin(t - 0.9 - up * 1.4) * 0.09 * up * up;
	v.z += cos(t - 0.5) * 0.07 * up * up - hit * 0.28 * up;
	v.xz *= sx;
	v.y = v.y * sy + max(s, 0.0) * hop;
	VERTEX = v;
	NORMAL = normalize(vec3(NORMAL.x / sx, NORMAL.y / sy, NORMAL.z / sx));
	tile_uv = tile_origin(UV.x < 0.0 ? INSTANCE_CUSTOM.x : UV.x);
	// feet in shade, heads in light: seen from behind the squad this is what keeps a crowd from melting into one mass
	tint = COLOR.rgb * mix(shade, 1.12, smoothstep(0.05, 0.95, VERTEX.y)) * (0.86 + 0.28 * fract(INSTANCE_CUSTOM.z * 7.31));
	look = vec3(COLOR.a, hit, haze((MODELVIEW_MATRIX * vec4(v, 1.0)).z));
}
void fragment() {
	vec3 c = sheet_color(NORMAL);
	c = mix(c, hit_color, look.y * look.y * 0.6);
	ALBEDO = mix(c, fog_color, look.z);
}
