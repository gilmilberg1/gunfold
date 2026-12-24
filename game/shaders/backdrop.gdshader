shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// The far picture behind everything; it stays put while the road runs.
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform float part = 1.0;      // the picture may hold only the upper share of the view
void fragment() { ALBEDO = texture(picture, vec2(UV.x, min(UV.y / part, 0.997))).rgb; }
