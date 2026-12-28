// A clean pane: next to nothing when it is dry. Rain hangs on it in drops that turn the city upside down, and runs down.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
global uniform float rain_amount;
global uniform float night_amount;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(mod(p, 289.0), vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	at = UV2;
}

// Drops on a grid: how the surface leans, and how much drop there is.
vec3 beads(vec2 p, float size, float share) {
	vec2 c = floor(p / size);
	vec2 f = fract(p / size) - 0.5;
	float n = hash(c);
	vec2 off = (vec2(hash(c + 4.0), hash(c + 8.0)) - 0.5) * 0.5;
	float life = fract(TIME * (0.03 + 0.05 * n) + n * 7.0);
	float r = (0.1 + 0.22 * hash(c + 2.0)) * smoothstep(0.0, 0.15, life) * smoothstep(1.0, 0.8, life);
	vec2 d = f - off;
	float in_ = smoothstep(r, r * 0.6, length(d * vec2(1.0, 0.8))) * step(1.0 - share, n);
	return vec3(d / max(r, 0.01) * in_, in_);
}

void fragment() {
	float px = fwidth(at.x) + fwidth(at.y);
	float near = 1.0 - smoothstep(0.01, 0.05, px);
	vec3 drop = beads(at, 0.09, 0.5) + beads(at + 3.7, 0.045, 0.45);
	// now and then one is too heavy and runs
	float lane = floor(at.x / 0.24);
	float x = (fract(at.x / 0.24) - 0.5) * 0.24 + 0.03 * sin(at.y * 7.0 + lane);
	float run = fract(at.y * 0.12 + TIME * (0.05 + 0.09 * hash(vec2(lane, 1.0))) + hash(vec2(lane, 2.0)));
	float trail = smoothstep(0.022, 0.004, abs(x)) * smoothstep(0.55, 1.0, run) * step(0.55, hash(vec2(lane, 3.0)));
	drop += vec3(x * 22.0 * trail, 0.0, trail * 0.8);
	drop *= rain_amount * near;
	float wet = clamp(drop.z, 0.0, 1.0);
	vec3 seen = textureLod(screen, SCREEN_UV - drop.xy * vec2(1.0, -1.0) * 0.06, 0.5).rgb;
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0);
	vec3 shine = vec3(0.5, 0.36, 0.25) * 0.12; // the room in the glass
	ALBEDO = mix(shine, seen * 1.08 + 0.01, wet);
	ALPHA = max(wet * 0.9, 0.05 * night_amount + 0.35 * fres);
}
