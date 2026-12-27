// Walls, floor and ceiling of an interior. One-sided, so a camera pushed against a wall still sees the room.
shader_type spatial;
render_mode cull_back;

uniform vec3 wall_a : source_color = vec3(0.3); // lower part
uniform vec3 wall_b : source_color = vec3(0.4); // upper part
uniform vec3 floor_a : source_color = vec3(0.2);
uniform vec3 floor_b : source_color = vec3(0.15);
uniform int wall_kind = 0;  // 0 plaster, 1 tiles, 2 metal panels, 3 bare concrete, 4 slats
uniform int floor_kind = 0; // 0 tiles, 1 boards, 2 concrete, 3 plate, 4 carpet
uniform float grime = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line(float x, float w, float px) { return 1.0 - smoothstep(w, w + px * 1.5, abs(x)); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos.x -= 1000.0; // rooms are built far from the city; keep the numbers small
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	bool wall = abs(wnorm.y) < 0.5;
	vec2 p = wall ? vec2(abs(wnorm.x) > 0.5 ? wpos.z : wpos.x, wpos.y) : wpos.xz;
	float px = max(fwidth(p.x), fwidth(p.y)) + 0.001;
	float n1 = texture(noise, p * 0.11).r;
	float n2 = texture(noise, p * 0.47 + 0.3).r;
	vec3 col;
	float rough = 0.75;
	float metal = 0.0;
	float seam = 0.0;
	if (wall) {
		float low = 1.0 - smoothstep(1.78, 1.78 + px, p.y);
		col = mix(wall_b, wall_a, low);
		if (wall_kind == 1) {
			vec2 t = p / vec2(0.5, 0.25);
			t.x += 0.5 * mod(floor(t.y), 2.0);
			vec2 f = fract(t);
			seam = max(line(min(f.x, 1.0 - f.x) * 0.5, 0.008, px), line(min(f.y, 1.0 - f.y) * 0.25, 0.008, px));
			col *= 0.88 + 0.24 * hash(floor(t));
			rough = 0.25 + 0.3 * n2;
		} else if (wall_kind == 2) {
			vec2 f = fract(p / vec2(1.6, 2.6));
			seam = max(line(min(f.x, 1.0 - f.x) * 1.6, 0.015, px), line(min(f.y, 1.0 - f.y) * 2.6, 0.015, px));
			vec2 r = min(f, 1.0 - f) * vec2(1.6, 2.6);
			col *= 1.0 + 0.5 * (1.0 - smoothstep(0.02, 0.03 + px, length(r - 0.12)));
			metal = 0.6;
			rough = 0.42 + 0.25 * n2;
		} else if (wall_kind == 3) {
			vec2 f = fract(p / vec2(2.4, 1.8));
			seam = 0.7 * max(line(min(f.x, 1.0 - f.x) * 2.4, 0.01, px), line(min(f.y, 1.0 - f.y) * 1.8, 0.01, px));
			vec2 h = abs(fract(p / vec2(1.2, 0.9)) - 0.5) * vec2(1.2, 0.9);
			seam = max(seam, 0.8 * (1.0 - smoothstep(0.035, 0.035 + px, length(h))));
			rough = 0.9;
		} else if (wall_kind == 4) {
			float s = fract(p.x / 0.22);
			col *= 0.7 + 0.45 * smoothstep(0.0, 0.25, s) * smoothstep(1.0, 0.75, s);
			seam = line(min(s, 1.0 - s) * 0.22, 0.012, px);
			rough = 0.5;
		}
		seam = max(seam, line(p.y - 1.78, 0.03, px) * 0.8);
		float run = smoothstep(0.55, 0.75, texture(noise, vec2(p.x * 0.33, p.y * 0.03)).r);
		col *= 1.0 - run * 0.6 * grime;
		col *= 1.0 - (1.0 - smoothstep(0.0, 0.7, p.y + n2 * 0.4)) * 0.6 * grime;
		col = mix(col, vec3(0.16, 0.13, 0.11) * n2, smoothstep(0.66, 0.74, n1) * grime); // plaster has come away
	} else if (wnorm.y > 0.0) {
		vec2 t = p / 1.25;
		if (floor_kind == 0) {
			vec2 f = min(fract(t), 1.0 - fract(t)) * 1.25;
			seam = line(min(f.x, f.y), 0.012, px);
			col = mix(floor_a, floor_b, mod(floor(t.x) + floor(t.y), 2.0));
			rough = 0.22 + 0.4 * n2 * grime + 0.1;
		} else if (floor_kind == 1) {
			vec2 q = vec2(p.x / 0.42, p.y / 3.2 + hash(vec2(floor(p.x / 0.42), 1.0)));
			vec2 f = min(fract(q), 1.0 - fract(q)) * vec2(0.42, 3.2);
			seam = line(min(f.x, f.y), 0.008, px);
			col = mix(floor_a, floor_b, hash(floor(q))) * (0.8 + 0.4 * texture(noise, p * vec2(1.3, 0.09)).r);
			rough = 0.45;
		} else if (floor_kind == 2) {
			col = mix(floor_a, floor_b, n1);
			seam = line(abs(n1 - 0.5), 0.004, 0.004) * 0.7;
			rough = 0.5 + 0.35 * n2;
		} else if (floor_kind == 3) {
			vec2 q = p / 0.16;
			vec2 f = fract(q) - 0.5;
			float d = mod(floor(q.x) + floor(q.y), 2.0) < 0.5 ? length(f * vec2(0.7, 2.6)) : length(f * vec2(2.6, 0.7));
			col = floor_a * (1.0 + 0.5 * (1.0 - smoothstep(0.3, 0.42, d)));
			vec2 g = min(fract(p / 2.5), 1.0 - fract(p / 2.5)) * 2.5;
			seam = line(min(g.x, g.y), 0.015, px);
			metal = 0.7;
			rough = 0.4 + 0.2 * n2;
		} else {
			col = mix(floor_a, floor_b, step(0.5, fract((p.x + p.y) * 0.8))) * (0.8 + 0.4 * n2);
			rough = 0.98;
		}
		col *= 1.0 - 0.55 * grime * smoothstep(0.45, 0.7, n1);
	} else {
		col = wall_b * 0.45 * (0.7 + 0.6 * n1);
		vec2 f = min(fract(p / 2.0), 1.0 - fract(p / 2.0)) * 2.0;
		seam = line(min(f.x, f.y), 0.02, px);
		rough = 0.9;
	}
	col *= 1.0 - seam * 0.6;
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.08, 1.0);
	METALLIC = metal;
	SPECULAR = 0.45;
	vec3 nm = texture(grain_normal, p * 0.4).rgb;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.12;
}
