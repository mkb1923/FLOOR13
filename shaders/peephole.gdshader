shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p = UV - vec2(0.5);
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length(p);
	vec2 uv = vec2(0.5) + p * vec2(0.73,1.18) * (0.72 + 1.95*d*d);
	vec3 feed = texture(TEXTURE,clamp(uv,vec2(0.0),vec2(1.0))).rgb;
	float rim = smoothstep(0.34,0.37,d)*(1.0-smoothstep(0.37,0.389,d));
	COLOR = vec4(feed * vec3(0.83,0.97,0.91) * (1.0-smoothstep(0.27,0.37,d)) + rim*vec3(0.08,0.06,0.03),1.0);
}
