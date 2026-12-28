// A fish made of light: one skin from nose to tail, with scales, a bright rim and patches of red, and fins with rays.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float night_amount;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
	float back = max(0.0, 9.0 - VERTEX.z); // the wave runs down the body and grows towards the tail
	float wave = TIME * 1.5 + VERTEX.z * 0.17;
	VERTEX.x += sin(wave) * 0.0052 * back * back;
	if (UV2.x > 0.5) {
		VERTEX.x += sin(wave * 1.7 + VERTEX.y * 0.5) * 0.35 * UV.y;
	}
}

void fragment() {
	bool fin = UV2.x > 0.5;
	if (!fin && !FRONT_FACING) {
		discard;
	}
	float w_y = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	float red = smoothstep(0.05, 0.3, sin(lp.z * 0.42 + 0.6) * cos(lp.x * 0.3) + 0.11 * lp.y - 0.15 + 0.2 * sin(lp.z * 1.3 + lp.y));
	vec3 col = mix(vec3(0.62, 0.88, 1.0), vec3(1.0, 0.2, 0.1), red);
	float light;
	if (fin) {
		float ray = smoothstep(0.35, 0.05, abs(fract(UV.x * 13.0) - 0.5));
		light = (0.16 + 0.3 * ray) * (1.0 - 0.75 * UV.y) + 0.35 * smoothstep(0.93, 1.0, UV.y);
	} else {
		float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
		vec2 s = vec2(UV.x * 22.0, UV.y * 30.0);
		s.x += 0.5 * mod(floor(s.y), 2.0);
		float scale_ = smoothstep(0.16, 0.0, abs(length(fract(s) - vec2(0.5, 0.0)) - 0.62)) * smoothstep(0.2, 0.28, UV.y);
		light = 0.2 + 0.26 * scale_ + 0.8 * rim;
		float eye = length(lp.zy - vec2(8.9, 0.9));
		light = mix(light, 0.0, smoothstep(0.62, 0.5, eye));
		light += 0.9 * smoothstep(0.16, 0.0, abs(eye - 0.72));
	}
	float scan = 0.8 + 0.2 * step(0.4, fract(w_y * 1.1 - TIME * 0.8));
	ALBEDO = col * light * scan * mix(0.45, 1.0, night_amount);
	ALPHA = 1.0;
}
