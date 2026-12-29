shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, world_vertex_coords;
// The storm world's effects, read from a painted sheet (tools/fx_sheet.py) instead of being worked out pixel by pixel:
// one look into one picture for every pixel, whatever the effect. custom as in fx.gdshader.
uniform sampler2D sheet : filter_linear, repeat_disable;
uniform float game_time = 0.0;
uniform float road_speed = 0.0;
varying vec2 uv;
varying vec4 col;      // the effect's colour and how much of it is left
varying float own;     // 1: the picture has its own colours
vec2 place(float n, float wide) { float row = floor((n + 0.5) / wide); return vec2(n - row * wide, row); }          // see card.gdshader
void vertex() {
	float age = mod(game_time - INSTANCE_CUSTOM.x * 8.0, 8.0) / INSTANCE_CUSTOM.y;
	float seed = INSTANCE_CUSTOM.z, kind = INSTANCE_CUSTOM.w;
	vec2 q = UV * 2.0 - 1.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz), size = s, tile = 49.0, left = 1.0 - age;
	if (age < 0.0 || age >= 1.0) { s = 0.0; }
	vec2 flip = vec2(1.0);
	own = 0.0;
	float much = 1.0;
	bool flat_ = false;
	if (kind < 0.5) {
		s *= 0.7 + 0.6 * age;
		if (size > 0.46 && size < 0.6) { tile = 40.0 + floor(seed * 3.99); flip.y = -1.0; }
		else { tile = (seed > 0.5 ? 32.0 : 24.0) + floor(age * 7.99); flip.x = fract(seed * 7.0) > 0.5 ? 1.0 : -1.0; }
	} else if (kind < 2.5) { o.z += age * INSTANCE_CUSTOM.y * road_speed; s *= 0.15 + 0.85 * sqrt(age); tile = 48.0; much = left; flat_ = true; }
	else if (kind < 3.5) { much = left; }
	else if (kind < 4.5) { tile = 48.0; flat_ = true; }
	else if (kind < 5.5) { s *= 0.45 + 0.7 * sqrt(age); o.y += age * 0.7; o.z += age * INSTANCE_CUSTOM.y * road_speed; tile = 44.0 + floor(seed * 3.99); much = left * left; }
	else if (kind > 7.5) { tile = 55.0 + floor(seed * 2.99); own = 1.0; flip.y = -1.0; much = min(1.0, left * 3.0); }          // a rocket's flame: red says which way it is turned
	else if (kind > 6.5) { tile = 50.0 + floor(seed * 3.99); own = 1.0; flip = vec2(fract(seed * 7.0) > 0.5 ? 1.0 : -1.0, -1.0); s *= 0.85 + 0.3 * age; much = left; }          // a gun's flash
	else { s *= 0.80 + 0.34 * pow(age, 0.45); o.y += age * 0.7; tile = floor(age * 23.99); own = 1.0; flip = vec2(fract(seed * 7.0) > 0.5 ? 1.0 : -1.0, 1.0); }
	vec2 p = q * s;
	if (kind > 7.5) { p.y -= 0.86 * s; float a = (COLOR.r - 0.5) * 6.2832; p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
	else if (kind > 6.5) { p.y += 0.60 * s; float a = (COLOR.r - 0.5) * 6.2832; p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
	if (flat_) { VERTEX = o + vec3(p.x, 0.0, p.y); }
	else { VERTEX = o + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y; }
	if ((kind > 5.5 && kind < 6.5) || (kind > 2.5 && kind < 3.5)) { vec3 to = CAMERA_POSITION_WORLD - VERTEX; VERTEX += normalize(to) * min(size * 1.3, length(to) * 0.3); }

	vec2 c = q * flip;
	uv = (place(tile, 8.0) + 0.5 + c * 0.5) / 8.0;
	col = vec4((own > 0.5 ? vec3(1.0) : COLOR.rgb) * (flat_ ? vec3(1.0, 0.80, 0.60) : vec3(1.0)), much);
}
void fragment() {
	vec4 t = texture(sheet, uv);
	ALBEDO = mix(col.rgb * t.r + vec3(1.0, 0.96, 0.78) * t.g, t.rgb, own) * col.a;
	ALPHA = t.a * col.a;
}
