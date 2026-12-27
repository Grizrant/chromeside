// Weathered metal, concrete and plastic for everything bolted to the city. Works in world space,
// so thousands of small parts can be merged into one mesh and still not look repeated.
// The finish of each part rides on its vertices: COLOR, UV = (roughness, metalness), UV2 = (rust, 1 for hazard stripes or 2 for things the wind moves).
shader_type spatial;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float wetness;
#include "res://shaders/wind.gdshaderinc"

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	if (UV2.y > 1.5) VERTEX += sway(VERTEX, 1.0);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	float rough = UV.x;
	float metal = UV.y;
	float rust = UV2.x;
	float hazard = UV2.y > 1.5 ? 0.0 : UV2.y;
	vec3 a = abs(wnorm);
	vec2 uv = a.y > max(a.x, a.z) ? wpos.xz : (a.x > a.z ? wpos.zy : wpos.xy);
	float n1 = texture(noise, uv * 0.09).r;
	float n2 = texture(noise, uv * vec2(0.9, a.y > 0.6 ? 0.9 : 0.22)).r;
	vec3 col = color;
	if (hazard > 0.5) col = mix(vec3(0.03), color, step(0.5, fract((wpos.x + wpos.y + wpos.z) * 1.6)));
	col *= (0.55 + 0.9 * n1) * (0.75 + 0.5 * n2);
	float r = smoothstep(0.62 - rust * 0.3, 0.8 - rust * 0.25, n1 * 0.5 + n2 * 0.5) * min(1.0, rust * 2.0);
	col = mix(col, vec3(0.21, 0.08, 0.035) * (0.5 + n2), r);
	float top = smoothstep(0.6, 0.95, wnorm.y);
	ALBEDO = col * (1.0 - wetness * (0.15 + 0.25 * top));
	ROUGHNESS = clamp(mix(rough, 0.85, r) + (n2 - 0.5) * 0.3 - wetness * (0.1 + 0.35 * top * n1), 0.06, 1.0);
	METALLIC = metal * (1.0 - r);
	SPECULAR = 0.45;
}
