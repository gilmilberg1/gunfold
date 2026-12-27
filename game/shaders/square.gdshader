shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never;
// A street that is one picture (tools/prague.py): laid over the ground, the house fronts and the far end from the place it is seen from, so it turns and shakes like a real one.
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec3 eye = vec3(0.0, 9.0, 9.2);
uniform vec2 tilt = vec2(0.29237, 0.95630);       // sine and cosine of how far down it looks
uniform vec2 zoom = vec2(0.98486, 0.80022);       // focal length over the picture's width and height
varying vec3 p;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - eye; p = vec3(w.x, w.y * tilt.y - w.z * tilt.x, -w.y * tilt.x - w.z * tilt.y); }
void fragment() { ALBEDO = texture(picture, vec2(0.5 + zoom.x * p.x / p.z, 0.5 - zoom.y * p.y / p.z)).rgb; }
