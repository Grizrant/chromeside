// A wire between two nodes: a thin bright core with packets running along it. UV.x is metres along, UV.y across.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(1.0, 0.6, 0.1);
uniform float speed = 6.0;
void fragment() {
	float mid = 1.0 - abs(UV.y - 0.5) * 2.0;
	float packet = smoothstep(0.82, 1.0, fract((UV.x - TIME * speed) / 9.0));
	ALBEDO = color * (smoothstep(0.55, 0.9, mid) * (0.5 + packet * 2.6) + mid * mid * (0.12 + packet * 0.5));
}
