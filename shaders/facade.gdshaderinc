// Shared by the facade shaders. City.gd draws every wall with one of a few materials and passes
// what differs per building as instance uniforms, so walls need no material switches.
instance uniform vec4 dims = vec4(0.0, 0.0, 10.0, 10.0); // centre x, centre z, width, depth
instance uniform vec4 look = vec4(0.0, 1.0, 0.3, 0.0);   // kind, seed, share of lit windows, round (0/1)
instance uniform vec3 wall_color : source_color = vec3(0.16, 0.15, 0.2);
instance uniform vec3 accent : source_color = vec3(0.2, 0.9, 0.85);
instance uniform vec4 bay_plan = vec4(0.0); // per side: base-4 digits, one per street-level bay
uniform sampler2D noise : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float night_amount;
global uniform float wetness;

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + look.y * 13.7) * 43758.5453); }

// 1 inside lo..hi, softened over one pixel
float band(float x, float lo, float hi, float aa) {
	return smoothstep(lo - aa, lo + aa, x) * (1.0 - smoothstep(hi - aa, hi + aa, x));
}
float box2(vec2 p, vec2 lo, vec2 hi, vec2 aa) { return band(p.x, lo.x, hi.x, aa.x) * band(p.y, lo.y, hi.y, aa.y); }

// Metres along the wall from its centre. City.gd uses the same grid to hang balconies on windows.
void wall_space(vec3 n, float uvx, out vec3 face, out float u, out float face_w) {
	if (look.w > 0.5) {
		face = normalize(vec3(n.x, 0.0, n.z) + vec3(1e-5, 0.0, 0.0));
		face_w = 3.14159 * dims.z;
		u = uvx;
	} else {
		bool on_x = abs(n.x) > abs(n.z);
		face = on_x ? vec3(sign(n.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(n.z));
		face_w = on_x ? dims.w : dims.z;
		u = dot(wpos.xz - dims.xy, vec2(-face.z, face.x));
	}
}
