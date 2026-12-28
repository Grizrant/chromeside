// The Chromewire: near-black walls with glowing edges, storeys and a few lit bits. UV is metres across a face and UV2 the
// size of that face; COLOR.a holds a random number per box. `rise` lifts the city out of the floor, box by box.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(0.1, 0.9, 0.8);
uniform vec3 body : source_color = vec3(0.004, 0.02, 0.028);
uniform float power = 1.6;
uniform float width = 0.09;
uniform float rise = 1.0;
varying float dice;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	dice = COLOR.a;
	VERTEX.y *= smoothstep(dice * 0.6, dice * 0.6 + 0.4, rise);
}

void fragment() {
	vec2 px = max(fwidth(UV), vec2(1e-5));
	vec2 near = min(UV, UV2 - UV);
	vec2 e = 1.0 - smoothstep(vec2(width), vec2(width) + px * 1.5, near);
	float line = max(e.x, e.y);
	// storeys fade before they get thinner than a pixel
	float d = abs(fract(UV.y / 3.0 + 0.5) - 0.5) * 3.0;
	float storey = (1.0 - smoothstep(width * 0.3, width * 0.3 + px.y * 1.5, d)) * clamp(1.0 - px.y * 1.2, 0.0, 1.0);
	vec2 cell = floor(UV / vec2(0.9, 1.5));
	vec2 in_cell = fract(UV / vec2(0.9, 1.5));
	float on = step(0.93, hash(cell + dice * 91.0 + floor(TIME * 0.5 + hash(cell + 3.0) * 9.0) * 0.37));
	float bit = on * step(0.3, in_cell.x) * step(in_cell.x, 0.7) * step(0.4, in_cell.y) * step(in_cell.y, 0.6) * clamp(1.0 - px.y, 0.0, 1.0);
	float sweep = smoothstep(0.93, 1.0, fract(UV.y / 40.0 - TIME * 0.12 + dice));
	ALBEDO = body + color * power * (line + storey * 0.16 + bit * 0.7 + sweep * 0.12);
}
