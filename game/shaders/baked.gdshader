shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Things whose light was painted into their own picture ahead of time.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
varying float hz;
void vertex() { hz = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - 22.0) / 75.0, 0.0, 1.0) * fog_max; }
void fragment() { ALBEDO = mix(texture(atlas, UV).rgb, fog_color, hz); }
