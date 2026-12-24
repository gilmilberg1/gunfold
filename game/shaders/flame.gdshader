shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, world_vertex_coords;
// Fires along the edge of the road and the smoke that leans off them. custom: x seed, y kind (0 fire, 1 smoke), z strength
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float game_time = 0.0;
uniform vec3 fog_color : source_color = vec3(0.8);
varying vec4 k;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	bool ground = INSTANCE_CUSTOM.y > 1.5;
	float s = length(MODEL_MATRIX[1].xyz);
	vec2 shape = INSTANCE_CUSTOM.y < 0.5 ? vec2(1.5, 1.3) : vec2(2.2, 5.2);
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * shape * s;
	float lean = INSTANCE_CUSTOM.y * 0.22 * p.y;
	VERTEX = o + INV_VIEW_MATRIX[0].xyz * (p.x + lean) + vec3(0.0, p.y, 0.0);
	if (ground) VERTEX = o + vec3((UV.x - 0.5) * 3.4 * s, 0.0, (UV.y - 0.5) * 3.0 * s);
	float d = -(VIEW_MATRIX * vec4(o, 1.0)).z;
	k = vec4(INSTANCE_CUSTOM.xyz, clamp((d - 22.0) / 75.0, 0.0, 0.8));
	k.z *= smoothstep(5.0, 9.0, d);
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	if (k.y > 1.5) {                        // its light on the road
		float r = length(vec2(UV.x * 2.0 - 1.0, UV.y * 2.0 - 1.0));
		ALBEDO = vec3(1.0, 0.42, 0.10) * pow(max(0.0, 1.0 - r), 2.0) * (0.42 + 0.10 * sin(game_time * 11.0 + k.x * 40.0) + 0.06 * sin(game_time * 23.0)) * (1.0 - k.w);
		ALPHA = 0.0;
	} else if (k.y < 0.5) {
		float heat = 0.0;
		float bend = texture(clouds, vec2(k.x + UV.x * 0.3, UV.y * 0.35 + game_time * 0.55)).r - 0.5;
		float fine = texture(clouds, vec2(UV.x * 1.1 - k.x, UV.y * 0.8 + game_time * 1.1)).g - 0.5;
		for (int i = 0; i < 3; i++) {              // three tongues of uneven height out of one bed
			float s = fract(k.x * 5.3 + float(i) * 0.618);
			float at = (float(i) - 1.0) * 0.36 + (s - 0.5) * 0.16;
			float tall = 0.55 + 0.4 * s + 0.12 * sin(game_time * (5.0 + 3.0 * s) + s * 30.0);
			float u = q.y / tall;
			float w = 0.36 * sqrt(max(1.0 - u, 0.0)) * smoothstep(-0.12, 0.22, u);
			float d = abs(q.x - at + bend * 0.85 * u) / max(w, 0.02);
			heat = max(heat, (1.0 - d * d) * (1.15 - 0.55 * u) * step(u, 1.0));
		}
		heat += fine * 0.95 * smoothstep(0.0, 0.5, q.y + 0.1) * step(0.001, heat);
		heat *= smoothstep(0.0, 0.07, q.y);
		float on = smoothstep(0.02, 0.62, heat) * k.z;
		vec3 c = mix(vec3(0.72, 0.10, 0.01), vec3(1.0, 0.48, 0.07), smoothstep(0.15, 0.55, heat));
		c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(0.60, 1.05, heat));
		ALBEDO = mix(c, fog_color, k.w * 0.5) * on;
		ALPHA = on * 0.72;
	} else {
		float a = texture(clouds, vec2(UV.x * 0.42 + k.x, UV.y * 0.55 + game_time * 0.10)).r;
		float b = texture(clouds, vec2(UV.x * 0.9 - k.x, UV.y * 1.1 + game_time * 0.17)).g;
		float wide = 0.25 + 0.65 * q.y;
		float body = smoothstep(1.0, 0.0, abs(q.x) / wide) * smoothstep(0.0, 0.12, q.y) * smoothstep(1.0, 0.45, q.y);
		float al = body * smoothstep(0.32, 0.72, a * 0.6 + b * 0.4) * 0.62 * k.z;
		vec3 c = mix(vec3(0.13, 0.115, 0.11), vec3(0.42, 0.25, 0.15), smoothstep(0.25, 0.0, q.y) * 0.8);
		ALBEDO = mix(c, fog_color, k.w) * al;
		ALPHA = al;
	}
}
