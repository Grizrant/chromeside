// Water on the floor of a shower while it runs: rings where the drops land, thinner towards the rim.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = UV - 0.5;
	float ring = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 q = p * (9.0 + float(i) * 4.0) + float(i) * 5.3;
		vec2 id = floor(q);
		float beat = TIME * (1.7 + float(i) * 0.3) + hash(id) * 7.0;
		vec2 c = vec2(hash(id + floor(beat)), hash(id + 3.0 + floor(beat))) * 0.6 + 0.2;
		float age = fract(beat);
		ring += smoothstep(0.09, 0.0, abs(length(fract(q) - c) - age * 0.45)) * (1.0 - age);
	}
	float body = smoothstep(0.5, 0.22, length(p));
	ALBEDO = vec3(0.75, 0.88, 0.95);
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	ALPHA = clamp(0.1 + ring * 0.5, 0.0, 0.7) * body * strength;
}
