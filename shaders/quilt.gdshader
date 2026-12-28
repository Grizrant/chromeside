shader_type spatial;
render_mode cull_disabled;
// A quilt that drapes over whoever lies under it. The mesh is flat, x and z from 0 to 1; everything else happens here,
// so that it follows the body in every frame. See scripts/quilt.gd.

uniform vec3 colour : source_color = vec3(0.3, 0.1, 0.2);
uniform vec3 hem : source_color = vec3(0.6, 0.55, 0.5);
uniform float wide = 3.0;
uniform float foot = 1.8; // where the quilt ends, z
uniform float edge = 0.9; // how far up it is drawn, z
uniform float full = 2.3; // its length when flat
uniform float pocket = 0.0; // 0 when nobody is in bed
uniform vec4 from_[12]; // limbs: one end and how thick
uniform vec4 to_[12]; // the other end and how much the quilt lies over it

varying vec2 cloth; // metres on the quilt

float drape(vec2 q, float v) {
	float y = 0.06;
	for (int i = 0; i < 12; i++) {
		vec2 a = from_[i].xz;
		vec2 way = to_[i].xz - a;
		float u = clamp(dot(q - a, way) / max(0.0001, dot(way, way)), 0.0, 1.0);
		float d = distance(q, a + way * u);
		float r = from_[i].w;
		float top = mix(from_[i].y, to_[i].y, u) + r + 0.035;
		float h = top * (1.0 - smoothstep(r * 0.4, r * 0.7 + 0.55, d)) * to_[i].w * pocket;
		// a rounded maximum: cloth does not crease where two limbs meet
		float k = 0.07;
		float m = max(k - abs(y - h), 0.0) / k;
		y = max(y, h) + m * m * k * 0.25;
	}
	float loose = clamp(1.0 - (foot - edge) / full, 0.0, 1.0);
	float rim = min(wide * 0.5 - abs(q.x), foot - q.y);
	// folds where it is pushed together, creases where it lies on somebody
	y += loose * 0.085 * (0.5 + 0.5 * sin(v * 34.0 + sin(q.x * 2.1) * 1.4)) * smoothstep(0.0, 0.25, rim);
	y += 0.012 * sin(q.x * 9.0 + sin(q.y * 4.0) * 2.0) * smoothstep(0.1, 0.4, y);
	// the upper edge is turned over
	y += 0.05 * sqrt(max(0.0, 1.0 - pow((v * full - 0.13) / 0.13, 2.0)));
	return mix(-0.24, y, smoothstep(0.0, 0.075, rim)); // tucked in
}

vec3 place(vec2 uv) {
	vec2 q = vec2((uv.x - 0.5) * wide, mix(edge, foot, uv.y));
	return vec3(q.x, drape(q, uv.y), q.y);
}

void vertex() {
	cloth = vec2((UV.x - 0.5) * wide, UV.y * full);
	vec3 p = place(UV);
	float e = 0.012;
	vec3 px = place(UV + vec2(e, 0.0)) - place(UV - vec2(e, 0.0));
	vec3 pz = place(UV + vec2(0.0, e)) - place(UV - vec2(0.0, e));
	VERTEX = p;
	NORMAL = normalize(cross(pz, px));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float mottle(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// stitched in diamonds, with a plain turned-over hem
	vec2 d = vec2(cloth.x + cloth.y, cloth.x - cloth.y) / 0.42;
	vec2 near = abs(fract(d) - 0.5);
	float stitch = smoothstep(0.42, 0.5, max(near.x, near.y));
	float is_hem = 1.0 - smoothstep(0.25, 0.27, cloth.y);
	stitch *= 1.0 - is_hem;
	float worn = 0.8 + 0.3 * mottle(cloth * 2.3) + 0.12 * mottle(cloth * 31.0);
	ALBEDO = mix(colour, hem, is_hem) * worn * (1.0 - 0.4 * stitch) * (FRONT_FACING ? 1.0 : 0.6);
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
