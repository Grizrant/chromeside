// The air between a high window and the city below it. Shared by everything in scripts/skyline.gd.
global uniform float night_amount;
global uniform float rain_amount;
uniform vec3 horizon : source_color = vec3(0.2, 0.12, 0.2);
uniform vec3 city_glow : source_color = vec3(0.5, 0.2, 0.25);
uniform float flash = 0.0;
const float STREET = -104.0; // metres below the window; see DOWN in skyline.gd

float hash(vec2 p) { return fract(sin(dot(mod(p, 289.0), vec2(127.1, 311.7))) * 43758.5453); }

// What the streets throw up at the walls: sodium here, teal or violet there.
vec3 street_light(vec2 p) {
	float a = 0.5 + 0.5 * sin(p.x * 0.013 + 1.3 * sin(p.y * 0.011));
	float b = 0.5 + 0.5 * sin(p.y * 0.017 - p.x * 0.006 + 2.0);
	return mix(mix(vec3(0.62, 0.26, 0.1), vec3(0.1, 0.36, 0.42), smoothstep(0.55, 0.85, a)), vec3(0.42, 0.12, 0.44), smoothstep(0.7, 0.95, b));
}

// Smog lies thick in the streets and thins out upwards, rain closes in the rest.
vec3 through_air(vec3 col, vec3 at, vec3 eye) {
	float d = distance(at, eye);
	float low = exp(-max(at.y - STREET, 0.0) / 34.0);
	float haze = 1.0 - exp(-max(d - 30.0, 0.0) * (mix(0.0008, 0.0014, night_amount) + 0.0021 * rain_amount + 0.0017 * low));
	vec3 high = horizon + city_glow * 0.55;
	vec3 deep = mix(high * 0.85, horizon * 0.35 + city_glow * 0.75, night_amount);
	vec3 air = mix(high, deep, low) * mix(0.62, 0.33, night_amount);
	air += vec3(0.3, 0.33, 0.45) * flash;
	col = mix(col, air, haze);
	return mix(col, horizon + city_glow * 0.8, smoothstep(330.0 - 90.0 * rain_amount, 770.0, d)); // where the city ends is the glow the sky begins with
}
