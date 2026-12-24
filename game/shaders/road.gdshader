shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The road itself: two lanes, one for the crowd and one for the prizes. Everything is painted by distance walked, so it really moves.
uniform float scroll = 0.0;
uniform vec3 crowd_lane : source_color = vec3(0.1);
uniform vec3 prize_lane : source_color = vec3(0.2);
uniform vec3 line_color : source_color = vec3(1.0);
uniform vec3 arrow_color : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.5);
uniform float fog_max = 0.8;
uniform float slab = 0.07;
varying vec3 p;
varying float vz;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vz = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
float band(float d, float half_w, float w) { return clamp((half_w - abs(d)) / max(w, 0.0001) + 0.5, 0.0, 1.0); }
void fragment() {
	float m = scroll - p.z;
	float wx = fwidth(p.x), wm = fwidth(p.z);
	float right = clamp(p.x / wx + 0.5, 0.0, 1.0);
	vec3 c = mix(crowd_lane, prize_lane, right);
	float cell = m / 5.0;
	float seam = fract(cell) * 5.0;
	float calm = clamp(1.0 - wm * 0.35, 0.0, 1.0);
	c *= 1.0 + slab * (mod(floor(cell), 2.0) * 2.0 - 1.0) * calm;
	c *= 1.0 - 0.28 * band(seam - 0.06, 0.05, wm) * calm;
	// arrows on the prize side
	float a = fract(m / 10.0) * 10.0 - 5.0 + abs(p.x - 1.75) * 0.75;
	c = mix(c, arrow_color, band(a, 0.34, wm) * step(abs(p.x - 1.75), 0.85) * 0.55 * calm);
	// the line between the lanes, and one along each edge
	float dash = band(fract(m / 2.5) * 2.5 - 1.25, 0.85, wm);
	c = mix(c, line_color, band(p.x, 0.07, wx) * mix(0.5, 1.0, dash));
	c = mix(c, line_color, band(abs(p.x) - 3.28, 0.05, wx) * 0.9);
	c *= 1.0 - 0.35 * smoothstep(2.9, 3.6, abs(p.x));
	ALBEDO = mix(c, fog_color, clamp((-vz - 26.0) / 60.0, 0.0, 1.0) * fog_max);
}
