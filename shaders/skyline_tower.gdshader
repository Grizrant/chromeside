// Towers seen from high up. INSTANCE_CUSTOM: seed, kind (0 flats, 1 glass, 2 slab with long windows), how many windows are lit, neon hue (0 for none).
shader_type spatial;
render_mode unshaded;
#include "res://shaders/skyline.gdshaderinc"

varying vec3 lp; // metres on the building, from the middle of its foot
varying vec3 wp;
varying flat vec3 ln;
varying flat vec3 wn;
varying flat vec3 sc;
varying flat vec4 who;

void vertex() {
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * sc;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ln = NORMAL;
	wn = normalize(MODEL_MATRIX[0].xyz * NORMAL.x / sc.x + MODEL_MATRIX[1].xyz * NORMAL.y / sc.y + MODEL_MATRIX[2].xyz * NORMAL.z / sc.z);
	who = INSTANCE_CUSTOM;
}

void fragment() {
	float id = floor(who.x * 251.0) + 1.0;
	int kind = int(who.y * 4.0 + 0.5);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = normalize(wp - eye);
	float day = 1.0 - night_amount;
	vec3 sky = mix(vec3(0.03, 0.032, 0.06), vec3(0.62, 0.6, 0.58), clamp(day * 1.25, 0.0, 1.0));
	float sun = max(0.0, dot(wn, normalize(vec3(0.55, 0.6, 0.45)))) * day * 0.7;
	vec3 paint = mix(vec3(0.16, 0.155, 0.16), vec3(0.24, 0.19, 0.16), hash(vec2(id, 3.0))) * (0.6 + 0.7 * hash(vec2(id, 5.0)));
	vec3 col;
	if (ln.y > 0.5) {
		// a roof: gravel, a lighter rim, a few vents, and a landing circle here and there
		vec2 rim = sc.xz * 0.5 - abs(lp.xz);
		float edge = min(rim.x, rim.y);
		vec2 g = floor(lp.xz / 2.4);
		float vent = step(0.8, hash(g + id)) * step(1.5, edge);
		col = paint * (0.45 + 0.2 * hash(floor(lp.xz * 1.7))) * (1.0 + vent * 0.8) * (sky * 1.3 + sun * 1.4);
		col *= 1.0 + 0.7 * step(edge, 0.7);
		float ring = length(lp.xz);
		float pad = step(0.72, hash(vec2(id, 11.0))) * step(9.0, min(sc.x, sc.z) * 0.5);
		col += pad * vec3(1.0, 0.75, 0.3) * smoothstep(0.35, 0.1, abs(ring - 6.0)) * mix(0.35, 0.9, night_amount);
	} else {
		bool side = abs(ln.x) > 0.5;
		float u = side ? lp.z : lp.x;
		float half_w = (side ? sc.z : sc.x) * 0.5;
		float v = lp.y;
		vec2 cell = kind == 1 ? vec2(2.4, 3.9) : (kind == 2 ? vec2(5.2, 4.2) : vec2(3.1, 3.7));
		vec4 hole = kind == 1 ? vec4(0.06, 0.94, 0.12, 0.96) : (kind == 2 ? vec4(0.04, 0.96, 0.38, 0.78) : vec4(0.24, 0.76, 0.3, 0.8));
		vec2 g = vec2(u, v) / cell + vec2(side ? 7.0 : 0.0, 0.0);
		vec2 c = floor(g);
		vec2 f = fract(g);
		vec2 px = fwidth(vec2(u, v)) / cell;
		vec2 soft = px * 0.7 + 0.004;
		float pane = smoothstep(hole.x - soft.x, hole.x + soft.x, f.x) * smoothstep(hole.y + soft.x, hole.y - soft.x, f.x)
			* smoothstep(hole.z - soft.y, hole.z + soft.y, f.y) * smoothstep(hole.w + soft.y, hole.w - soft.y, f.y);
		float part = (hole.y - hole.x) * (hole.w - hole.z);
		float far = clamp(max(px.x, px.y) * 1.8 - 0.7, 0.0, 1.0); // windows too small to see become an even shine
		pane = mix(pane, part, far);
		pane *= step(1.2, half_w - abs(u)) * step(3.0, v) * step(v, sc.y - 1.6);
		// who is awake: single rooms, whole floors in the offices, and none at all behind shutters
		float awake = step(1.0 - who.z, hash(c + id * 1.7));
		float floor_on = step(kind == 0 ? 0.97 : 0.8, hash(vec2(c.y, id)));
		awake = max(awake, floor_on * step(0.12, hash(c + 31.0)));
		float share = mix(awake, clamp(who.z + (kind == 0 ? 0.02 : 0.15), 0.0, 1.0), far);
		float tint = hash(c * vec2(1.0, 3.0) + id * 0.7);
		vec3 lamp = tint < 0.55 ? vec3(1.0, 0.62, 0.28) : (tint < 0.8 ? vec3(1.0, 0.85, 0.65) : (tint < 0.93 ? vec3(0.5, 0.8, 1.0) : vec3(1.0, 0.35, 0.65)));
		lamp = mix(lamp, vec3(0.95, 0.7, 0.45), far);
		lamp = mix(lamp, hash(vec2(id, 23.0)) < 0.5 ? vec3(0.42, 0.7, 1.0) : vec3(1.0, 0.72, 0.42), kind == 1 ? 0.65 : 0.0);
		// a ceiling lamp, furniture in the dark below it, and here and there a blind
		float room = mix(0.45 + 0.75 * f.y, 0.85, far) * (0.2 + 1.1 * pow(hash(c + 77.0), 1.6));
		room *= 1.0 - 0.75 * step(0.72, hash(c + 5.0)) * step(0.55, f.y) * (1.0 - far);
		float flick = 1.0 - 0.5 * step(0.985, hash(c + id)) * step(0.5, fract(TIME * (0.7 + hash(c)) * 2.0));
		vec3 wall = paint * (0.75 + 0.35 * hash(vec2(floor(u / 9.0), id))) * (0.86 + 0.14 * step(0.08, f.y));
		wall *= 1.0 - 0.35 * smoothstep(0.35, 0.0, half_w - abs(u)); // corners
		wall *= sky * (0.75 + 0.35 * wn.z) + sun * 1.5;
		float up = v / sc.y;
		float street = exp(-max(wp.y - STREET, 0.0) / 24.0);
		wall += paint * street_light(wp.xz) * street * 1.5 * night_amount; // the light of the streets
		// the sky in the glass
		float fres = pow(1.0 - abs(dot(ray, wn)), 3.0);
		vec3 up_there = mix(horizon * 0.7, vec3(0.4, 0.45, 0.52), day) * (0.5 + 0.5 * up);
		vec3 glass = up_there * (0.16 + 0.75 * fres) * mix(0.55, 1.0, day);
		glass += lamp * share * room * flick * mix(0.28, kind == 1 ? 0.5 : 0.72, night_amount);
		col = mix(wall, glass, pane);
		// neon along the corners, or in rings round the top
		if (who.w > 0.004) {
			vec3 neon = 0.5 + 0.5 * cos(TAU * (who.w + vec3(0.0, 0.33, 0.67)));
			neon = mix(neon, vec3(1.0), 0.08);
			float style = hash(vec2(id, 17.0));
			float w = 0.35 + 0.6 * fwidth(u);
			float strip = style < 0.45 ? smoothstep(w, w * 0.5, abs(half_w - abs(u) - 0.6))
				: (style < 0.8 ? step(up, 0.985) * step(0.78, up) * smoothstep(0.5 + fwidth(v), 0.2, abs(mod(sc.y - v, 7.0) - 3.5)) : smoothstep(w * 1.4, w * 0.6, abs(u)));
			col += neon * strip * mix(0.35, 1.2, night_amount);
			col += neon * 0.10 * night_amount * smoothstep(8.0, 0.0, style < 0.45 ? half_w - abs(u) : 8.0);
		}
	}
	ALBEDO = through_air(col, wp, eye);
}
