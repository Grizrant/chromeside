// Street level: a row of bays that are shuttered, open for business, bricked up or a stairwell door.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/facade.gdshaderinc"

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 face;
	float u;
	float face_w;
	wall_space(n, UV.x, face, u, face_w);
	vec3 t = vec3(-face.z, 0.0, face.x);
	float bays = max(1.0, floor((face_w - 0.8) / 2.9));
	float bw = 2.9;
	float g = u / bw + bays * 0.5;
	float id = floor(g);
	vec2 m = vec2(fract(g) * bw, wpos.y - 0.2);
	vec2 px = vec2(fwidth(u), fwidth(wpos.y)) + 0.002;
	float near = 1.0 - smoothstep(0.02, 0.09, max(px.x, px.y));
	vec2 key = vec2(id, 3.0) + face.xz * 19.0;
	bool on = abs(n.y) < 0.5 && ((g > 0.0 && g < bays) || look.w > 0.5);
	// city.gd chose what each bay is, so it can hang awnings and paint slogans where they belong
	float type = hash(key);
	if (look.w < 0.5) {
		float digits = face.z > 0.5 ? bay_plan.x : (face.x > 0.5 ? bay_plan.y : (face.z < -0.5 ? bay_plan.z : bay_plan.w));
		float digit = mod(floor(digits / pow(4.0, clamp(bays - 1.0 - id, 0.0, 7.0)) + 0.001), 4.0);
		type = digit < 0.5 ? 0.2 : (digit < 1.5 ? 0.6 : (digit < 2.5 ? 0.8 : 0.95));
	}

	float n1 = texture(noise, vec2(u * 0.05 + look.y, wpos.y * 0.07)).r;
	float n2 = texture(noise, vec2(u * 0.31, wpos.y * 0.27)).r;
	float streak = texture(noise, vec2(u * 0.4, wpos.y * 0.03 + look.y)).r;

	// tiled, soot-stained wall
	vec2 tile = fract(vec2(u / 0.6, m.y / 0.3 ));
	float grout = max(1.0 - smoothstep(0.02, 0.02 + px.x * 1.7, tile.x), 1.0 - smoothstep(0.04, 0.04 + px.y * 3.4, tile.y)) * near;
	vec3 col = mix(wall_color, vec3(0.13, 0.12, 0.13), 0.5) * (0.4 + 0.9 * n1);
	col *= 1.0 - grout * 0.45;
	col *= 0.85 + 0.3 * hash(floor(vec2(u / 0.6, m.y / 0.3)));
	float rough = 0.6 + 0.3 * n2;
	float metal = 0.1;
	float nudge = 0.0;
	vec3 emit = vec3(0.0);

	vec2 lo = vec2(0.22, 0.1);
	vec2 hi = vec2(bw - 0.22, 2.95);
	float open = on ? box2(m, lo, hi, px) : 0.0;
	vec3 ocol = col;
	float orough = rough;
	float ometal = metal;
	vec3 oemit = vec3(0.0);
	if (type < 0.42) {
		// roller shutter with old paint on it
		float s = m.y * 34.0;
		ocol = mix(vec3(0.15, 0.15, 0.17), vec3(0.2, 0.1, 0.055), smoothstep(0.45, 0.7, n2 + streak * 0.35 - 0.1)) * (0.75 + 0.35 * sin(s) * near);
		nudge = cos(s) * 0.5 * near;
		orough = 0.5;
		ometal = 0.6;
		float box = 1.0 - smoothstep(0.0, px.y, 2.62 - m.y);
		ocol = mix(ocol, vec3(0.06), box);
		// spray paint: two layers of looping line work
		float who = hash(key + 2.0);
		if (who > 0.4) {
			vec2 q = (m - vec2(0.3, 0.5)) * vec2(2.4, 2.0);
			q += (texture(noise, m * 0.13 + who).rg - 0.5).xx * vec2(1.6, 0.9);
			float loop = abs(sin(q.x * 2.3 + who * 9.0) * 0.55 + 0.95 - q.y * 0.62);
			float loop2 = abs(cos(q.x * 3.1 + who * 5.0) * 0.4 + 0.95 - q.y * 0.62);
			vec3 ink = who > 0.7 ? vec3(0.55, 0.06, 0.24) : vec3(0.08, 0.4, 0.42);
			float fade = 0.75 * box2(m, vec2(0.4, 0.35), vec2(2.5, 2.3), vec2(0.15));
			ocol = mix(ocol, ink, smoothstep(0.24, 0.2, loop) * fade);
			ocol = mix(ocol, vec3(0.5, 0.48, 0.42), smoothstep(0.09, 0.05, loop2) * fade);
			ometal *= 0.6;
		}
	} else if (type < 0.74) {
		// open shop: a room with stocked shelves behind dirty glass
		vec3 view = normalize(wpos - CAMERA_POSITION_WORLD);
		vec3 rd = vec3(dot(view, t), view.y, max(0.05, dot(view, -face)));
		vec3 room = vec3(bw, 3.0, 2.4);
		vec3 r = rd / room;
		vec3 ro = vec3(m / room.xy, 0.0);
		vec3 k = (vec3(step(0.0, r.x), step(0.0, r.y), 1.0) - ro) / (r + vec3(1e-5));
		float d = min(min(k.x, k.y), k.z);
		vec3 hit = ro + r * d;
		float hue = hash(key + 4.0);
		vec3 tint = hue < 0.35 ? vec3(1.0, 0.5, 0.2) : (hue < 0.6 ? vec3(0.55, 1.0, 0.75) : (hue < 0.8 ? vec3(0.75, 0.85, 1.0) : accent));
		vec3 c = tint * 0.3;
		float stock = hash(key + 12.0);
		if (stock > 0.5 && (d == k.z || d == k.x)) {
			// a bar or a back room: bottles behind a counter, one strip of light, somebody waiting
			float along = d == k.z ? hit.x * room.x : hit.z * room.z + 5.0;
			float high = hit.y * room.y;
			c = tint * mix(0.03, 0.2, smoothstep(0.9, 2.9, high)) * (0.75 + 0.5 * step(0.5, fract(along * 1.3)));
			c += accent * 0.9 * step(abs(high - 2.15), 0.03);
			float who = 0.7 + 1.4 * hash(key + 14.0);
			float man = step(length((vec2(along, high) - vec2(who, 1.62)) * vec2(1.15, 1.0)), 0.14);
			man = max(man, step(abs(along - who), 0.27 - 0.08 * high) * step(high, 1.5));
			if (d == k.z && stock > 0.7) c *= 1.0 - 0.9 * man;
			c = mix(c, vec3(0.03, 0.02, 0.018) + tint * 0.05, step(high, 0.95));
			c += tint * 0.4 * step(abs(high - 0.97), 0.02);
		} else if (d == k.z || d == k.x) {
			float along = d == k.z ? hit.x * room.x : hit.z * room.z + 7.0;
			float high = hit.y * room.y;
			vec2 s = vec2(along / 0.17, high / 0.42);
			vec2 sid = floor(s);
			vec2 sf = fract(s);
			float tall = 0.35 + 0.5 * hash(sid + 40.0);
			float item = step(0.12, sf.x) * step(sf.x, 0.88) * step(0.1, sf.y) * step(sf.y, tall) * step(0.18, hash(sid + 60.0));
			vec3 ic = 0.5 + 0.5 * cos(6.28 * (hue * 3.0 + 0.22 * hash(sid + 50.0) + vec3(0.0, 0.33, 0.67)));
			ic = mix(vec3(dot(ic, vec3(0.33))), ic, 0.6);
			c = mix(tint * 0.16, ic * ic * mix(vec3(1.0), tint, 0.6) * 0.9, item * near + 0.3 * (1.0 - near));
			c *= 0.45 + 0.9 * smoothstep(0.0, 1.0, sf.y); // each shelf is lit from above
			c *= step(0.08, sf.y);
			if (high > 2.55) c = tint * 0.5;
		} else if (r.y > 0.0) {
			c = tint * (abs(fract(hit.x * 2.0) - 0.5) < 0.1 ? 2.6 : 0.5);
		} else {
			c = tint * 0.14;
		}
		c *= 1.0 - hit.z * 0.35;
		float smear = smoothstep(0.5, 0.75, n2);
		oemit = c * 0.62 * (1.0 - smear * 0.4) * mix(0.55, 1.15, night_amount);
		ocol = vec3(0.02, 0.022, 0.028) + smear * 0.03;
		orough = 0.08 + smear * 0.35;
		ometal = 0.4;
		// frame, door split and a low kick panel
		float frame = 1.0 - box2(m, lo + vec2(0.07, 0.42), hi - vec2(0.07, 0.07), px);
		frame = max(frame, band(m.x, 1.86, 1.93, px.x));
		frame = max(frame, band(m.y, 2.3, 2.36, px.y));
		ocol = mix(ocol, vec3(0.06, 0.06, 0.07), frame);
		oemit *= 1.0 - frame;
		orough = mix(orough, 0.5, frame);
	} else if (type < 0.88) {
		// stairwell door under a bare lamp
		float door = box2(m, vec2(0.85, 0.05), vec2(2.05, 2.35), px);
		ocol = mix(col * 0.8, mix(vec3(0.1, 0.13, 0.13), vec3(0.17, 0.075, 0.045), n1) * (0.6 + 0.7 * n2), door);
		float slot = box2(m, vec2(1.15, 1.6), vec2(1.75, 1.95), px);
		ocol = mix(ocol, vec3(0.02), slot);
		oemit += slot * vec3(0.9, 0.35, 0.12) * 0.35;
		float lamp = box2(m, vec2(1.2, 2.5), vec2(1.7, 2.58), px);
		oemit += lamp * vec3(1.0, 0.62, 0.3) * 3.0;
		float pool = smoothstep(1.7, 0.1, length((m - vec2(1.45, 2.2)) * vec2(1.3, 0.8)));
		oemit += pool * pool * ocol * vec3(1.0, 0.55, 0.25) * 1.4;
	} else {
		// bricked up
		vec2 b = m / vec2(0.42, 0.16);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		float mortar = max(1.0 - smoothstep(0.03, 0.03 + px.x * 2.4, fract(b.x)), 1.0 - smoothstep(0.08, 0.08 + px.y * 6.0, fract(b.y)));
		ocol = vec3(0.14, 0.085, 0.075) * (0.6 + 0.8 * hash(floor(b))) * (1.0 - 0.6 * mortar * near) * (0.6 + 0.8 * n1);
	}
	col = mix(col, ocol, open);
	rough = mix(rough, orough, open);
	metal = mix(metal, ometal, open);
	emit += oemit * open;

	// sign band above the bay: back-lit, faded or dead
	if (on) {
		float sb = box2(m, vec2(0.12, 3.08), vec2(bw - 0.12, 3.62), px);
		float s = hash(key + 8.0);
		vec3 sc = s < 0.33 ? accent : (s < 0.66 ? vec3(1.0, 0.45, 0.14) : vec3(0.85, 0.9, 0.8));
		float live = type >= 0.42 && type < 0.74 ? 1.0 : step(0.8, s) * 0.5;
		if (s > 0.86) live *= 0.45 + 0.55 * step(0.35, fract(sin(floor(TIME * 11.0) + s * 77.0) * 417.3));
		float rim = 1.0 - box2(m, vec2(0.18, 3.14), vec2(bw - 0.18, 3.56), px);
		float tubes = 0.65 + 0.35 * sin(m.x * 7.0);
		col = mix(col, sc * 0.10 * (0.4 + n1), sb);
		col = mix(col, vec3(0.03), sb * rim);
		emit += sb * (1.0 - rim) * sc * live * tubes * (0.35 + 0.35 * n2);
		metal *= 1.0 - sb;
	}
	col = mix(col, col * 0.3, smoothstep(0.52, 0.75, streak) * 0.7 * (1.0 - open * 0.6));
	col *= mix(0.45, 1.0, smoothstep(0.0, 0.9, m.y + n2 * 0.4)); // splash dirt

	ALBEDO = max(col, vec3(0.0)) * (1.0 - 0.2 * wetness);
	ROUGHNESS = clamp(rough - 0.2 * wetness, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = 0.45;
	EMISSION = emit;
	vec3 nm = texture(grain_normal, vec2(u, wpos.y) * 0.4).rgb;
	nm.xy = mix(vec2(0.5), nm.xy, near * (1.0 - open * 0.7));
	nm.y += nudge * open * 0.9;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.16;
}
