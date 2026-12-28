// The pillar of light over a node.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(1.0, 0.6, 0.1);
uniform float power = 1.0;
void fragment() {
	float side = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float far = smoothstep(2.0, 7.0, length(VERTEX)); // or the whole screen takes its colour when the camera backs into it
	ALBEDO = color * power * far * side * pow(clamp(UV.y * 2.0, 0.0, 1.0), 2.0) * (0.75 + 0.25 * sin(UV.y * 160.0 + TIME * 5.0));
}
