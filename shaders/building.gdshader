// City walls: recessed windows with rooms behind them, shutters, boards, panel seams, rust and water stains.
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
	int kind = int(look.x + 0.5); // 0 concrete flats, 1 corporate glass, 2 crammed tenement, 3 industrial, 4 blank concrete, 5 farm tower
	bool farm = kind == 5;
	bool glass = kind == 1 || farm;

	// window grid: cell size in metres and the opening inside it
	vec2 cell = vec2(2.1, 3.0);
	vec2 lo = vec2(0.36, 0.75);
	vec2 hi = vec2(1.74, 2.45);
	if (glass) { cell = vec2(1.7, 3.0); lo = vec2(0.05, 0.5); hi = vec2(1.65, 2.9); }
	if (kind == 2) { cell = vec2(1.6, 2.5); lo = vec2(0.22, 0.7); hi = vec2(1.38, 1.95); }
	if (kind == 3) { cell = vec2(3.2, 4.0); lo = vec2(0.5, 1.6); hi = vec2(2.7, 2.5); }
	float cols = max(1.0, floor((face_w - 1.0) / cell.x));
	float y = wpos.y - 4.4;
	vec2 g = vec2(u / cell.x + cols * 0.5, y / cell.y);
	vec2 id = floor(g);
	vec2 m = fract(g) * cell;
	vec2 px = vec2(fwidth(u), fwidth(wpos.y)) + 0.002;
	float near = 1.0 - smoothstep(0.03, 0.14, max(px.x, px.y)); // fine detail fades out far away
	bool on_grid = kind != 4 && y > 0.0 && abs(n.y) < 0.5 && ((g.x > 0.0 && g.x < cols) || look.w > 0.5);
	vec2 wid = id + face.xz * 37.0; // each side of a building gets its own windows

	float n_big = texture(noise, vec2(u * 0.021, wpos.y * 0.017) + look.y * 0.37).r;
	float n_mid = texture(noise, vec2(u * 0.11, wpos.y * 0.09)).r;
	float streak = texture(noise, vec2(u * 0.23 + look.y, wpos.y * 0.012)).r;

	// ---- wall ----
	vec3 col = wall_color * (0.55 + 0.8 * n_big) * (0.8 + 0.4 * n_mid);
	float rough = 0.72 + n_mid * 0.2;
	float metal = 0.0;
	vec2 bump = vec2(0.0);
	float seam = 1.0 - smoothstep(0.02, 0.02 + px.y * 1.5, min(m.y, cell.y - m.y));
	if (!glass) {
		seam = max(seam, 1.0 - smoothstep(0.012, 0.012 + px.x * 1.5, min(m.x, cell.x - m.x)));
		col *= 0.82 + 0.36 * hash(wid + 21.0); // panels were cast, or painted, at different times
	}
	if (kind == 2) {
		// every flat painted its own bit of wall, long ago
		float p = hash(wid + 31.0);
		vec3 paint = p < 0.3 ? vec3(0.16, 0.3, 0.29) : (p < 0.55 ? vec3(0.36, 0.2, 0.17) : (p < 0.75 ? vec3(0.32, 0.29, 0.2) : wall_color));
		col = mix(col, paint * (0.5 + 0.7 * n_big), 0.65 * smoothstep(0.35, 0.55, n_mid + 0.12));
	}
	if (kind == 3) {
		float rib = sin(u * 20.9);
		bump.x = cos(u * 20.9) * 0.45 * near;
		col *= 1.0 + 0.22 * rib * near;
		metal = 0.55;
		rough = 0.5 + n_mid * 0.3;
	}
	col *= 1.0 - seam * 0.6;
	// rust and black water marks run down from the ledges and window sills
	float run = smoothstep(0.52, 0.72, streak);
	col = mix(col, col * 0.35, run * 0.75);
	float rust = smoothstep(0.6, 0.78, texture(noise, vec2(u * 0.17 + 3.0, wpos.y * 0.02 + look.y)).r) * (glass ? 0.15 : 0.8);
	col = mix(col, vec3(0.2, 0.075, 0.03) * (0.6 + 0.8 * n_mid), rust * 0.7);
	col *= mix(0.6, 1.0, smoothstep(0.0, 9.0, wpos.y)); // soot near the street
	vec3 emit = vec3(0.0);

	// ---- windows ----
	vec2 aa = px;
	float win = on_grid ? box2(m, lo, hi, aa) : 0.0;
	float sill = on_grid && !glass ? box2(m, vec2(lo.x - 0.1, lo.y - 0.12), vec2(hi.x + 0.1, lo.y), aa) : 0.0;
	float under = on_grid && !glass ? band(m.x, lo.x, hi.x, 0.1) * smoothstep(0.0, lo.y, m.y) * step(m.y, lo.y - 0.12) : 0.0;
	col = mix(col, col * 0.45, under * smoothstep(0.35, 0.65, streak));
	col = mix(col, wall_color * 1.5, sill * 0.7);
	bump.y += sill * 0.4;

	if (win > 0.001) {
		float h = hash(wid);
		float state = hash(wid + 5.0);
		vec3 view = normalize(wpos - CAMERA_POSITION_WORLD);
		vec3 rd = vec3(dot(view, t), view.y, max(0.05, dot(view, -face))); // metres
		float recess = glass ? 0.05 : 0.24;
		vec2 p = m + rd.xy / rd.z * recess; // where the view ray meets the glass
		float inside = box2(p, lo, hi, aa);
		// frame and mullions
		vec2 c = (lo + hi) * 0.5;
		float bar = glass ? 0.03 : 0.045;
		float frame = 1.0 - box2(p, lo + bar * 1.6, hi - bar * 1.6, aa);
		frame = max(frame, band(p.x, c.x - bar * 0.6, c.x + bar * 0.6, aa.x) * (glass ? 0.0 : 1.0));
		frame = max(frame, band(p.y, hi.y - 0.5, hi.y - 0.5 + bar, aa.y) * (kind == 0 ? 1.0 : 0.0));

		// room behind the glass
		vec3 room = vec3(cell, 3.2);
		vec3 rdn = rd / room;
		vec3 ro = vec3(p / cell, 0.0);
		vec3 k = (vec3(step(0.0, rdn.x), step(0.0, rdn.y), 1.0) - ro) / (rdn + vec3(1e-5));
		float d = min(min(k.x, k.y), k.z);
		vec3 hit = ro + rdn * d;
		float lit = step(1.0 - look.z, h);
		if (glass) { lit = step(1.0 - look.z, mix(h, hash(vec2(floor(id.x / 5.0), id.y)), 0.7)); }
		float hue = hash(wid + 7.0);
		vec3 tint = hue < 0.5 ? vec3(1.0, 0.56, 0.24) : (hue < 0.74 ? vec3(0.62, 0.85, 0.72) : (hue < 0.9 ? vec3(0.5, 0.66, 1.0) : accent));
		if (glass && !farm) tint = mix(vec3(0.6, 0.78, 1.0), accent, 0.35);
		float shade;
		if (d == k.z) {
			shade = 0.7;
			float fx = hash(wid + 3.0);
			if (hit.x > 0.15 + fx * 0.3 && hit.x < 0.35 + fx * 0.5 && hit.y < 0.35 + 0.3 * fx) shade = 0.18; // furniture
			if (abs(hit.x - 0.75) < 0.05 && hit.y < 0.62 && fx > 0.55) shade = 0.06; // someone standing there
		} else if (d == k.y) {
			shade = rd.y > 0.0 ? 1.0 : 0.25;
			if (rd.y > 0.0 && abs(hit.x - 0.5) < 0.08) shade = 2.2; // ceiling tube
		} else {
			shade = 0.45;
		}
		shade *= 1.0 - hit.z * 0.4;
		float power = 0.25 + 0.9 * hash(wid + 9.0);
		if (hue > 0.96) power *= 0.4 + 0.6 * step(0.3, fract(sin(floor(TIME * 9.0) + h * 91.0) * 437.5)); // dying tube
		if (farm) {
			// trays of plants under violet lamps
			lit = step(0.12, h);
			tint = vec3(1.0, 0.22, 0.72);
			power = 0.55 + 0.3 * h;
			float leaf = texture(noise, vec2(p.x * 0.4 + h, p.y * 0.5) + hit.xy * 0.2).r;
			float tray = fract(p.y / 0.8);
			shade = mix(0.7, 0.05, smoothstep(0.0, 0.08, leaf * 0.95 - tray + 0.1));
		}
		vec3 glow = lit * tint * shade * power;
		if (lit > 0.5 && hue > 0.78 && hue < 0.84) glow = vec3(0.35, 0.55, 1.0) * shade * (0.35 + 0.65 * fract(sin(floor(TIME * 5.0) + h * 57.0) * 91.7)); // television
		glow += (1.0 - lit) * vec3(0.012, 0.014, 0.02) * shade;

		vec3 pane = vec3(0.012, 0.016, 0.022);
		float prough = 0.08 + 0.35 * smoothstep(0.45, 0.7, n_mid); // dirty glass
		float pmetal = 0.5;
		// blinds and curtains
		float drop = hi.y - hash(wid + 11.0) * (hi.y - lo.y) * 0.9;
		if (p.y > drop && !glass) {
			float slat = 0.6 + 0.4 * sin(p.y * 62.0) * near;
			glow *= 0.3 * slat;
			pane = vec3(0.1, 0.09, 0.08) * slat;
			prough = 0.8;
			pmetal = 0.0;
		}
		float shut = kind == 2 ? 0.26 : (kind == 0 ? 0.14 : (kind == 3 ? 0.3 : 0.0));
		if (state < shut) {
			// rusted roller shutter or planks nailed over the hole
			float line = state < shut * 0.65 ? sin(p.y * 48.0) : sign(sin(p.y * 15.0 + p.x * (h - 0.5) * 3.0));
			pane = mix(vec3(0.13, 0.12, 0.13), vec3(0.17, 0.08, 0.045), hash(wid + 13.0)) * (0.8 + 0.25 * line * near) * (0.6 + 0.7 * n_mid);
			glow = vec3(0.0);
			frame *= 0.4;
			prough = 0.7;
			pmetal = 0.3;
		}
		pane = mix(pane, vec3(0.055, 0.055, 0.065), frame);
		glow *= 1.0 - frame;
		prough = mix(prough, 0.55, frame);
		// the sides of the recess, lit a little by the room
		vec3 reveal = wall_color * 0.35 + glow * 0.0;
		vec3 wcol = mix(reveal, pane, inside);
		vec3 wemit = mix(lit * tint * 0.05, glow, inside);
		// security bars on crammed flats
		if (kind == 2 && hash(wid + 17.0) > 0.45) {
			float cage = max(1.0 - smoothstep(0.012, 0.012 + px.x, abs(fract(m.x / 0.16) - 0.5) * 0.16), 1.0 - smoothstep(0.012, 0.012 + px.y, abs(fract(m.y / 0.42) - 0.5) * 0.42));
			cage *= near;
			wcol = mix(wcol, vec3(0.05, 0.035, 0.03), cage);
			wemit *= 1.0 - cage * 0.9;
		}
		col = mix(col, wcol, win);
		rough = mix(rough, mix(0.8, prough, inside), win);
		metal = mix(metal, pmetal * inside, win);
		emit += wemit * win * mix(0.3, 1.5, night_amount);
		bump *= 1.0 - win;
	}
	if (glass) {
		// steel fins, and a cold line of light every eighth floor
		float fin = 1.0 - smoothstep(0.05, 0.05 + px.x, min(m.x, cell.x - m.x));
		col = mix(col, vec3(0.05, 0.055, 0.07), fin * 0.8);
		if (mod(id.y, 8.0) == 7.0) emit += accent * band(m.y, 0.16, 0.28, px.y) * 1.6 * mix(0.4, 1.0, night_amount) * step(0.0, y);
	}

	// light thrown up the wall by the street below
	emit += wall_color * accent * exp(-max(wpos.y - 3.0, 0.0) * 0.16) * 0.07 * night_amount * (1.0 - win);

	ALBEDO = max(col, vec3(0.0)) * (1.0 - 0.25 * wetness);
	ROUGHNESS = clamp(rough - wetness * 0.18, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = 0.45;
	EMISSION = emit;
	vec3 nm = texture(grain_normal, vec2(u, wpos.y) * 0.31).rgb;
	nm.xy = mix(vec2(0.5), nm.xy, (1.0 - win) * near) + bump * 1.1;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 0.2;
}
