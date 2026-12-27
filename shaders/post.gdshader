// Lens pass: vignette, chromatic aberration, film grain.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float aberration = 1.2;
uniform float grain = 0.025;
uniform float vignette = 0.38;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r2 = dot(c, c);
	vec2 off = c * r2 * aberration * 0.008;
	vec3 col = vec3(texture(screen, uv + off).r, texture(screen, uv).g, texture(screen, uv - off).b);
	col *= 1.0 - smoothstep(0.12, 0.62, r2) * vignette;
	float n = fract(sin(dot(FRAGCOORD.xy + fract(TIME) * 91.7, vec2(12.9898, 78.233))) * 43758.5453);
	col += (n - 0.5) * grain;
	COLOR = vec4(col, 1.0);
}
