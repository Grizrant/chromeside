// One wind for cables, lanterns, washing and steam. Offset depends on place only, so parts that touch move together.
global uniform float wind;
vec3 sway(vec3 p, float amount) {
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + p.x * 0.03);
	float w = sin(TIME * 1.7 + p.x * 0.35 + p.z * 0.29) + 0.5 * sin(TIME * 3.1 + p.z * 0.8);
	return vec3(w, abs(w) * 0.25, w * 0.6) * amount * wind * gust * 0.16;
}
