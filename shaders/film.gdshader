shader_type canvas_item;
// Vignette and grain drawn as an overlay: no screen copy needed.
uniform float vignette = 0.55;
uniform float grain = 0.05;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 c = UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(c * vec2(1.15, 1.0))) * vignette;
	float g = (hash(floor(FRAGCOORD.xy / 1.5) + fract(floor(TIME * 24.0) * 0.317) * 61.0) - 0.5) * grain;
	COLOR = vec4(vec3(max(g, 0.0) * 4.0), clamp(v + abs(g), 0.0, 1.0));
	COLOR.rgb *= 1.0 - v;
}
