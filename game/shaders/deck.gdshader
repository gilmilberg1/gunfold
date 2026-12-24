shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The road surface: one bay of bridge, light and shadows included, repeated for as long as the road runs.
uniform sampler2D deck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scroll = 0.0;
uniform float bay = 10.0;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
varying vec2 uv;
varying float hz;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv = vec2(p.x / 7.2 + 0.5, (p.z - scroll) / bay);
	hz = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() { ALBEDO = mix(texture(deck, uv).rgb, fog_color, clamp((hz - 22.0) / 75.0, 0.0, 1.0) * fog_max); }
