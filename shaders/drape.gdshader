shader_type spatial;
render_mode cull_disabled;
// Cloth that hangs over the legs: skirts, and the tails of coats and long shirts. It follows the bones first; then each point that a leg
// would come through moves out to the leg's surface. scripts/fitting.gd sets this up, scripts/character.gd passes the legs every frame.
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D weave : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bump = 0.0;
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float holes = 0.0; // what is more transparent than this is left out
uniform float gap = 0.012; // from the leg to the cloth
uniform vec4 legs[6]; // hip, knee and ankle of the left leg, then of the right, with how thick it is there
uniform vec3 beside = vec3(1.0, 0.0, 0.0); // to the left of the hips
uniform vec3 ahead[5]; // where the front of the hips, the thighs and the calves points, left before right
uniform vec4 tucked = vec4(0.0, 0.0, 0.0, 1.0); // a plane in the world: what hangs beyond it is under a quilt, which does not know this cloth, and left out
varying float hanging;

float leg(vec3 p, vec3 out_, vec4 a, vec4 b) {
	// where the line outward from p passes nearest to this part of the leg
	vec3 d = b.xyz - a.xyz;
	vec3 w = p - a.xyz;
	float dd = dot(d, d);
	float od = dot(out_, d);
	float wd = dot(w, d);
	float wo = dot(w, out_);
	float s = clamp((wd - wo * od) / max(dd - od * od, 0.0001), 0.0, 1.0);
	vec3 c = a.xyz + d * s;
	float t = dot(c - p, out_);
	float r = mix(a.w, b.w, s) + gap;
	float aside = length(p + out_ * t - c) / r;
	return max(0.0, t + 1.06 * r * (1.0 - smoothstep(0.0, 1.0, aside * 0.5))) * (1.0 - smoothstep(1.0, 2.0, aside));
}

void vertex() {
	float slack = COLOR.a; // painted by fitting.gd: 0 where the cloth is held, 1 where it hangs
	hanging = slack;
	float low = COLOR.r; // 1 where it hangs below the knee; green and blue: which side of the body it is on
	if (slack > 0.0) {
		// outward: away from the middle of the body, turned along with the legs
		vec2 from = COLOR.gb * 2.0 - 1.0;
		float left = smoothstep(-0.55, 0.55, from.x);
		vec3 leg_ = mix(mix(ahead[2], ahead[1], left), mix(ahead[4], ahead[3], left), low);
		vec3 way = normalize(beside * from.x + normalize(mix(ahead[0], leg_, slack)) * from.y);
		float push = 0.0;
		for (int i = 0; i < 6; i += 3) {
			push = max(push, leg(VERTEX, way, legs[i], legs[i + 1]));
			push = max(push, min(leg(VERTEX, way, legs[i + 1], legs[i + 2]), 0.05 + 0.2 * low) * step(0.001, low));
		}
		// the shape of the cloth is right while standing still, so what the leg pushes then does not count until it moves
		push = clamp(push - UV2.x * (1.0 - smoothstep(0.02, 0.2, 1.0 - dot(ahead[0], leg_))), 0.0, 0.35) * slack;
		float above = 0.2;
		for (int i = 0; i < 6; i += 3) {
			vec3 along = legs[i + 1].xyz - legs[i].xyz;
			float s = clamp(dot(VERTEX - legs[i].xyz, along) / dot(along, along), 0.0, 1.0);
			above = min(above, dot(VERTEX - legs[i].xyz - along * s, way) - mix(legs[i].w, legs[i + 1].w, s) - gap);
		}
		if (push == 0.0 && above > 0.0) { // cloth on top of raised legs lies down on them
			push = -above * smoothstep(0.1, 0.7, way.y) * slack * (1.0 - low);
		}
		VERTEX += way * push;
		NORMAL = normalize(mix(NORMAL, way * sign(dot(NORMAL, way) + 0.0001), clamp(push * 6.0, 0.0, 0.5)));
	}
}

void fragment() {
	vec4 c = texture(weave, UV) * albedo;
	if (c.a < holes || (hanging > 0.1 && dot((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, tucked.xyz) > tucked.w)) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = rough;
	METALLIC = metal;
	RIM = 0.35;
	NORMAL_MAP = texture(bumps, UV).rgb; // this line and the next only for cloth with a weave to it, see fitting.gd
	NORMAL_MAP_DEPTH = bump;
}
