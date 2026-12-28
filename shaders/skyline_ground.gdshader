// The streets far below: blocks, lamps along the kerbs, two ways of traffic, a mess of signs, and black water in the east.
shader_type spatial;
render_mode unshaded;
#include "res://shaders/skyline.gdshaderinc"
uniform float block = 58.0; // see BLOCK and ROAD in skyline.gd
uniform float road = 17.0;
uniform float shore = 330.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Cars on one axis: `along` the road, `off` its middle, which road it is, and how the ray runs along it.
vec3 cars(float along, float off, float id, float look, float px) {
	vec3 sum = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		float lane = (float(k) - 1.5) * 3.2;
		float dir = k < 2 ? 1.0 : -1.0;
		float gap = 15.0;
		float s = along * dir - TIME * (9.0 + 4.0 * hash(vec2(id, float(k)))) + 90.0 * hash(vec2(id, float(k) + 9.0));
		float n = floor(s / gap);
		float there = step(0.42, hash(vec2(n, id + float(k) * 13.0)));
		float at = (fract(s / gap) - 0.5) * gap;
		float r = 0.85 + px * 0.6;
		float beam = exp(-(at * at * 0.35 + (off - lane) * (off - lane)) / (r * r)) * 1.21 / (r * r) * (1.0 + px * 0.6);
		vec3 lamp = look * dir < 0.0 ? vec3(1.0, 0.9, 0.7) : vec3(1.0, 0.08, 0.05);
		sum += lamp * beam * there;
	}
	return sum;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 p = wp.xz - vec2(1000.0, 0.0);
	vec3 ray = normalize(wp - eye);
	float day = 1.0 - night_amount;
	float px = max(length(fwidth(p)) * 0.5, 0.02);
	vec3 col;
	float light = mix(0.35, 1.0, night_amount);
	vec2 q = p / block + 0.5;
	vec2 id = floor(q);
	vec2 m = (fract(q) - 0.5) * block; // from the middle of a block
	vec2 to_road = block * 0.5 - abs(m); // to the middle of the nearest road each way
	float on_x = smoothstep(road * 0.5 + px, road * 0.5 - px, to_road.y); // a road that runs along x
	float on_z = smoothstep(road * 0.5 + px, road * 0.5 - px, to_road.x);
	float asphalt = max(on_x, on_z);
	vec3 bounce = street_light(wp.xz) * 0.16;
	col = mix(vec3(0.05, 0.05, 0.055), vec3(0.025, 0.026, 0.03), asphalt) * mix(bounce * 14.0, vec3(4.5), day);
	// lamps along the kerbs, in pools
	float lx = exp(-pow(to_road.y - road * 0.5, 2.0) / 14.0) * (0.55 + 0.45 * cos(p.x * TAU / 14.5));
	float lz = exp(-pow(to_road.x - road * 0.5, 2.0) / 14.0) * (0.55 + 0.45 * cos(p.y * TAU / 14.5));
	col += (lx + lz) * street_light(wp.xz) * 0.42 * light * night_amount;
	// signs on the ground floors, smeared over wet pavement
	vec2 s = floor(p / 5.0);
	float sign_ = step(0.8, hash(s + 3.0)) * smoothstep(5.0, 0.0, abs(min(to_road.x, to_road.y) - road * 0.5 - 1.0));
	vec3 hue = 0.5 + 0.5 * cos(TAU * (hash(s) + vec3(0.0, 0.33, 0.67)));
	vec2 in_sign = abs(fract(p / 5.0) - 0.5);
	sign_ *= smoothstep(0.5, 0.1, in_sign.x) * smoothstep(0.5, 0.1, in_sign.y);
	col += hue * sign_ * 0.8 * light * night_amount;
	vec3 flow = cars(p.x, m.y > 0.0 ? to_road.y : -to_road.y, id.y + step(0.0, m.y), ray.x, px) * on_x;
	flow += cars(p.y, m.x > 0.0 ? to_road.x : -to_road.x, id.x + step(0.0, m.x) + 50.0, ray.z, px) * on_z;
	col += flow * 1.2 * mix(0.25, 1.0, night_amount);
	// the harbour: black, with the lights of the shore drawn out over it
	float wet = smoothstep(shore - 1.0, shore + 1.0, p.x + 14.0 * step(0.5, hash(vec2(floor(p.y / 90.0), 2.0))));
	float ripple = sin(p.y * 0.9 + TIME) * sin(p.x * 0.35 - TIME * 0.6) * 0.5 + 0.5;
	vec3 sea = mix(horizon * 0.22, vec3(0.13, 0.15, 0.17), day);
	float col_ = floor(p.y / 11.0);
	vec3 far = 0.5 + 0.5 * cos(TAU * (hash(vec2(col_, 8.0)) * 0.35 + vec3(0.0, 0.18, 0.4)));
	sea += far * step(0.55, hash(vec2(col_, 5.0))) * smoothstep(0.5, 0.0, abs(fract(p.y / 11.0) - 0.5)) * (0.25 + 0.75 * ripple) * exp(-(p.x - shore) / 60.0) * 0.6 * night_amount;
	col = mix(col, sea + ripple * 0.012, wet);
	ALBEDO = through_air(col, wp, eye);
}
