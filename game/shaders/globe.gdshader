shader_type canvas_item;
render_mode unshaded;
// The planet, seen from space: a painted sphere worked out for every pixel, with the sun at the upper left, clouds, a rim of air and stars behind.
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D europe : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lands : filter_linear, repeat_disable;       // the five countries of Europe, one to a channel; Greece shares Britain's
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(720.0, 1600.0);
uniform vec2 mid = vec2(360.0, 540.0);
uniform float ball = 320.0;             // its radius
uniform vec2 at = vec2(0.0);            // the place in the middle: longitude, latitude
uniform float near = 0.0;               // 0 the whole planet, 1 one continent
uniform float clock = 0.0;
uniform vec4 state = vec4(0.0);         // of each country: 0 closed, 1 open, 2 chosen, 3 held
uniform float state_south = 0.0;
float spark(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = UV * size, d = (px - mid) / ball; d.y = -d.y;
	float r = length(d);
	vec3 sun = normalize(vec3(-0.50, 0.46, 0.73));
	vec2 s = floor(px / 9.0); float b = spark(s);
	vec3 c = mix(vec3(0.012, 0.018, 0.034), vec3(0.022, 0.034, 0.060), UV.y) + vec3(0.8, 0.88, 1.0) * step(0.985, b) * smoothstep(1.5, 0.2, length(fract(px / 9.0) * 9.0 - 1.5 - 6.0 * vec2(spark(s + 3.1), spark(s + 7.7)))) * (0.25 + 0.75 * spark(s + 1.3));
	float air = exp(-max(r - 1.0, 0.0) * mix(13.0, 30.0, near)) * smoothstep(-0.75, 0.65, dot(normalize(d + 1e-4), normalize(sun.xy)));
	c += vec3(0.16, 0.42, 0.85) * air * 0.85;
	if (r < 1.0) {
		float z = sqrt(1.0 - r * r); vec3 n = vec3(d, z);
		float cp = cos(at.y), sp = sin(at.y);
		float lat = asin(clamp(d.y * cp + z * sp, -1.0, 1.0)), lon = atan(d.x, z * cp - d.y * sp) + at.x;
		vec2 uv = vec2(lon / 6.2831853 + 0.5, 0.5 - lat / 3.1415927);
		float lod = max(0.0, log2(326.0 / ball)) + (1.0 - z) * 1.4;
		vec3 g = textureLod(earth, uv, lod).rgb;
		vec2 e = vec2((mod(lon * 57.29578 + 180.0, 360.0) - 180.0 + 16.0) / 56.0, (64.0 - lat * 57.29578) / 31.0);
		vec2 m = smoothstep(vec2(0.0), vec2(0.06), e) * smoothstep(vec2(1.0), vec2(0.94), e); float in_ = m.x * m.y;
		if (in_ > 0.0) {
			vec3 q = textureLod(europe, e, max(0.0, log2(1048.0 / ball))).rgb;
			g = mix(g, q, in_);
			vec4 l = textureLod(lands, e, 0.0); float south = step(0.62, e.y);
			vec4 st = vec4(mix(state.x, state_south, south), state.yzw);
			for (int i = 0; i < 4; i++) {
				float v = l[i], k = st[i]; if (v < 0.02) continue;
				float full = smoothstep(0.40, 0.60, v), line = smoothstep(0.16, 0.42, v) * smoothstep(0.86, 0.56, v);
				float grey = dot(g, vec3(0.3, 0.5, 0.2)), beat = 0.5 + 0.5 * sin(clock * 3.2);
				vec3 fill = k < 0.5 ? vec3(grey) * vec3(0.62, 0.70, 0.80) : (k < 2.5 ? g * vec3(1.25, 0.92, 0.55) + vec3(0.30, 0.13, 0.01) * (k > 1.5 ? 0.75 + 0.45 * beat : 0.45) : g * vec3(0.95, 1.12, 0.85) + vec3(0.05, 0.10, 0.03));
				vec3 rim = k < 0.5 ? vec3(0.36, 0.42, 0.50) : (k < 2.5 ? vec3(1.0, 0.66, 0.18) * (k > 1.5 ? 1.0 + 0.5 * beat : 0.75) : vec3(0.65, 0.85, 0.45));
				g = mix(g, fill, full * 0.80); g = mix(g, rim, line * mix(0.35, 0.85, near));
			}
		}
		float lit = dot(n, sun), day = smoothstep(-0.12, 0.75, lit), sea = smoothstep(0.02, 0.16, g.b - max(g.r, g.g));
		vec2 cu = uv + vec2(clock * 0.0011, 0.0);
		float cl = textureLod(clouds, cu, lod * 0.5).r * mix(1.0, 0.30, near), sh = textureLod(clouds, cu + vec2(0.006, -0.006), lod * 0.5 + 1.0).r * mix(1.0, 0.30, near);
		g *= 1.0 - 0.55 * sh;
		g = g * (0.09 + 1.12 * day) + vec3(1.0, 0.86, 0.62) * sea * pow(max(dot(reflect(-sun, n), vec3(0.0, 0.0, 1.0)), 0.0), 26.0) * 0.55;
		g = mix(g, vec3(0.96, 0.98, 1.0) * (0.10 + 1.0 * day), cl * 0.88);
		g += vec3(0.20, 0.50, 0.95) * pow(1.0 - z, 2.6) * (0.18 + 0.95 * smoothstep(-0.3, 0.6, lit)) * mix(1.0, 0.6, near);
		c = mix(c, g, smoothstep(1.0, 1.0 - 1.6 / ball, r));
	}
	c *= mix(0.30, 1.0, smoothstep(0.02, 0.15, UV.y));             // the words at the top stay easy to read
	COLOR = vec4(c, 1.0);
}
