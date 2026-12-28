// Whatever shines by itself out there. Lights that fly take their way from INSTANCE_CUSTOM: metres a second, length of the lane, where they
// start on it (0 to 1). Without `flies` its third value makes them blink.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/skyline.gdshaderinc"
uniform vec3 colour : source_color = vec3(1.0);
uniform float power = 2.0;
uniform float flies = 0.0;
uniform float blinks = 0.0;

varying vec3 wp;
varying flat float on;

void vertex() {
	if (flies > 0.5) {
		float s = fract(INSTANCE_CUSTOM.z + TIME * INSTANCE_CUSTOM.x / INSTANCE_CUSTOM.y);
		VERTEX.x += (s - 0.5) * INSTANCE_CUSTOM.y;
		VERTEX.y += sin(TIME * 0.6 + INSTANCE_CUSTOM.z * 40.0) * 0.6;
	}
	on = mix(1.0, step(0.5, fract(TIME * 0.45 + INSTANCE_CUSTOM.z)), blinks);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = mix(colour, COLOR.rgb, flies) * power * mix(0.45, 1.0, night_amount) * on;
	if (flies > 0.5 && COLOR.a < 0.5) c = COLOR.rgb * mix(0.25, 1.4, 1.0 - night_amount); // the hull
	// light carries further than what it falls on
	vec3 eye = CAMERA_POSITION_WORLD;
	ALBEDO = through_air(c, eye + (wp - eye) * 0.55, eye);
}
