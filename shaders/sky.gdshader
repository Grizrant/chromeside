// Time-of-day sky with drifting clouds, stars, moon and city glow. Also lights the scene (IBL).
shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 city_glow : source_color;
uniform float flash = 0.0; // lightning behind the clouds
uniform float star_amount = 1.0;
uniform float cloud_amount = 0.6;
uniform sampler2D noise : repeat_enable;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5453); }

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 col = mix(horizon, zenith, pow(up, 0.55));
	col += city_glow * exp(-up * 9.0) * 0.8;
	vec3 q = floor(d * 260.0);
	float star = step(0.9975, hash(q)) * hash(q + 1.0);
	vec2 cuv = d.xz / (d.y + 0.25) * 0.22 + TIME * vec2(0.0025, 0.001);
	float c = texture(noise, cuv).r * 0.7 + texture(noise, cuv * 3.1).r * 0.3;
	float cloud = smoothstep(0.48, 0.78, c) * cloud_amount * smoothstep(0.0, 0.18, d.y);
	col += star * star_amount * smoothstep(0.08, 0.35, d.y) * (1.0 - cloud) * 1.4;
	float m = distance(d, normalize(vec3(-0.45, 0.38, -0.8)));
	col += vec3(1.0, 0.72, 0.82) * (smoothstep(0.045, 0.041, m) * 2.5 + exp(-m * 11.0) * 0.18) * star_amount * (1.0 - cloud * 0.7);
	col = mix(col, mix(col * 0.6, city_glow * 0.55, exp(-up * 3.0)), cloud);
	float bolt = exp(-distance(d.xz, vec2(0.5, -0.6)) * 1.6);
	col += vec3(0.55, 0.6, 0.85) * flash * (0.25 + bolt) * (0.4 + cloud);
	if (d.y < 0.0) col = mix(horizon * 0.5, vec3(0.01), min(1.0, -d.y * 5.0));
	COLOR = col;
}
