shader_type spatial;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
#include "surface_common.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.36, 0.35, 0.33);
uniform float decay : hint_range(0.0, 1.0) = 0.2;
uniform float boards = 0.0;

float height(vec2 uv) {
	vec4 a = texture(noise_tex, uv * 0.45);
	return a.r * 0.006 + texture(noise_tex, uv * 2.0).g * 0.0016
		- smoothstep(0.72, 0.8, texture(noise_tex, uv * 1.1).g) * 0.003;
}

void vertex() { o_pos = VERTEX; o_nrm = NORMAL; }

void fragment() {
	vec3 n = normalize(o_nrm);
	vec2 uv; vec3 ua; vec3 va;
	project(o_pos, n, uv, ua, va);
	const float e = 0.004;
	float h = height(uv);
	vec4 broad = texture(noise_tex, uv * 0.13);
	vec4 mid = texture(noise_tex, uv * 0.7);
	vec3 col = base_color * (0.6 + 0.55 * broad.r + 0.2 * mid.g);
	// Old water damage: brown rings along a noise contour.
	float w = texture(noise_tex, uv * 0.1 + 0.6).a + mid.r * 0.08;
	float lim = mix(0.78, 0.6, decay);
	float ring = smoothstep(0.03, 0.0, abs(w - lim));
	float wet = smoothstep(lim, lim + 0.05, w);
	col = mix(col, col * vec3(0.6, 0.47, 0.32), wet * 0.6);
	col = mix(col, vec3(0.13, 0.085, 0.045), ring * 0.55);
	float crack = (1.0 - smoothstep(0.0, 0.03, texture(noise_tex, uv * 0.22).b)) * smoothstep(0.5, 0.7, broad.a + decay * 0.15);
	col *= 1.0 - 0.7 * crack;
	if (boards > 0.0) {
		float seam = abs(fract(uv.y / boards) - 0.5) * 2.0;
		col *= 0.82 + 0.18 * smoothstep(1.0, 0.97, seam);
	}
	vec4 coat=texture(patina,uv*0.44);
	col*=.78+.37*coat.b;
	col=mix(col,col*vec3(.52,.63,.51),smoothstep(.51,.93,coat.g)*(.25+.58*decay));
	ALBEDO = col;
	ROUGHNESS = 0.92 - wet * 0.2;
	SPECULAR = 0.06 + wet * 0.24;
	vec3 wn = bump(n, ua, va, h, height(uv + vec2(e, 0.0)), height(uv + vec2(0.0, e)), e);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(wn, 0.0)).xyz);
}
