shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
// The far picture behind everything; it stays put while the road runs.
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
void fragment() { ALBEDO = texture(picture, UV).rgb; }
