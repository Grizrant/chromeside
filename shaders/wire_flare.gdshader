// Light that stands on the ground of the Chromewire: the flames over a burning lane and the lanterns. UV.y runs from 1 at the foot to 0 at the
// top, and `heat` says how high it reaches. Flat pieces (the floor of a lane) are lit all over. Fog does not reach it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.4, 0.05);
uniform float heat = 0.0;
uniform float power = 1.0;
uniform bool flat_ = false;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float stripe = smoothstep(0.35, 0.5, abs(fract((UV.x + UV.y) * 6.0) - 0.5) * 2.0);
	float up = 1.0 - UV.y;
	float col = floor(UV.x * 24.0);
	float top = heat * (0.55 + 0.45 * sin(TIME * (7.0 + 6.0 * hash(vec2(col, 1.0))) + col * 2.4));
	float flame = smoothstep(top, top * 0.3, up) * (0.35 + 0.65 * (1.0 - up));
	ALBEDO = color * power * (flat_ ? (0.1 + heat * 1.1) * (0.35 + stripe * 0.65) : flame * step(0.01, heat));
}
