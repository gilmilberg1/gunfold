shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
// A painted metal post beside a screen. custom: x which of the four pictures, y how lit, z hit
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 22.0;
uniform float fog_reach = 75.0;
varying vec4 k;
varying float hz;
void vertex() {
	k = INSTANCE_CUSTOM;
	VERTEX.z -= VERTEX.y * 0.34;
	hz = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - fog_from) / fog_reach, 0.0, 1.0) * fog_max;
}
void fragment() {
	vec4 t = texture(sheet, vec2((k.x + clamp(UV.x, 0.01, 0.99)) * 0.25, UV.y));
	float lamp = smoothstep(0.25, 0.6, max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)));
	vec3 c = mix(t.rgb, t.rgb * (0.25 + 1.1 * k.y + k.z), lamp);
	ALBEDO = mix(c, fog_color, hz);
	ALPHA = t.a * k.w;
}
