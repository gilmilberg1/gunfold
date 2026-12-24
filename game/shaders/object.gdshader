shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Prizes and weapons with their light in the vertex colours.
uniform vec3 grade = vec3(1.0);
uniform float flash = 0.0;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
varying vec3 c;
varying float hz;
void vertex() { c = COLOR.rgb * grade; hz = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - 26.0) / 90.0, 0.0, 1.0) * fog_max; }
void fragment() { ALBEDO = mix(mix(c, vec3(1.0, 0.95, 0.8), flash * 0.7), fog_color, hz); }
