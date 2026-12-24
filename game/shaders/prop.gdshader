shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float flash = 0.0;
void vertex() {
	tile_uv = tile_origin(UV.x);
	tint = COLOR.rgb;
	look = vec3(COLOR.a, flash, haze((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z));
}
void fragment() {
	vec3 c = sheet_color(NORMAL);
	c = mix(c, vec3(1.0), look.y * 0.6);
	ALBEDO = mix(c, fog_color, look.z);
}
