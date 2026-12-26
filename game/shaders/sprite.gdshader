shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_mix, depth_draw_always, cull_disabled, world_vertex_coords;
// A painted thing on the road that always faces the player. The mesh is a quad in metres, standing on its own middle.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);     // the piece of the picture to show: from, size
uniform float spin = 0.0;                          // turned in the picture's own plane
uniform float flash = 0.0;
uniform float fade = 0.0;                          // 1: gone
uniform vec4 before = vec4(0.0, 0.0, 1.0, 1.0);   // the piece shown until now, and how much of it is still there
uniform float still = 0.0;
uniform float heat = 0.0;                          // glowing where a beam has burnt it
uniform vec3 fog_color : source_color = vec3(0.8);
uniform float fog_max = 0.8;
uniform float fog_from = 26.0;
uniform float fog_reach = 90.0;
uniform float nudge = 0.0;                        // metres towards the eye, so that its foot doesn't sink in the road
varying float hz;
varying vec2 u0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 s = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 v = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
	v.xy = vec2(v.x * cos(spin) - v.y * sin(spin), v.x * sin(spin) + v.y * cos(spin));
	vec3 to = CAMERA_POSITION_WORLD - o;
	float d = length(to);
	s *= 1.0 - smoothstep(62.0, 72.0, d);
	VERTEX = o + to / d * nudge + (INV_VIEW_MATRIX[0].xyz * v.x * s.x + INV_VIEW_MATRIX[1].xyz * v.y * s.y) * (d - nudge) / d;
	u0 = before.xy + UV * before.zw;
	UV = part.xy + UV * part.zw;
	hz = clamp((d - fog_from) / fog_reach, 0.0, 1.0) * fog_max;
}
void fragment() {
	vec4 t = texture(picture, UV);
	if (still > 0.0) { vec4 b = texture(picture, u0); float a = mix(t.a, b.a, still); t = vec4(mix(t.rgb * t.a, b.rgb * b.a, still) / max(a, 0.01), a); }
	if (t.a < 0.04) discard;
	ALBEDO = mix(mix(t.rgb, vec3(1.0, 0.95, 0.8), flash * 0.55), fog_color, hz);
	if (heat > 0.0) { vec2 h = (UV - part.xy) / part.zw - vec2(0.5, 0.56); float g = smoothstep(0.42, 0.0, length(h * vec2(1.0, 0.8))) * heat; ALBEDO = mix(ALBEDO, vec3(1.0, 0.30, 0.05) * (0.7 + dot(t.rgb, vec3(0.5))), min(1.0, g * 1.2)) + vec3(1.0, 0.65, 0.3) * g * g * 0.6; }
	ALPHA = t.a * (1.0 - fade);
}
