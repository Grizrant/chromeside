// Columns of code that fall out of the city above. UV.y runs down, UV2.x is a random number per column.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(0.2, 1.0, 0.8);
varying float dice;
void vertex() {
	dice = INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float rows = 60.0;
	float row = floor(UV.y * rows);
	vec2 q = vec2(floor(UV.x * 4.0), floor(fract(UV.y * rows) * 5.0));
	float on = step(0.5, fract(sin(dot(q + vec2(row, dice * 50.0 + floor(TIME * 3.0 + dice * 9.0)), vec2(12.9898, 78.233))) * 43758.5453)) * step(q.y, 3.5);
	float fall = fract(UV.y * 1.5 - TIME * (0.12 + dice * 0.2) + dice);
	ALBEDO = color * on * pow(fall, 5.0) * 0.55 * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.85, UV.y);
}
