// Wet asphalt / paving: puddles, rain ripples, lane paint. Drives screen-space reflections.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.035, 0.037, 0.055);
uniform float paving = 0.0; // 1 = tiled sidewalk
uniform float road_paint = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float wetness;
global uniform float rain_amount;

varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

vec2 ripple(vec2 p, float t) {
	vec2 n = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.3 + float(i) * 0.7) + float(i) * 17.3;
		vec2 id = floor(q);
		vec2 f = fract(q) - 0.5 - (vec2(hash(id), hash(id + 3.1)) - 0.5) * 0.4;
		float ph = fract(t * 1.3 + hash(id + 9.7));
		float d = length(f);
		float w = sin((d - ph * 0.5) * 55.0) * smoothstep(0.06, 0.0, abs(d - ph * 0.45)) * (1.0 - ph);
		n += normalize(f + 1e-4) * w;
	}
	return n;
}

// distance to the nearest road centre line on one axis (roads every 40 m at -100..100)
float road_dist(float v) { return abs(mod(v + 20.0 + 20.0, 40.0) - 20.0); }

// thin dark lines where two noise fields cross their middle value
float cracks(vec2 p, float width) {
	float a = abs(texture(noise, p * 0.047).r - 0.5);
	float b = abs(texture(noise, p * 0.029 + 0.37).r - 0.52);
	return max(1.0 - smoothstep(0.0, width, a), 1.0 - smoothstep(0.0, width * 0.7, b));
}

