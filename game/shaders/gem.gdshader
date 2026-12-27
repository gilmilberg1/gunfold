shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_always, cull_disabled;
// A crystal that keeps turning, out of three painted turns: wide, turned, narrow, and back again the other way round. Between two of them the nearer one is squeezed
// to the width a real one would show, and a glint runs over it once in a turn. custom: x how far round it is, in turns
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 wide = vec3(0.6, 0.5, 0.3);          // how wide it is drawn in each, against its height
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 26.0;
uniform float fog_reach = 90.0;
varying float hz;
varying flat vec2 glint;
varying vec2 q;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[1].xyz), turn = fract(INSTANCE_CUSTOM.x * 2.0);          // from behind it looks the same
	float back = step(0.5, turn), off = back > 0.5 ? 1.0 - turn : turn;                    // 0: wide, 0.5: narrow
	float k = off < 0.125 ? 0.0 : (off < 0.375 ? 1.0 : 2.0);
	float drawn = k < 0.5 ? wide.x : (k < 1.5 ? wide.y : wide.z), shown = length(vec2(cos(off * PI) * wide.x, sin(off * PI) * wide.z));
	vec3 v = VERTEX * s * 2.5;
	v.x *= clamp(shown / drawn, 0.72, 1.4);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y, 1.0)).xyz;
	q = UV;
	UV.x = (k + clamp(back > 0.5 ? 1.0 - UV.x : UV.x, 0.004, 0.996)) / 3.0;
	glint = vec2(turn * 3.2 - 0.6, 0.0);
	hz = clamp((length(CAMERA_POSITION_WORLD - o) - fog_from) / fog_reach, 0.0, 1.0) * fog_max;
}
void fragment() {
	vec4 t = texture(picture, UV);
	if (t.a < 0.05) discard;
	float d = abs(q.x * 0.55 + q.y - glint.x);
	ALBEDO = mix(t.rgb * 1.12 + vec3(0.75, 0.92, 1.0) * smoothstep(0.13, 0.0, d) * 0.55, fog_color, hz);
	ALPHA = t.a;
}
