uniform float game_time = 0.0;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.227, 0.122, 0.478);
uniform float fog_max = 0.8;
varying vec2 tile_uv;
varying vec3 tint;
varying vec3 look; // x: lit by the sheet, y: white flash, z: haze

vec2 tile_origin(float t) {
	return (vec2(t - 4.0 * floor(t * 0.25), floor(t * 0.25)) + 0.5) * 0.25;
}
vec3 lin(vec3 c) { return c * c * (c * 0.305306011 + 0.682171111) + c * 0.012522878; }
float haze(float view_z) {
	return clamp((-view_z - 24.0) / 80.0, 0.0, 1.0) * fog_max;
}
vec3 sheet_color(vec3 n) {
	vec3 c = texture(sheet, tile_uv + vec2(n.x, -n.y) * 0.1205).rgb;
	return mix(tint, c * tint, look.x);
}
mat3 rot_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1,0,0), vec3(0,c,s), vec3(0,-s,c)); }
