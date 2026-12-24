shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Things whose light was painted into their own picture ahead of time.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 22.0;
uniform float fog_reach = 75.0;
uniform sampler2D far_picture : source_color, filter_linear, repeat_disable;
uniform vec4 far_at = vec4(0.0);      // where the far picture is on the screen (as in water): far things dissolve into it, not into one flat colour
uniform float far_tall = 0.9;
varying float hz;
void vertex() { hz = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - fog_from) / fog_reach, 0.0, 1.0) * fog_max; }
void fragment() {
	vec3 air = far_at.w > 0.5 ? texture(far_picture, vec2(SCREEN_UV.x * far_at.x + far_at.y, min(((SCREEN_UV.y - 0.5) * far_tall + 0.5) / far_at.z, 0.995))).rgb : fog_color;
	ALBEDO = mix(texture(atlas, UV).rgb, air, hz);
}
