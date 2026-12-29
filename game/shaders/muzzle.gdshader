shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, world_vertex_coords;
// the flash at a rifle's muzzle, from the effects' painted sheet. custom: x how old (0 to 1), y which of the pictures, z turned this far to the right
uniform sampler2D sheet : filter_linear, repeat_disable;
varying vec2 uv;
varying float left;
vec2 place(float n, float wide) { float row = floor((n + 0.5) / wide); return vec2(n - row * wide, row); }          // see card.gdshader
void vertex() {
	float tile = 50.0 + floor(INSTANCE_CUSTOM.y * 3.99), s = length(MODEL_MATRIX[0].xyz) * (0.8 + 0.35 * INSTANCE_CUSTOM.x);
	vec2 q = UV * 2.0 - 1.0, p = vec2(q.x, -q.y);
	p = vec2(p.x * 0.85, p.y + 0.62) * s; p = vec2(p.x * cos(INSTANCE_CUSTOM.z) + p.y * sin(INSTANCE_CUSTOM.z), p.y * cos(INSTANCE_CUSTOM.z) - p.x * sin(INSTANCE_CUSTOM.z));
	VERTEX = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y;
	vec3 to = CAMERA_POSITION_WORLD - VERTEX; VERTEX += normalize(to) * 0.12;
	vec2 c = q * vec2(fract(INSTANCE_CUSTOM.y * 17.0) > 0.5 ? 1.0 : -1.0, 1.0);
	uv = (place(tile, 8.0) + 0.5 + c * 0.5) / 8.0;
	left = 1.0 - INSTANCE_CUSTOM.x * INSTANCE_CUSTOM.x;
}
void fragment() { vec4 t = texture(sheet, uv); ALBEDO = t.rgb * mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.95, 0.85), left) * left; ALPHA = t.a * left * 0.55; }
