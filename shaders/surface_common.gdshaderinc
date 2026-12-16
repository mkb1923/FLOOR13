// Shared object-space projection, sampling and bump helpers.
// noise_tex: R broad fbm, G fine grain, B crack distance, A blotches.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 o_pos;
varying vec3 o_nrm;

void project(vec3 p, vec3 n, out vec2 uv, out vec3 u_axis, out vec3 v_axis) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) {
		uv = p.xz; u_axis = vec3(1.0, 0.0, 0.0); v_axis = vec3(0.0, 0.0, 1.0);
	} else if (a.x > a.z) {
		uv = p.zy + vec2(sign(n.x) * 3.71, 0.0); u_axis = vec3(0.0, 0.0, 1.0); v_axis = vec3(0.0, 1.0, 0.0);
	} else {
		uv = p.xy + vec2(sign(n.z) * 7.13, 0.0); u_axis = vec3(1.0, 0.0, 0.0); v_axis = vec3(0.0, 1.0, 0.0);
	}
}

vec3 bump(vec3 n, vec3 u_axis, vec3 v_axis, float h, float hu, float hv, float eps) {
	return normalize(n - (u_axis * (hu - h) + v_axis * (hv - h)) / eps);
}
