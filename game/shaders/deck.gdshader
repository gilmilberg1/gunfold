shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The road surface: one bay of bridge, light and shadows included, repeated for as long as the road runs.
uniform sampler2D deck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scroll = 0.0;
uniform float bay = 10.0;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 22.0;
uniform float fog_reach = 75.0;
uniform sampler2D light : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // sun and shadows over one whole span, 60 m
uniform vec3 gain = vec3(0.0);     // above zero: the road picture holds no light of its own
varying vec2 uv;
varying float hz;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv = vec2(p.x / 7.2 + 0.5, (p.z - scroll) / bay);
	hz = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec3 c = texture(deck, uv).rgb;
	if (gain.x > 0.0) c *= texture(light, vec2(uv.x, uv.y * bay / 60.0)).rgb * gain;
	ALBEDO = mix(c, fog_color, clamp((hz - fog_from) / fog_reach, 0.0, 1.0) * fog_max);
}
