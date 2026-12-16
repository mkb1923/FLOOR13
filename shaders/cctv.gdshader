shader_type spatial;
render_mode unshaded;
// A monitor: live camera texture with scan lines, interference and dropouts.
uniform sampler2D feed : source_color, filter_linear;
uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.08;
uniform vec3 tint : source_color = vec3(0.72, 0.9, 0.82);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float frame = floor(TIME * 24.0);
	vec2 uv = UV;
	float tear = step(0.985 - noise_amount * 0.5, hash(vec2(floor(uv.y * 22.0), frame)));
	uv.x = fract(uv.x + tear * (hash(vec2(frame, 3.0)) - 0.5) * (0.04 + noise_amount * 0.5));
	vec3 pic = texture(feed, uv).rgb;
	float grey = dot(pic, vec3(0.35, 0.5, 0.15));
	float s = hash(floor(UV * vec2(240.0, 150.0)) + fract(frame * 0.137) * 91.0);
	float v = mix(grey * 1.25 + 0.012, s * 0.55, noise_amount);
	v *= 0.86 + 0.14 * sin(UV.y * 720.0);
	v += 0.05 * smoothstep(0.08, 0.0, abs(fract(UV.y + TIME * 0.13) - 0.5));
	vec2 c = UV - 0.5;
	v *= 1.0 - dot(c, c) * 1.3;
	ALBEDO = tint * v * power * 1.5 + vec3(0.004);
}
