shader_type canvas_item;
// The view through a telescope: a round picture, dark at the rim.
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float cross = (1.0 - smoothstep(0.0, 0.0015, min(abs(p.x), abs(p.y)))) * step(0.03, r) * step(r, 0.09) * 0.5;
	COLOR = vec4(vec3(0.0), max(smoothstep(0.36, 0.43, r), cross));
}
