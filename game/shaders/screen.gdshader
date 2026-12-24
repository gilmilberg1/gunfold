shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// A screen of light across the road: a clear middle, a bright rim, slow bands running down it.
uniform vec3 tint : source_color = vec3(0.1, 0.5, 1.0);
uniform float hit = 0.0;
uniform float fade = 1.0;
uniform float game_time = 0.0;
varying float far;
void vertex() { far = clamp((-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - 40.0) / 30.0, 0.0, 1.0); }
void fragment() {
	vec2 e = min(UV, 1.0 - UV) * vec2(3.0, 2.5);                 // metres to the nearest side
	float rim = 1.0 - smoothstep(0.05, 0.085, min(e.x, e.y));
	float glow = exp(-min(e.x, e.y) * 5.0);
	float band = smoothstep(0.75, 1.0, fract(UV.y * 2.0 - game_time * 0.6)) * 0.12;
	ALBEDO = mix(tint, vec3(1.0), clamp(rim * 0.45 + band + hit * 0.45, 0.0, 1.0));
	ALPHA = clamp(0.42 + 0.2 * UV.y + glow * 0.25 + rim * 0.5 + band + hit * 0.25, 0.0, 0.95) * fade * (1.0 - far);
}
