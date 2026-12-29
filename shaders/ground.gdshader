// Wet asphalt / paving: puddles, rain ripples, lane paint. Drives screen-space reflections.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.035, 0.037, 0.055);
uniform float paving = 0.0; // 1 = pavement, 2 = kerb stones
uniform float joined = 0.0; // pavement laid over a street: 1 over one that ran north, 2 over one that ran east
instance uniform vec4 closed = vec4(0.0); // sides of the block without a street: east, south, west, north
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

// thin dark lines where two noise fields cross their middle value
float cracks(vec2 p, float width) {
	float a = abs(texture(noise, p * 0.047).r - 0.5);
	float b = abs(texture(noise, p * 0.029 + 0.37).r - 0.52);
	return max(1.0 - smoothstep(0.0, width, a), 1.0 - smoothstep(0.0, width * 0.7, b));
}

// a rectangle with round corners, negative inside
float pill(vec2 p, vec2 half_, float r) {
	vec2 q = abs(p) - half_ + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// The kerb of a block: x = metres out from it (negative on the pavement), y = metres along it, round the corners too.
vec2 kerb(vec2 p) {
	if (joined > 1.5) return vec2(abs(p.x) - 15.7, p.y);
	if (joined > 0.5) return vec2(abs(p.y) - 15.7, p.x);
	if ((p.x > 0.0 ? closed.x : closed.z) > 0.5) p.x = 0.0;
	if ((p.y > 0.0 ? closed.y : closed.w) > 0.5) p.y = 0.0;
	p = abs(p);
	vec2 q = p - 11.5;
	float along = q.x > q.y ? p.y : 29.6 - p.x;
	if (q.x > 0.0 && q.y > 0.0) along = 11.5 + 4.2 * atan(q.y, q.x);
	return vec2(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 4.2, along);
}

void fragment() {
	float px = max(fwidth(wpos.x), fwidth(wpos.z));
	float near = 1.0 - smoothstep(0.03, 0.2, px); // drop fine detail before it shimmers
	float n1 = texture(noise, wpos.xz * 0.018).r;
	vec2 on = paving > 1.5 ? vec2(UV.x, UV.y * 0.07) : wpos.xz; // the kerb has a face as well as a top
	float n2 = texture(noise, on * 0.21).r;
	float puddle = smoothstep(0.50, 0.62, n1 * 0.85 + n2 * 0.15) * wetness;
	float n3 = texture(noise, wpos.xz * 0.06 + 0.5).r;
	vec3 col = base_color * (0.6 + 0.8 * n2) * (0.65 + 0.7 * n3);
	float rough = 0.78;
	float metal = 0.0;
	vec2 local = mod(wpos.xz + 20.0, 40.0) - 20.0; // from the middle of the block
	vec2 edge = kerb(local);
	if (paving > 1.5) {
		// kerb stones, worn round and stained by the gutter
		float stone = floor(UV.x / 0.9);
		float seam = 1.0 - smoothstep(0.012, 0.012 + px * 1.5, abs(fract(UV.x / 0.9) - 0.5) * -0.9 + 0.45);
		col *= (0.86 + 0.28 * hash(vec2(stone, floor(wpos.x * 0.02)))) * (1.0 - 0.6 * seam * near);
		col *= mix(0.55, 1.0, smoothstep(0.02, 0.17, wpos.y));
		rough = 0.7;
		puddle = 0.0;
	} else if (paving > 0.5) {
		float inside = -edge.x;
		float w = 0.011 + px * 0.6;
		if (inside < 1.15) {
			// a border of small setts follows the kerb, round the corners as well
			float row = floor(inside / 0.27);
			vec2 cell = vec2(fract(edge.y / 0.38 + 0.5 * mod(row, 2.0)) - 0.5, fract(inside / 0.27) - 0.5) * vec2(0.38, 0.27);
			float d = pill(cell, vec2(0.182, 0.127), 0.045);
			float sh = hash(vec2(floor(edge.y / 0.38 + 0.5 * mod(row, 2.0)), row) + floor((wpos.xz + 20.0) / 40.0));
			col *= mix(1.0, 0.78 + 0.34 * sh, near);
			col *= mix(0.86, mix(0.4, 1.0, 1.0 - smoothstep(-w, w, d)), near);
			// studs to feel underfoot where people cross
			vec2 a = abs(local);
			float cs = a.x > a.y ? a.y : a.x;
			bool open_ = (a.x > a.y ? (local.x > 0.0 ? closed.x : closed.z) : (local.y > 0.0 ? closed.y : closed.w)) < 0.5 && joined < 0.5;
			float plate = open_ ? 1.0 - smoothstep(0.0, 0.02 + px, pill(vec2(cs - 11.1, inside - 0.76), vec2(1.05, 0.38), 0.08)) : 0.0;
			vec2 stud = fract(vec2(cs, inside) / 0.13) - 0.5;
			vec3 tac = vec3(0.21, 0.15, 0.055) * (0.5 + 0.8 * n2) * mix(0.9, 0.72 + 0.6 * smoothstep(0.36, 0.26, length(stud)), near);
			col = mix(col, tac, plate * smoothstep(0.3, 0.42, n2 + 0.12));
		} else {
			// slabs in running bond, corners worn round
			float row = floor(wpos.z / 0.9);
			vec2 at = vec2(wpos.x / 1.35 + 0.5 * mod(row, 2.0), wpos.z / 0.9);
			vec2 slab = floor(at);
			float sh = hash(slab);
			vec2 cell = (fract(at) - 0.5) * vec2(1.35, 0.9);
			float d = pill(cell, vec2(0.667, 0.442), 0.07);
			float seam = smoothstep(-w, w, d);
			col *= mix(1.0, 0.88 + 0.24 * sh, 0.4 + 0.6 * near);
			// missing slabs show wet grit, a few were swapped for a grating
			if (sh > 0.965) {
				float gap = 1.0 - smoothstep(-0.05, 0.03, d + (n2 - 0.5) * 0.12);
				col = mix(col * (1.0 - seam * 0.55), vec3(0.03, 0.027, 0.025) * (0.5 + n2), gap);
				puddle = max(puddle, gap * wetness * smoothstep(0.4, 0.55, n2));
			} else if (sh > 0.945) {
				float hole = 1.0 - smoothstep(-0.008, 0.008, pill((fract(cell / vec2(0.1, 0.36)) - 0.5) * vec2(0.1, 0.36), vec2(0.028, 0.15), 0.028));
				float in_ = 1.0 - smoothstep(-w, w, d + 0.03);
				col = mix(col * 0.5, mix(vec3(0.12, 0.11, 0.115), vec3(0.004), mix(0.5, hole, near)), in_);
				metal = 0.7 * (1.0 - hole) * in_;
				rough = mix(rough, 0.5, in_);
			} else {
				col *= 1.0 - seam * mix(0.2, 0.55, near);
				col *= 1.0 - 0.75 * cracks(wpos.xz * 1.7 + sh * 9.0, 0.012) * step(0.45, hash(slab + 7.0)) * near;
			}
		}
		// gum, spills and boot dirt
		vec2 spot = wpos.xz * 1.9;
		float gum = smoothstep(0.09, 0.06, length(fract(spot) - 0.2 - 0.6 * vec2(hash(floor(spot)), hash(floor(spot) + 5.0))));
		col *= 1.0 - gum * 0.45 * step(0.6, hash(floor(spot) + 2.0)) * near;
		col *= 0.6 + 0.4 * smoothstep(0.3, 0.55, n3);
		puddle *= 0.75;
	}
	if (road_paint > 0.5) {
		vec2 mid = mod(wpos.xz + 40.0, 40.0) - 20.0; // from the nearest centre line of each road
		float dx = abs(mid.x);
		float dz = abs(mid.y);
		float aa = 0.012 + px * 0.7;
		float off = min(dx, dz);
		float open_ = smoothstep(4.0, 6.0, max(dx, dz)); // 0 where two roads meet
		// repairs: patches of newer, darker asphalt, poured rather than cut, with tar along the edge
		vec2 pc = wpos.xz / vec2(5.3, 4.1);
		vec2 pid = floor(pc);
		vec2 size = vec2(5.3, 4.1) * vec2(0.18 + 0.2 * hash(pid), 0.18 + 0.2 * hash(pid + 1.0));
		float pd = pill((fract(pc) - 0.5) * vec2(5.3, 4.1), size, min(size.x, size.y) * 0.7) + (n3 - 0.5) * 1.1 + (n2 - 0.5) * 0.25;
		float mended = step(0.68, hash(pid + 4.0));
		float patch_ = mended * (1.0 - smoothstep(-0.03, 0.03 + px, pd));
		col *= 1.0 - 0.36 * patch_;
		col *= 1.0 - 0.6 * mended * (1.0 - smoothstep(0.03, 0.08 + px, abs(pd))) * near;
		rough = mix(rough, 0.62, patch_);
		col *= 1.0 - 0.8 * cracks(wpos.xz, 0.016) * (1.0 - patch_ * 0.8) * near;
		// tyre-polished lanes and an oily middle, from when cars still drove here
		float lane = smoothstep(0.55, 0.2, abs(abs(off - 2.2) - 0.8)) * open_;
		col *= 1.0 - 0.22 * lane;
		rough -= 0.12 * lane;
		float oil = smoothstep(0.6, 0.72, texture(noise, wpos.xz * 0.11 + 0.2).r);
		col = mix(col, vec3(0.008, 0.008, 0.011), oil * 0.75);
		rough = mix(rough, 0.25, oil * 0.7);
		// a dished gutter of concrete stones runs along the kerb and round every corner
		vec2 lane_at = dx < dz ? vec2(dx, wpos.z) : vec2(dz, wpos.x);
		float gutter = 1.0 - smoothstep(0.40, 0.42 + px, edge.x);
		float gs = 1.0 - smoothstep(0.012, 0.014 + px * 1.5, 0.35 - abs(fract(edge.y / 0.7) - 0.5) * 0.7);
		vec3 dish = vec3(0.045, 0.043, 0.046) * (0.6 + 0.8 * n2) * (1.0 - 0.45 * exp(-pow((edge.x - 0.2) * 9.0, 2.0))) * (1.0 - 0.5 * gs * near);
		col = mix(col, dish, gutter * 0.9);
		// grates in the gutter
		float gd = (abs(fract(lane_at.y / 10.0) - 0.5)) * 10.0;
		float gr = pill(vec2(gd, edge.x - 0.21), vec2(0.5, 0.17), 0.06);
		float grate = (1.0 - smoothstep(-aa, aa, gr)) * step(6.0, max(dx, dz));
		float slot = 1.0 - smoothstep(-0.006, 0.01, pill(vec2((fract(lane_at.y / 0.11) - 0.5) * 0.11, edge.x - 0.21), vec2(0.03, 0.125), 0.03));
		col = mix(col, mix(vec3(0.1, 0.09, 0.09), vec3(0.003), mix(0.5, slot, near)), grate);
		rough = mix(rough, 0.45, grate);
		metal = 0.6 * (1.0 - slot) * grate;
		puddle = max(puddle, wetness * smoothstep(0.75, 0.05, edge.x + (n2 - 0.5) * 0.9) * 0.85) * (1.0 - grate); // water stands in the gutter
		// manhole covers, off centre, one per stretch of road
		vec2 mp = vec2(lane_at.x - 1.5, (abs(fract(lane_at.y / 20.0) - 0.5) - 0.25) * 20.0);
		float md = length(mp);
		float lid = (1.0 - smoothstep(0.62 - aa, 0.62 + aa, md)) * step(4.5, max(dx, dz));
		if (lid > 0.0) {
			float ringy = smoothstep(0.03 + aa, 0.03, abs(md - 0.525));
			vec2 stud = fract(mp / 0.14) - 0.5;
			vec3 iron = vec3(0.11, 0.1, 0.1) * (0.6 + 0.8 * n2) * (1.0 - 0.6 * ringy) * (1.0 - 0.35 * step(length(stud), 0.25) * near);
			col = mix(col, iron, lid);
			rough = mix(rough, 0.42, lid);
			metal = max(metal, 0.75 * lid);
			puddle *= 1.0 - 0.7 * lid;
		}
		// paint: a line along the kerb that follows the corners, dashes, crossings and a stop line before each
		float side = dx < dz ? 1.0 : -1.0; // which road this is
		vec2 r = dx < dz ? vec2(mid.x, dz) : vec2(mid.y, dx); // across it, and metres from the middle of the crossing
		float along = dx < dz ? wpos.z : wpos.x;
		float paint = 1.0 - smoothstep(0.045, 0.045 + aa, abs(edge.x - 0.62));
		float cut = step(abs(r.y - 8.9), 1.25); // no line across a crossing
		paint *= 1.0 - cut;
		if (r.y > 11.3) paint = max(paint, 1.0 - smoothstep(-aa, aa, pill(vec2(r.x, (fract(along / 5.0) - 0.5) * 5.0), vec2(0.075, 1.25), 0.07)));
		if (abs(r.x) < 3.7) paint = max(paint, 1.0 - smoothstep(-aa, aa, pill(vec2((fract(r.x / 1.04 + 0.5) - 0.5) * 1.04, r.y - 8.9), vec2(0.28, 1.1), 0.09)));
		float half_ = r.x * sign(dx < dz ? mid.y : mid.x) * side;
		paint = max(paint, 1.0 - smoothstep(-aa, aa, pill(vec2(half_ - 1.85, r.y - 10.75), vec2(1.62, 0.15), 0.08)));
		paint *= smoothstep(0.36, 0.56, n2 * 0.6 + n3 * 0.4) * (1.0 - patch_) * (1.0 - oil) * (1.0 - metal) * (1.0 - gutter);
		col = mix(col, vec3(0.3, 0.29, 0.26), paint * 0.85);
		rough = mix(rough, 0.45, paint);
	}
	float damp = wetness * 0.6;
	ALBEDO = col * mix(1.0, 0.55, max(damp, puddle));
	ROUGHNESS = mix(mix(rough, 0.32, damp), 0.04, puddle);
	SPECULAR = 0.55;
	METALLIC = max(puddle * 0.25, metal);
	vec3 nm = texture(grain_normal, on * 0.22).rgb;
	vec2 drops = ripple(wpos.xz, TIME) * rain_amount * puddle;
	nm.xy = mix(nm.xy, vec2(0.5), puddle) + drops * 0.22;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = paving > 0.5 ? 0.35 : 0.6;
}
