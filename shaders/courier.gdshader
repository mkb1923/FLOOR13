shader_type spatial;
// Simple clothing colours by bind-pose height. Only seen through cameras.
varying vec3 bind;

void vertex() { bind = vec3(UV.x, UV.y, UV2.x); }

void fragment() {
	vec3 jacket = vec3(0.16, 0.05, 0.02);
	vec3 col = bind.y > 1.52 ? vec3(0.5, 0.5, 0.48) : (bind.y > 0.98 ? jacket : vec3(0.025, 0.027, 0.035));
	if (bind.y > 1.6 && bind.y < 1.73 && bind.z > 0.1) { col = vec3(0.01); }
	if (abs(bind.y - 1.22) < 0.025 && abs(bind.x) < 0.3) { col = vec3(0.65, 0.65, 0.6); }
	if (bind.y < 0.16) { col = vec3(0.015); }
	ALBEDO = col * (0.5 + 0.5 * UV2.y);
	ROUGHNESS = bind.y > 1.52 ? 0.25 : 0.8;
}
