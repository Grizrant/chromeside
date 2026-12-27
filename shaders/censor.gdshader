shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A solid square of coarse tiles between the camera and somebody's body. It faces every camera by itself and stands in front of
// the body, but looks as large as if it were at it. Nothing of what is behind it is used: it is drawn over, not blurred.
uniform float side = 1.5; // metres
uniform float ahead = 0.62; // metres in front of the body
varying flat float beat;

void vertex() {
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float near = max(0.2, 1.0 - ahead / max(0.01, length(at)));
	vec3 p = (at + vec3(VERTEX.xy * side, 0.0)) * near;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = (inverse(VIEW_MATRIX * MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	beat = floor(TIME * 5.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 tile = floor(UV * 9.0);
	float still = hash(tile);
	float moving = hash(tile + beat * 0.37);
	float shade = 0.35 + 0.4 * mix(still, moving, 0.35);
	vec3 c = mix(vec3(0.05, 0.16, 0.22), vec3(0.3, 0.62, 0.68), shade);
	vec2 rim = min(UV, 1.0 - UV);
	c = mix(vec3(0.2, 0.95, 0.88), c, step(0.012, min(rim.x, rim.y)));
	ALBEDO = c * c;
}
