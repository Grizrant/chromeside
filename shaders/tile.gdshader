// Glazed tiles with grout, laid by position, so that boxes of any size show whole rows. Indoors only: see room.gdshader.
shader_type spatial;
uniform vec3 glaze_a : source_color = vec3(0.2, 0.4, 0.4);
uniform vec3 glaze_b : source_color = vec3(0.15, 0.3, 0.32);
uniform vec3 grout : source_color = vec3(0.5);
uniform vec2 size = vec2(0.5, 0.25);
uniform float bond = 0.5;    // how far each row is shifted
uniform float veins = 0.0;   // 0 plain glaze, 1 marble
uniform float wet = 0.0;     // while the water runs
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos.x -= 1000.0;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wnorm);
	vec2 p = n.y > 0.5 ? wpos.xz : (n.x > 0.5 ? wpos.zy : wpos.xy);
	vec2 t = p / size;
	t.x += bond * mod(floor(t.y), 2.0);
	vec2 id = floor(t);
	vec2 f = fract(t);
	vec2 edge = min(f, 1.0 - f) * size;
	float px = max(fwidth(p.x), fwidth(p.y)) + 0.0005;
	float d = min(edge.x, edge.y);
	float seam = 1.0 - smoothstep(0.007, 0.007 + px * 1.5, d);
	seam *= clamp(0.03 / px, 0.0, 1.0); // far away the joints melt into the colour
	float r = hash(id);
	float cloud = texture(noise, p * 0.23 + r * veins * 3.0).r;
	float fine = texture(noise, p * 0.9 + 0.4).r;
	vec3 col = mix(glaze_a, glaze_b, mix(r, smoothstep(0.35, 0.65, cloud), veins));
	float vein = smoothstep(0.035, 0.0, abs(cloud + (fine - 0.5) * 0.25 - 0.5));
	col = mix(col, glaze_b * 0.45, vein * 0.55 * veins);
	col *= 0.94 + 0.12 * fine;
	float gleam = wet * smoothstep(0.35, 0.6, texture(noise, vec2(p.x * 0.6, p.y * 0.25 + TIME * 0.05)).r);
	ALBEDO = mix(col * (1.0 - 0.2 * wet), grout, seam);
	ROUGHNESS = mix(mix(0.2, 0.06, gleam) + 0.1 * fine, 0.85, seam);
	SPECULAR = 0.5;
	// each tile is rounded a little at its rim, and sits at its own slight angle
	vec2 lean = (vec2(r, hash(id + 7.0)) - 0.5) * 0.05;
	vec2 rim = (1.0 - smoothstep(0.0, 0.022, edge)) * sign(f - 0.5) * 0.35;
	vec2 tilt = (lean + rim * (1.0 - seam)) * clamp(0.02 / px, 0.0, 1.0);
	vec3 w = n.y > 0.5 ? vec3(tilt.x, 0.0, tilt.y) : (n.x > 0.5 ? vec3(0.0, tilt.y, tilt.x) : vec3(tilt.x, tilt.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnorm + w), 0.0)).xyz);
}