void fragment() {
	float px = max(fwidth(wpos.x), fwidth(wpos.z));
	float near = 1.0 - smoothstep(0.03, 0.2, px); // drop fine detail before it shimmers
	float n1 = texture(noise, wpos.xz * 0.018).r;
	float n2 = texture(noise, wpos.xz * 0.21).r;
	float puddle = smoothstep(0.50, 0.62, n1 * 0.85 + n2 * 0.15) * wetness;
	float n3 = texture(noise, wpos.xz * 0.06 + 0.5).r;
	vec3 col = base_color * (0.6 + 0.8 * n2) * (0.65 + 0.7 * n3);
	float rough = 0.78;
	float metal = 0.0;
	if (paving > 0.5) {
		vec2 tile = fract(wpos.xz / 1.6);
		float seam = max(step(tile.x, 0.025), step(tile.y, 0.025));
		col *= 1.0 - seam * 0.55;
		vec2 slab = floor(wpos.xz / 1.6);
		float sh = hash(slab);
		col *= 0.7 + 0.55 * sh;
		// missing slabs show wet grit, a few were swapped for steel plate or grating
		if (sh > 0.94) {
			col = vec3(0.03, 0.027, 0.025) * (0.5 + n2);
			puddle = max(puddle, wetness * smoothstep(0.4, 0.55, n2));
		} else if (sh > 0.91) {
			vec2 bar = fract(wpos.xz / vec2(0.1, 0.8));
			float hole = step(0.4, bar.x) * step(0.08, bar.y) * (1.0 - seam);
			col = mix(vec3(0.12, 0.11, 0.115), vec3(0.004), mix(0.5, hole, near));
			metal = 0.7 * (1.0 - hole);
			rough = 0.5;
		} else {
			col *= 1.0 - 0.75 * cracks(wpos.xz * 1.7 + sh * 9.0, 0.012) * step(0.45, hash(slab + 7.0)) * near;
		}
		// gum, spills and boot dirt
		vec2 spot = wpos.xz * 1.9;
		float gum = smoothstep(0.09, 0.06, length(fract(spot) - 0.2 - 0.6 * vec2(hash(floor(spot)), hash(floor(spot) + 5.0))));
		col *= 1.0 - gum * 0.45 * step(0.6, hash(floor(spot) + 2.0)) * near;
		col *= 0.6 + 0.4 * smoothstep(0.3, 0.55, n3);
		puddle *= 0.75;
	}
	if (road_paint > 0.5) {
		float dx = road_dist(wpos.x);
		float dz = road_dist(wpos.z);
		float paint = 0.0;
		float off = min(dx, dz); // metres from the nearest centre line
		bool cross_ = dx < 4.5 && dz < 4.5;
		// repairs: rectangles of newer, darker asphalt with tar along the edges
		vec2 pc = wpos.xz / vec2(5.3, 4.1);
		vec2 pid = floor(pc);
		vec2 pf = abs(fract(pc) - 0.5);
		float patch_ = step(0.68, hash(pid + 4.0)) * step(pf.x, 0.22 + 0.2 * hash(pid)) * step(pf.y, 0.2 + 0.22 * hash(pid + 1.0));
		col *= 1.0 - 0.42 * patch_;
		rough = mix(rough, 0.62, patch_);
		col *= 1.0 - 0.8 * cracks(wpos.xz, 0.016) * (1.0 - patch_ * 0.8) * near;
		// tyre-polished lanes and an oily middle, from when cars still drove here
		float lane = smoothstep(0.55, 0.2, abs(abs(off - 2.2) - 0.8));
		if (!cross_) { col *= 1.0 - 0.22 * lane; rough -= 0.12 * lane; }
		float oil = smoothstep(0.6, 0.72, texture(noise, wpos.xz * 0.11 + 0.2).r);
		col = mix(col, vec3(0.008, 0.008, 0.011), oil * 0.75);
		rough = mix(rough, 0.25, oil * 0.7);
		// gutter grates against the kerb
		vec2 along = dx < dz ? vec2(dx, wpos.z) : vec2(dz, wpos.x);
		float gd = abs(fract(along.y / 10.0) - 0.5) * 10.0;
		if (!cross_ && along.x > 3.95 && along.x < 4.4 && gd < 0.55) {
			float slot = step(0.45, fract(along.y / 0.12));
			col = mix(vec3(0.1, 0.09, 0.09), vec3(0.003), mix(0.5, slot, near));
			rough = 0.45;
			metal = 0.6 * (1.0 - slot);
			puddle = 0.0;
		} else if (!cross_ && along.x > 3.6) {
			puddle = max(puddle, wetness * smoothstep(3.6, 4.4, along.x + (n2 - 0.5)) * 0.85); // water stands in the gutter
		}
		// manhole covers, off centre, one per stretch of road
		vec2 mp = vec2(along.x - 1.5, (abs(fract(along.y / 20.0) - 0.5) - 0.25) * 20.0);
		float md = length(mp);
		if (!cross_ && md < 0.62) {
			float ringy = step(0.5, md) * step(md, 0.55);
			vec2 stud = fract(mp / 0.14) - 0.5;
			col = vec3(0.11, 0.1, 0.1) * (0.6 + 0.8 * n2) * (1.0 - 0.6 * ringy) * (1.0 - 0.35 * step(length(stud), 0.25) * near);
			rough = 0.42;
			metal = 0.75;
			puddle *= 0.3;
		}
		if (dx < 4.5 && dz > 4.5) {
			paint = step(dx, 0.11) * step(fract(wpos.z / 6.0), 0.5);
			paint = max(paint, step(abs(dx - 4.1), 0.07));
			paint = max(paint, step(abs(dz - 6.0), 1.1) * step(fract(wpos.x / 1.1), 0.5) * step(dx, 3.8));
		}
		if (dz < 4.5 && dx > 4.5) {
			paint = step(dz, 0.11) * step(fract(wpos.x / 6.0), 0.5);
			paint = max(paint, step(abs(dz - 4.1), 0.07));
			paint = max(paint, step(abs(dx - 6.0), 1.1) * step(fract(wpos.z / 1.1), 0.5) * step(dz, 3.8));
		}
		paint *= smoothstep(0.38, 0.56, n2 * 0.6 + n3 * 0.4) * (1.0 - patch_) * (1.0 - oil) * (1.0 - metal);
		col = mix(col, vec3(0.3, 0.29, 0.26), paint * 0.85);
		rough = mix(rough, 0.45, paint);
	}
	float damp = wetness * 0.6;
	ALBEDO = col * mix(1.0, 0.55, max(damp, puddle));
	ROUGHNESS = mix(mix(rough, 0.32, damp), 0.04, puddle);
	SPECULAR = 0.55;
	METALLIC = max(puddle * 0.25, metal);
	vec3 nm = texture(grain_normal, wpos.xz * 0.22).rgb;
	vec2 r = ripple(wpos.xz, TIME) * rain_amount * puddle;
	nm.xy = mix(nm.xy, vec2(0.5), puddle) + r * 0.22;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = paving > 0.5 ? 0.35 : 0.6;
}
