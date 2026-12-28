shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Water falling from a shower head, on a cone that widens to the floor. UV.x runs round it, UV.y down.
uniform float strength = 1.0;
uniform float jets = 34.0;
uniform vec3 colour : source_color = vec3(0.75, 0.9, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = floor(jets * (1.0 + float(i) * 0.7));
		float jet = floor(UV.x * n);
		float r = hash(vec2(jet, float(i) + 3.0));
		float x = abs(fract(UV.x * n) - 0.5);
		float fall = UV.y * (2.2 + r) - TIME * (3.4 + r * 1.5) + r * 9.0;
		float drop = fract(fall);
		float on = step(0.35, hash(vec2(jet, floor(fall))));
		a += on * smoothstep(0.24, 0.05, x) * smoothstep(0.0, 0.5, drop) * smoothstep(1.0, 0.85, drop);
	}
	ALBEDO = colour;
	ALPHA = clamp(a, 0.0, 1.0) * 0.36 * strength * smoothstep(0.0, 0.04, UV.y);
}
