shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled;
// What flies over a street: ships, missiles, smoke, fire. It goes down behind the roofs, where the street's picture is not open sky.
// custom: x which picture, y how solid, z how much of it is light
uniform sampler2D sheet : source_color, filter_linear;
uniform sampler2D picture : filter_linear, repeat_disable;
uniform vec3 eye = vec3(0.0, 9.0, 9.2);           // as in square.gdshader
uniform vec2 tilt = vec2(0.29237, 0.95630);
uniform vec2 zoom = vec2(0.98486, 0.80022);
// the mothership whole and hit, a fighter and its two halves, a missile, three scraps, smoke, a glow
const vec4 PART[11] = {vec4(0, 0, 512, 320), vec4(512, 0, 512, 320), vec4(0, 320, 256, 160), vec4(256, 320, 256, 160), vec4(512, 320, 256, 160), vec4(0, 480, 64, 64), vec4(64, 480, 64, 64), vec4(128, 480, 64, 64), vec4(192, 480, 64, 64), vec4(256, 480, 128, 128), vec4(384, 480, 128, 128)};
varying flat vec3 how;
varying vec2 at;
void vertex() {
	how = INSTANCE_CUSTOM.xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - eye, p = vec3(w.x, w.y * tilt.y - w.z * tilt.x, -w.y * tilt.x - w.z * tilt.y);
	at = vec2(0.5 + zoom.x * p.x / p.z, 0.5 - zoom.y * p.y / p.z);
	vec4 c = PART[int(how.x + 0.5)] / vec4(1024.0, 640.0, 1024.0, 640.0);
	UV = c.xy + UV * c.zw;
}
void fragment() {
	vec4 t = texture(sheet, UV);
	float a = t.a * how.y * (1.0 - texture(picture, at).a);
	ALBEDO = t.rgb * COLOR.rgb * a;
	ALPHA = a * (1.0 - how.z);
}
