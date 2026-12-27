shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(0.2, 0.95, 0.9);
uniform float strength = 1.0;
void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float scan = 0.65 + 0.35 * step(0.45, fract(w.y * 3.0 - TIME * 1.6));
	ALBEDO = color * (0.12 + fres * 1.6) * scan * strength;
	ALPHA = clamp(0.15 + fres, 0.0, 1.0);
}
