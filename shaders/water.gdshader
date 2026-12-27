// Harbour water: black, oily and slow.
shader_type spatial;

uniform sampler2D grain_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wpos.xz;
	vec3 a = texture(grain_normal, p * 0.045 + TIME * vec2(0.008, 0.011)).rgb;
	vec3 b = texture(grain_normal, p * 0.11 - TIME * vec2(0.013, 0.006)).rgb;
	float oil = smoothstep(0.52, 0.68, texture(noise, p * 0.012 + TIME * 0.0015).r);
	ALBEDO = mix(vec3(0.006, 0.011, 0.014), vec3(0.03, 0.02, 0.035), oil);
	ROUGHNESS = mix(0.07, 0.2, oil);
	METALLIC = 0.35;
	SPECULAR = 0.6;
	NORMAL_MAP = (a + b) * 0.5;
	NORMAL_MAP_DEPTH = mix(0.9, 0.3, oil);
}
