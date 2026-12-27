// All neon and lamps: COLOR.rgb is the hue, COLOR.a the energy divided by 8.
shader_type spatial;
#include "res://shaders/wind.gdshaderinc"

void vertex() {
	if (UV2.y > 1.5) VERTEX += sway(VERTEX, 1.0);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * 0.05;
	ROUGHNESS = 0.4;
	EMISSION = c * COLOR.a * 8.0;
}
