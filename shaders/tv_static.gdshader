shader_type spatial;
render_mode unshaded;
uniform float power : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float frame = floor(TIME * 24.0);
	vec2 cell = floor(UV * vec2(190.0, 140.0));
	float s = hash(cell + fract(frame * 0.137) * 91.0);
	float roll = smoothstep(0.0, 0.12, abs(fract(UV.y + TIME * 0.21) - 0.5));
	vec2 c = UV - 0.5;
	float vig = 1.0 - dot(c, c) * 2.2;
	// A shape that is only legible from a distance.
	float head = smoothstep(0.15, 0.1, length((UV - vec2(0.5, 0.42)) * vec2(1.35, 1.0)));
	float body = smoothstep(0.26, 0.2, length((UV - vec2(0.5, 0.95)) * vec2(1.0, 0.75)));
	float shape = max(head, body) * (0.35 + 0.2 * sin(TIME * 0.6));
	ALBEDO = vec3(0.62, 0.74, 0.85) * s * (0.5 + 0.5 * roll) * vig * (1.0 - shape) * power * 1.5;
}
