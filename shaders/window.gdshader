// The city through a window: layers of towers at different depths, smog between them, rain on the glass.
shader_type spatial;
global uniform float night_amount;
global uniform float rain_amount;
uniform float sky = 1.0; // how bright the smog is; big windows need less
uniform float height = 10.0; // floor of the room above the street, in storeys

varying vec3 wpos;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos.x -= 1000.0;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD - vec3(1000.0, 0.0, 0.0);
	vec3 ray = normalize(wpos - cam);
	vec3 t = vec3(wn.z, 0.0, -wn.x);
	float out_ = max(0.08, -dot(ray, wn));
	// drops bend the view a little
	vec2 g = vec2(dot(wpos, t), wpos.y);
	vec2 cell = floor(g * vec2(9.0, 3.0));
	float slide = fract(g.y * 3.0 + TIME * (0.15 + 0.4 * hash(cell.xx)));
	float drop = step(0.72, hash(vec2(cell.x, 4.0))) * smoothstep(0.35, 0.0, abs(fract(g.x * 9.0) - 0.5)) * smoothstep(0.75, 1.0, slide) * rain_amount;
	vec3 smog = mix(vec3(0.42, 0.38, 0.34), vec3(0.075, 0.03, 0.07), night_amount);
	vec3 glow = mix(vec3(0.5, 0.45, 0.4), vec3(0.24, 0.07, 0.09), night_amount);
	smog *= mix(1.0, sky, night_amount);
	glow *= mix(1.0, sky, night_amount);
	vec2 dir = vec2(dot(ray, t), ray.y) / out_ + drop * 0.12;
	vec3 col = mix(glow, smog * 0.6, smoothstep(-0.1, 1.2, dir.y));
	for (int i = 5; i >= 0; i--) {
		float z = 14.0 + float(i * i) * 9.0 + float(i) * 9.0;
		vec2 q = vec2(dot(wpos, t), wpos.y) + dir * z;
		float wide = 9.0 + float(i) * 3.0;
		float id = floor(q.x / wide + float(i) * 0.37);
		float fx = fract(q.x / wide + float(i) * 0.37) * wide;
		float top = (hash(vec2(id, float(i))) * 34.0 - 14.0) + float(i) * 6.0 - height * 0.6;
		float body = step(q.y, top) * step(0.7, fx) * step(fx, wide - 0.7);
		vec2 w = vec2(fx, q.y) / vec2(1.5, 2.1);
		vec2 wf = fract(w);
		float px = fwidth(w.x) + fwidth(w.y);
		float pane = step(0.2, wf.x) * step(wf.x, 0.8) * step(0.25, wf.y) * step(wf.y, 0.75);
		float lit = step(0.62, hash(floor(w) + id * 13.0 + float(i)));
		vec3 warm = mix(vec3(1.0, 0.55, 0.25), vec3(0.45, 0.75, 1.0), step(0.6, hash(floor(w) + 9.0)));
		vec3 wall = mix(vec3(0.14, 0.13, 0.13), vec3(0.012, 0.012, 0.02), night_amount);
		vec3 face = wall + mix(pane * lit, 0.13, clamp(px * 1.2 - 0.3, 0.0, 1.0)) * warm * mix(0.12, 0.9, night_amount);
		// one tower in four carries a neon edge or an advert
		float ad = step(0.75, hash(vec2(id, float(i) + 40.0)));
		vec3 neon = 0.5 + 0.5 * cos(6.28 * (hash(vec2(id, 7.0)) + vec3(0.0, 0.33, 0.67)));
		face += ad * neon * step(abs(fx - 1.1), 0.12) * 1.3;
		face += ad * neon * step(abs(q.y - top + 5.0), 1.6) * step(2.0, fx) * step(fx, wide - 2.0) * (0.35 + 0.3 * step(0.5, fract(q.y * 1.3)));
		float haze = 1.0 - exp(-z * 0.011);
		col = mix(col, mix(face, glow * 0.8, haze), body);
	}
	ALBEDO = vec3(0.01);
	METALLIC = 0.0;
	ROUGHNESS = 0.08;
	EMISSION = col + drop * 0.05;
}
