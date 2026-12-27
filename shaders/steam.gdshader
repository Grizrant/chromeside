// Steam from grates and vents: scrolling noise on an upright card that turns to the camera.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.6, 0.6, 0.66, 0.2);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float seed;
global uniform float wind;
global uniform float night_amount;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(dot(at.xz, vec2(0.137, 0.291)));
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(1e-4, 0.0, 0.0));
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 world = at + side * VERTEX.x * size + vec3(0.0, VERTEX.y * size, 0.0);
	world.x += VERTEX.y * VERTEX.y * size * 0.45 * wind;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5 + sin(up * 3.0 + TIME * 0.4 + seed * 6.0) * 0.08 * up) * mix(2.6, 1.0, up);
	float a = texture(noise, vec2(UV.x * 0.35 + seed, UV.y * 0.3 + TIME * 0.09), 3.0).r;
	float b = texture(noise, vec2(UV.x * 0.8 - seed, UV.y * 0.55 + TIME * 0.16), 3.0).r;
	float d = smoothstep(0.36, 0.78, a * 0.6 + b * 0.4 + 0.12);
	d *= smoothstep(0.5, 0.1, abs(x)) * smoothstep(1.0, 0.35, up) * smoothstep(0.0, 0.06, up);
	// melt into walls and ground instead of cutting through them
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) * 1.2, 0.0, 1.0);
	float close = smoothstep(1.0, 4.0, -VERTEX.z);
	ALBEDO = color.rgb * mix(1.0, 0.45, night_amount);
	ALPHA = d * color.a * soft * close;
}
