shader_type spatial;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
#include "surface_common.gdshaderinc"
// Covers brushed steel (metallic 1) and chipped enamel over steel (metallic 0).

uniform vec3 base_color : source_color = vec3(0.5, 0.5, 0.49);
uniform float metallic_amount : hint_range(0.0, 1.0) = 1.0;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.34;
uniform float brushed : hint_range(0.0, 1.0) = 1.0;
uniform float rust : hint_range(0.0, 1.0) = 0.15;

void vertex() { o_pos = VERTEX; o_nrm = NORMAL; }

void fragment() {
	vec3 n = normalize(o_nrm);
	vec2 uv; vec3 ua; vec3 va;
	project(o_pos, n, uv, ua, va);
	float grain = texture(noise_tex, vec2(uv.x * 6.0, uv.y * 0.12)).g - 0.5;
	vec4 broad = texture(noise_tex, uv * 0.6 + 0.2);
	vec4 mid = texture(noise_tex, uv * 1.9);
	float smudge = smoothstep(0.45, 0.8, broad.r);
	float scratch = (1.0 - smoothstep(0.0, 0.012, texture(noise_tex, vec2(uv.x * 1.3, uv.y * 0.35)).b)) * step(0.55, broad.a);

	vec3 col = base_color * (1.0 + grain * 0.22 * brushed) * (0.88 + 0.18 * broad.a);
	float rough = roughness_base + grain * 0.18 * brushed + smudge * mix(0.2, 0.07, brushed);
	float metal = metallic_amount;
	col = mix(col, vec3(0.6), scratch * 0.25);

	float r = broad.r * 0.65 + mid.r * 0.35;
	float rusted = smoothstep(0.0, 0.05, r - mix(0.95, 0.45, rust));
	float halo = smoothstep(0.0, 0.16, r - mix(0.85, 0.35, rust)) * 0.4;
	vec3 rust_col = mix(vec3(0.11, 0.045, 0.02), vec3(0.27, 0.12, 0.045), mid.g);
	col = mix(col, col * vec3(0.7, 0.5, 0.36), halo);
	col = mix(col, rust_col, rusted);
	rough = mix(rough, 0.93, rusted);
	metal *= 1.0 - rusted;

	// Handling dulls the finish around the rail and switches.
	float touched = (1.0 - smoothstep(0.0, 0.28, abs(o_pos.y - 1.08))) * smudge;
	rough += 0.13 * touched * brushed;
	col *= 1.0 - 0.08 * touched;
	vec4 coat=texture(patina,uv*0.44);
	float oxidation = clamp((coat.g*.85+coat.a*1.2)*rust,0.,.86);
	col=mix(col,vec3(.135,.041,.012)*(.5+coat.b),oxidation);
	rough+=oxidation*.46;
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.08, 1.0);
	vec3 wn = normalize(n + ua * grain * 0.05 * brushed + (ua * (mid.g - 0.5) + va * (mid.a - 0.5)) * 0.05 * (rusted + 0.15));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(wn, 0.0)).xyz);
}
