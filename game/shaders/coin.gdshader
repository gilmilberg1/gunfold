shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_always, cull_disabled;
// A coin that keeps turning, out of eight painted steps. Between two steps the nearer one is squeezed to the width a real coin would show.
// custom: x how far round it is, in turns
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 26.0;
uniform float fog_reach = 90.0;
varying float hz;
varying flat vec2 cell;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[1].xyz), turn = fract(INSTANCE_CUSTOM.x), k = floor(turn * 8.0 + 0.5); if (k > 7.5) k = 0.0;          // compared, not divided: see card.gdshader
	float at = turn * TAU, face = abs(cos(at)) * 0.95 + abs(sin(at)) * 0.165;
	float kind = k > 3.5 ? k - 4.0 : k;
	float drawn = kind < 0.5 ? 0.958 : (abs(kind - 2.0) < 0.5 ? 0.169 : 0.79);
	cell = vec2(kind, k > 3.5 ? 1.0 : 0.0);
	vec3 v = VERTEX * s * 2.1;
	v.x *= clamp(face / drawn, 0.75, 1.35);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y, 1.0)).xyz;
	UV = (cell + clamp(UV, 0.004, 0.996)) * vec2(0.25, 0.5);
	hz = clamp((length(CAMERA_POSITION_WORLD - o) - fog_from) / fog_reach, 0.0, 1.0) * fog_max;
}
void fragment() {
	vec4 t = texture(picture, UV);
	if (t.a < 0.05) discard;
	ALBEDO = mix(t.rgb * 1.22, fog_color, hz);
	ALPHA = t.a;
}
