shader_type spatial;
// Frosted cabin window. Light bands slide past while the lift is "moving".
uniform float travel = 0.0;
uniform float motion : hint_range(0.0, 1.0) = 0.0;
varying vec3 o_pos;

void vertex() { o_pos = VERTEX; }

void fragment() {
	float y = fract(o_pos.y * 0.36 + travel);
	float band = smoothstep(0.0, 0.1, y) * smoothstep(0.34, 0.16, y);
	ALBEDO = vec3(0.02, 0.025, 0.025);
	ROUGHNESS = 0.28;
	EMISSION = vec3(0.95, 0.72, 0.42) * band * motion * 0.9;
}
