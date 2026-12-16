shader_type spatial;
render_mode cull_disabled;
// Strands are modelled hanging straight down from the head bone. `fall` is
// the direction they should really hang in, in head space.
uniform vec3 fall = vec3(0.0, -1.0, 0.0);

void vertex() {
	float hang = clamp(0.11 - VERTEX.y, 0.0, 0.7);
	VERTEX += (fall - vec3(0.0, -1.0, 0.0)) * hang * 0.92;
	VERTEX.x += sin(TIME * 2.1 + VERTEX.z * 40.0) * hang * hang * 0.073;
}

void fragment() {
	ALBEDO = vec3(0.011, 0.009, 0.008);
	ROUGHNESS = 0.34+0.18*abs(NORMAL.y);
	SPECULAR = 0.45;
}
