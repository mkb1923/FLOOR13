shader_type spatial;
// Wet asphalt: puddles collect in the broad noise and ripple while it rains.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rain : hint_range(0.0, 1.0) = 1.0;
varying vec3 w_pos;

void vertex() { w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = w_pos.xz;
	vec4 broad = texture(noise_tex, p * 0.09);
	vec4 fine = texture(noise_tex, p * 1.7);
	float puddle = smoothstep(0.5, 0.62, broad.r * 0.75 + fine.a * 0.2);
	vec3 col = mix(vec3(0.055, 0.056, 0.06), vec3(0.028, 0.029, 0.032), fine.g);
	col *= mix(1.0, 0.4, puddle);
	vec2 rip = vec2(0.0);
	float near_rain = rain * (1.0 - smoothstep(6.0, 17.0, length(CAMERA_POSITION_WORLD - w_pos)));
	for (int i = 0; i < 3; i++) {
		if (near_rain < 0.001) { break; }
		vec2 cell_p = p * (2.6 + float(i)) + float(i) * 3.7;
		vec2 id = floor(cell_p);
		vec2 f = fract(cell_p) - 0.5;
		float h = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5);
		float t = fract(TIME * 1.3 + h);
		vec2 c = f - (vec2(fract(h * 17.0), fract(h * 31.0)) - 0.5) * 0.5;
		float d = length(c);
		rip += (0.25 + 0.75*puddle) * normalize(c + 1e-4) * sin((d - t * 0.5) * 60.0) * exp(-abs(d - t * 0.5) * 30.0) * (1.0 - t);
	}
	float fissure = 1.-smoothstep(.001,.012,abs(broad.b-.46+.08*(fine.g-.5)));
	float track = smoothstep(.69,.96,texture(noise_tex,p*vec2(.017,.42)).b);
	col *= 1.-.36*fissure-.18*track;
	puddle = clamp(puddle+track*.26,0.,1.);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.5, 0.36, fine.r), 0.065, puddle);
	SPECULAR = 0.55;
	vec3 n = normalize(vec3((fine.r - 0.5) * 0.35 * (1.0 - puddle) + rip.x * 0.22 * near_rain * (0.3 + puddle), 1.0, (fine.g - 0.5) * 0.35 * (1.0 - puddle) + rip.y * 0.22 * near_rain * (0.3 + puddle)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
