shader_type spatial;
#include "surface_common.gdshaderinc"

uniform sampler2D chip_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 base_color : source_color = vec3(0.42, 0.39, 0.34);
uniform vec3 chip_dark : source_color = vec3(0.11, 0.1, 0.095);
uniform vec3 chip_light : source_color = vec3(0.64, 0.6, 0.53);
uniform float tile_size = 0.4;
uniform float decay : hint_range(0.0, 1.0) = 0.2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { o_pos = VERTEX; o_nrm = NORMAL; }

void fragment() {
	vec3 n = normalize(o_nrm);
	vec2 uv; vec3 ua; vec3 va;
	project(o_pos, n, uv, ua, va);
	vec2 tile = uv / tile_size;
	vec2 id = floor(tile);
	vec2 f = fract(tile);
	float rnd = hash(id);
	vec2 d = min(f, 1.0 - f) * tile_size;
	float edge = min(d.x, d.y);
	float grout = 1.0 - smoothstep(0.0015, 0.003, edge);

	vec2 cuv = uv * 4.2 + vec2(rnd, hash(id + 7.0)) * 5.0;
	vec4 chips = texture(chip_tex, cuv);
	float inside = smoothstep(0.1, 0.17, chips.g);
	vec3 col = base_color * (0.82 + 0.3 * chips.a);
	col = mix(col, chip_dark, inside * 0.75 * step(chips.r, 0.26));
	col = mix(col, chip_light, inside * 0.7 * step(0.7, chips.r));
	col = mix(col, chip_dark * 1.6, step(0.84, chips.b) * 0.4);
	col *= 0.84 + 0.26 * rnd;

	vec4 broad = texture(noise_tex, uv * 0.21);
	float crack_d = texture(noise_tex, uv * 0.27 + rnd * 0.03).b;
	float crack = (1.0 - smoothstep(0.0, 0.03, crack_d)) * step(0.8 - decay * 0.35, hash(id + 3.0));
	float dirt = smoothstep(0.4, 0.85, broad.r) * (0.35 + 0.45 * decay);
	dirt += (1.0 - smoothstep(0.0, 0.035, edge)) * 0.18;
	col = mix(col, vec3(0.05, 0.043, 0.034), clamp(dirt, 0.0, 0.85));
	col = mix(col, vec3(0.035, 0.03, 0.027), max(grout, crack * 0.85));

	float smear = texture(noise_tex, uv * vec2(0.9, 0.35) + 0.5).r;
	ALBEDO = col;
	ROUGHNESS = clamp(0.2 + 0.4 * smear + dirt * 0.45 + grout * 0.5 + crack * 0.4, 0.12, 1.0);
	SPECULAR = 0.5;
	// Slightly uneven tiles break up reflections.
	vec2 tilt = (vec2(rnd, hash(id + 1.3)) - 0.5) * 0.02;
	vec2 bevel = vec2(0.0);
	if (d.x < 0.005) { bevel.x = (f.x < 0.5 ? -1.0 : 1.0) * 0.25; }
	if (d.y < 0.005) { bevel.y = (f.y < 0.5 ? -1.0 : 1.0) * 0.25; }
	vec3 wn = normalize(n + ua * (tilt.x + bevel.x) + va * (tilt.y + bevel.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(wn, 0.0)).xyz);
}
