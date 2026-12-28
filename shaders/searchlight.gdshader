// A beam from a roof into the smog. It only shows at night.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float night_amount;
uniform vec3 colour : source_color = vec3(0.6, 0.75, 1.0);
varying float up;

void vertex() {
	up = VERTEX.y / 240.0 + 0.5;
}

void fragment() {
	float across = abs(dot(NORMAL, VIEW));
	float a = pow(across, 2.5) * pow(1.0 - up, 1.6) * 0.16 * smoothstep(0.6, 0.95, night_amount);
	ALBEDO = colour * a;
	ALPHA = 1.0;
}
