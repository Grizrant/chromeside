// LED advertising walls: visible pixels, scan roll, dropouts, and a few looping pictures.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 color_a : source_color;
uniform vec3 color_b : source_color;
uniform float mode = 0.0; // 0 the watching eye, 1 falling chart, 2 sunset grid, 3 barcode face
uniform float aspect = 1.0; // width / height
uniform float power = 1.0;

float h1(float x) { return fract(sin(x * 91.7) * 43758.5453); }

void fragment() {
	vec2 res = vec2(110.0 * aspect, 110.0);
	vec2 uv = UV;
	float tick = floor(TIME * 7.0);
	float slip = step(0.965, h1(tick + floor(uv.y * 14.0) * 3.1));
	uv.x += slip * (h1(tick) - 0.5) * 0.2;
	vec2 q = (floor(uv * res) + 0.5) / res;
	vec2 p = (q - 0.5) * vec2(aspect, -1.0) * 2.0; // -1..1 up
	vec3 col = vec3(0.0);
	if (mode < 0.5) {
		p /= min(1.0, aspect);
		vec2 aim = vec2(sin(floor(TIME * 0.5) * 2.4), cos(floor(TIME * 0.5) * 1.7) * 0.4) * 0.16;
		float blink = smoothstep(0.0, 0.12, abs(fract(TIME * 0.13) - 0.5));
		float lid = (1.0 - p.x * p.x * 1.25) * 0.55 * blink;
		float eye = smoothstep(0.02, -0.02, abs(p.y) - lid);
		float r = length(p - aim);
		float iris = smoothstep(0.36, 0.33, r) * (0.5 + 0.5 * sin(atan(p.y - aim.y, p.x - aim.x) * 24.0) * smoothstep(0.1, 0.33, r));
		col = color_b * 0.10 * (0.6 + 0.4 * sin(q.y * 40.0 - TIME * 2.0));
		col = mix(col, color_a * 0.28, eye);
		col = mix(col, color_a * 1.5, eye * iris);
		col = mix(col, vec3(0.0), eye * smoothstep(0.15, 0.13, r));
		col += color_a * smoothstep(0.035, 0.0, abs(abs(p.y) - lid)) * step(abs(p.x), 0.9) * 1.2;
	} else if (mode < 1.5) {
		float x = floor(q.x * 16.0);
		float bar = 0.85 - x / 16.0 * 0.62 + 0.14 * sin(x * 2.1 + floor(TIME * 2.0));
		float up = 1.0 - q.y;
		col = color_b * 0.07 + color_b * 0.12 * step(0.94, fract(up * 6.0));
		col += color_a * step(up, bar * 0.8) * step(0.15, fract(q.x * 16.0)) * (0.25 + 0.8 * up);
	} else if (mode < 2.5) {
		float sun = smoothstep(0.62, 0.6, length(p - vec2(0.0, 0.15))) * step(0.12, fract(p.y * 7.0 - TIME * 0.2) + step(0.2, p.y));
		col = mix(color_b * 0.12, color_a * (0.8 + 0.5 * p.y), sun);
		if (p.y < -0.35) {
			float z = 0.35 / (-p.y - 0.2);
			float grid = max(step(0.9, fract(p.x * z * 3.0)), step(0.86, fract(z * 3.0 + TIME * 0.5)));
			col = color_b * (0.05 + grid * 0.8);
		}
	} else {
		float head = smoothstep(0.02, 0.0, length(p * vec2(1.25, 0.85) - vec2(0.0, 0.12)) - 0.52);
		float body = smoothstep(0.02, 0.0, length((p - vec2(0.0, -1.25)) * vec2(0.75, 1.0)) - 0.72);
		float s = max(head, body);
		float code = step(0.5, h1(floor(q.x * 46.0))) * step(abs(p.y - 0.22), 0.13);
		col = mix(color_b * 0.16 * (0.7 + 0.3 * sin(q.y * 60.0 + TIME * 3.0)), color_a * (0.3 + 0.3 * q.y), s);
		col = mix(col, color_a * 1.6 * code, step(abs(p.y - 0.22), 0.13) * head);
	}
	// gaps between the LEDs, and a refresh band rolling down
	vec2 led = fract(UV * res);
	float far = clamp(fwidth(UV.x) * res.x * 1.5, 0.0, 1.0);
	float dots = mix(smoothstep(0.0, 0.25, led.x) * smoothstep(0.0, 0.25, led.y), 0.75, far);
	float roll = 1.0 + 0.35 * smoothstep(0.12, 0.0, abs(fract(TIME * 0.17) - UV.y));
	float dead = step(0.97, h1(floor(UV.x * 7.0) + floor(UV.y * 9.0) * 13.0)); // broken panels
	ALBEDO = vec3(0.01);
	ROUGHNESS = 0.35;
	EMISSION = col * dots * roll * (1.0 - dead * 0.85) * power;
}
