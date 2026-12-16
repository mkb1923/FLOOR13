shader_type spatial;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
#include "surface_common.gdshaderinc"

uniform vec3 upper_color : source_color = vec3(0.62, 0.58, 0.49);
uniform vec3 lower_color : source_color = vec3(0.2, 0.27, 0.23);
uniform vec3 plaster_color : source_color = vec3(0.4, 0.37, 0.33);
uniform float dado_height = 1.22;
uniform float ceiling_height = 2.7;
uniform float decay : hint_range(0.0, 1.0) = 0.2;
uniform float warp : hint_range(0.0, 1.0) = 0.0;

float peel(vec2 uv) {
	float n = texture(noise_tex, uv * 0.17).r * 0.72 + texture(noise_tex, uv * 0.9).a * 0.28;
	float low = exp(-max(uv.y, 0.0) * 2.2) * 0.13;
	return smoothstep(0.0, 0.022, n + low - mix(0.79, 0.56, decay));
}

float height(vec2 uv, float p) {
	float skin = texture(noise_tex, uv * 1.7).g * 0.0012 + texture(noise_tex, uv * 0.5).r * 0.004;
	return skin - p * 0.0035 + p * texture(noise_tex, uv * 2.3).r * 0.004;
}

void vertex() {
	o_pos = VERTEX;
	o_nrm = NORMAL;
	// Only ever bulges into the room, so no gaps open up behind it.
	float along = VERTEX.x + VERTEX.z;
	float wave = sin(along * 1.7 + TIME * 0.8) * sin(VERTEX.y * 1.6 + TIME * 0.5) + 0.6 * sin(along * 4.1 - TIME * 1.3);
	VERTEX += NORMAL * warp * 0.11 * max(wave, 0.0) * smoothstep(0.0, 0.5, VERTEX.y) * smoothstep(2.7, 2.2, VERTEX.y);
}

void fragment() {
	vec3 n = normalize(o_nrm);
	vec2 uv; vec3 ua; vec3 va;
	project(o_pos, n, uv, ua, va);
	float p = peel(uv);
	const float e = 0.004;
	float h = height(uv, p);
	float hu = height(uv + vec2(e, 0.0), peel(uv + vec2(e, 0.0)));
	float hv = height(uv + vec2(0.0, e), peel(uv + vec2(0.0, e)));

	vec4 broad = texture(noise_tex, uv * 0.23 + 0.37);
	float fine = texture(noise_tex, uv * 2.1).g;
	float edge = dado_height + (texture(noise_tex, uv * 0.8).r - 0.5) * 0.006;
	float lower = 1.0 - smoothstep(edge - 0.002, edge + 0.002, o_pos.y);
	float stripe = smoothstep(0.017, 0.014, abs(o_pos.y - edge - 0.012));

	vec3 col = mix(upper_color, lower_color, lower);
	col = mix(col, lower_color * 0.45, stripe);
	col *= 0.86 + 0.28 * broad.r;
	float rough = mix(0.88, 0.42 + 0.25 * broad.a, lower);

	vec3 bare = plaster_color * (0.65 + 0.6 * texture(noise_tex, uv * 1.3).r);
	col = mix(col, bare, p);
	rough = mix(rough, 0.95, p);

	float crack_d = texture(noise_tex, uv * 0.31 + 0.11).b;
	float crack = (1.0 - smoothstep(0.0, 0.035, crack_d)) * smoothstep(0.5, 0.68, broad.a + decay * 0.25);
	col *= 1.0 - 0.75 * crack;

	// Grime gathers at the floor, under the ceiling and in vertical runs.
	float streak = texture(noise_tex, vec2(uv.x * 0.55, uv.y * 0.035 + 0.2)).r;
	float runs = smoothstep(0.56 - decay * 0.12, 0.85, streak) * smoothstep(0.6, ceiling_height, o_pos.y);
	float floor_dirt = exp(-max(o_pos.y, 0.0) * 6.0) * (0.45 + 0.5 * fine);
	float top_dirt = exp(-(ceiling_height - o_pos.y) * 5.0) * 0.4 * broad.r;
	float hands = smoothstep(0.55, 0.8, broad.a) * exp(-pow((o_pos.y - 1.05) * 2.4, 2.0)) * 0.25;
	float dirt = clamp(runs * 0.6 + floor_dirt + top_dirt + hands, 0.0, 0.9);
	col = mix(col, vec3(0.055, 0.045, 0.032), dirt);
	rough = mix(rough, 0.92, dirt * 0.7);

	float tide = 0.21 + 0.17 * broad.a + 0.05 * fine + 0.12 * decay;
	float damp = 1.0 - smoothstep(tide - 0.04, tide, o_pos.y);
	col *= mix(vec3(1.0), vec3(0.61, 0.69, 0.66), damp);
	rough = mix(rough, 0.39, clamp(runs * 0.6 + damp * 0.55, 0.0, 1.0));
	vec4 coat=texture(patina,uv*0.44);
	float curl = smoothstep(.39,.68,coat.r)*(.25+.75*decay);
	float repeat_x = fract(uv.x*2.0);
	float sprig = 1.-smoothstep(.025,.06,abs(abs(repeat_x-.5)-.19*abs(sin(uv.y*14.))));
	float trim = (1.-step(1.,dado_height))*sprig*(1.-curl);
	col*=1.-trim*.25-.12*coat.g;
	col=mix(col,plaster_color*(.67+.56*coat.b),curl);
	col+=vec3(.037,.032,.021)*coat.a;
	rough=clamp(rough+.16*curl-.13*coat.g,.25,.97);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	vec3 wn = bump(n, ua, va, h, hu, hv, e);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(wn, 0.0)).xyz);
}
