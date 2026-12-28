// Where the streets run out: the glow at the foot of the sky, up to the height of whoever looks.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 horizon : source_color = vec3(0.2, 0.12, 0.2);
uniform vec3 city_glow : source_color = vec3(0.5, 0.2, 0.25);
uniform float flash = 0.0;
varying float y;

void vertex() {
	y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (y > CAMERA_POSITION_WORLD.y + 1.0) discard;
	ALBEDO = horizon + city_glow * 0.8;
}
