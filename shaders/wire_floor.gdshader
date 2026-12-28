// The ground of the Chromewire: a grid with light running along it, and a ring that spreads from where somebody came in.
shader_type spatial;
render_mode unshaded;
uniform vec3 color : source_color = vec3(0.08, 0.55, 0.6);
uniform vec3 hot : source_color = vec3(1.0, 0.12, 0.25);
uniform float alarm = 0.0;
uniform vec2 start = vec2(0.0);
uniform float ring = -1.0; // metres from the start
varying vec2 at;

float hash(float p) { return fract(sin(p * 78.233) * 43758.5453); }

float grid(vec2 p, float step_, float w) {
	vec2 q = abs(fract(p / step_ + 0.5) - 0.5) * step_;
	vec2 px = max(fwidth(p), vec2(1e-5));
	vec2 l = (1.0 - smoothstep(vec2(w), vec2(w) + px * 1.5, q)) * clamp(1.0 - px * 2.0 / step_, vec2(0.0), vec2(1.0));
	return max(l.x, l.y);
}

void vertex() { at = VERTEX.xz; }

void fragment() {
	vec3 c = mix(color, hot, alarm);
	float fine = grid(at, 2.0, 0.012);
	float wide = grid(at, 10.0, 0.04);
	float row = floor(at.y / 2.0 + 0.5);
	float run = smoothstep(0.96, 1.0, fract(at.x / 60.0 * (hash(row) > 0.5 ? 1.0 : -1.0) + TIME * (0.1 + 0.2 * hash(row + 7.0)) + hash(row)));
	float on_row = 1.0 - smoothstep(0.03, 0.03 + fwidth(at.y) * 1.5, abs(at.y - row * 2.0));
	float wave = ring < 0.0 ? 0.0 : smoothstep(6.0, 0.0, abs(length(at - start) - ring)) * smoothstep(170.0, 60.0, ring);
	ALBEDO = vec3(0.002, 0.008, 0.013) + c * (fine * 0.14 + wide * 0.38 + run * on_row * 1.3) + c * wave * (0.05 + fine * 1.2);
}
