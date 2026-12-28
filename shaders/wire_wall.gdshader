// A firewall between two areas of the Chromewire: a curtain of cells that flicker and climb. UV is metres along and up, UV2.y the height.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(0.75, 0.2, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = UV / vec2(1.6, 1.0);
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 cell = floor(p);
	vec2 q = abs(fract(p) - 0.5) * 2.0;
	vec2 px = fwidth(p) * 2.0;
	float edge = max(smoothstep(0.94 - px.x, 0.96, q.x), smoothstep(0.92 - px.y, 0.95, q.y)) * clamp(1.4 - max(px.x, px.y) * 1.5, 0.25, 1.0);
	float lit = pow(0.5 + 0.5 * sin(TIME * (0.8 + hash(cell) * 2.0) + hash(cell + 5.0) * 6.28), 6.0);
	float climb = smoothstep(0.88, 1.0, fract(UV.y / 9.0 - TIME * 0.25));
	float up = 1.0 - UV.y / UV2.y;
	float foot = smoothstep(0.35, 0.0, UV.y);
	ALBEDO = color * ((edge * 0.42 + lit * 0.12 + climb * 0.12 + 0.05) * up * up + foot * 1.3);
}
