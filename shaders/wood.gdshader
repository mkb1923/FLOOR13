shader_type spatial;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
#include "surface_common.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.23, 0.115, 0.055);
uniform float offset = 0.0;
uniform float wear : hint_range(0.0, 1.0) = 0.3;
uniform float planks = 0.0;

void vertex() { o_pos = VERTEX; o_nrm = NORMAL; }

void fragment() {
	vec3 n = normalize(o_nrm);
	vec2 uv; vec3 ua; vec3 va;
	project(o_pos, n, uv, ua, va);
	float seam = 0.0;
	float tone = 1.0;
	vec2 g = uv + offset;
	if (planks > 0.0) {
		float id = floor(uv.x / planks);
		seam = smoothstep(0.96, 0.99, abs(fract(uv.x / planks) - 0.5) * 2.0);
		tone = 0.8 + 0.35 * fract(sin(id * 91.7) * 437.5);
		g.y += id * 1.7;
	}
	float warp = texture(noise_tex, g * vec2(0.5, 0.12)).r;
	float rings = 0.5 + 0.5 * sin((g.x * 9.0 + warp * 7.0) * 6.2831);
	float pores = texture(noise_tex, vec2(g.x * 5.0, g.y * 0.22)).g;
	vec3 col = base_color * tone * (0.62 + 0.38 * rings + 0.5 * (pores - 0.5));
	vec4 broad = texture(noise_tex, uv * 0.5 + offset);
	float worn = smoothstep(0.62, 0.9, broad.r + (wear - 0.3) * 0.4);
	col = mix(col, col * 0.5 + vec3(0.018, 0.014, 0.01), worn * 0.6);
	col *= 1.0 - 0.8 * seam;
	vec4 coat=texture(patina,uv*0.44);
	col*=.86+.28*coat.b;
	col+=vec3(.04,.021,.007)*coat.a*smoothstep(.36,.88,coat.g);
	ALBEDO = col;
	ROUGHNESS = clamp(0.4 + 0.18 * pores + worn * 0.35, 0.0, 1.0);
	SPECULAR = 0.45;
	vec3 wn = normalize(n + ua * (pores - 0.5) * 0.09);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(wn, 0.0)).xyz);
}
