shader_type spatial;
// Pale, deteriorating skin. Patterns live in bind-pose space (UV, UV2.x) so
// they stay attached while the rig moves. UV2.y is baked cavity.
uniform sampler2D pores : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 skin_color : source_color = vec3(0.43, 0.385, 0.325);
uniform float decay : hint_range(0.0, 1.0) = 0.3;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.25;
varying vec3 bind;
varying vec3 bind_n;

void vertex() {
	bind = vec3(UV.x, UV.y, UV2.x);
	bind_n = NORMAL;
}

vec4 wrap(vec3 p, float scale) {
	vec3 w = pow(abs(normalize(bind_n)), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(noise_tex, p.zy * scale) * w.x + texture(noise_tex, p.xz * scale + 0.3) * w.y + texture(noise_tex, p.xy * scale + 0.7) * w.z;
}

void fragment() {
	vec4 broad = wrap(bind, 0.9);
	vec4 mid = wrap(bind, 3.1);
	vec4 fine = wrap(bind, 9.0);
	float cavity = UV2.y;
	float ax = abs(bind.x);

	vec3 col = skin_color * (0.72 + 0.5 * mid.r);
	col = mix(col, col * vec3(0.72, 0.74, 0.86), smoothstep(0.45, 0.75, broad.a) * 0.7);
	// Veins just under the surface.
	float vein = 1.0 - smoothstep(0.0, 0.07, wrap(bind, 1.7).b);
	col = mix(col, vec3(0.12, 0.1, 0.14), vein * (0.3 + 0.35 * decay));
	// Dead, darkened tissue creeping in from the extremities.
	float reach = smoothstep(0.3, 0.72, ax) + smoothstep(0.5, 0.05, bind.y) + 0.35 * smoothstep(0.5, 0.2, abs(bind.y - 1.2));
	float rot = smoothstep(0.0, 0.16, broad.r * 0.65 + mid.r * 0.35 + reach * (0.12 + 0.3 * decay) - mix(0.86, 0.52, decay));
	vec3 dead = mix(vec3(0.035, 0.026, 0.022), vec3(0.13, 0.085, 0.065), fine.g * mid.a);
	col = mix(col, dead, rot * 0.93);
	// Split skin.
	float split = (1.0 - smoothstep(0.0, 0.03, wrap(bind, 0.8).b)) * smoothstep(0.45, 0.7, broad.a + decay * 0.3);
	col = mix(col, vec3(0.05, 0.012, 0.01), split * 0.85);
	// Sunken places: sockets, mouth, between the ribs.
	float deep = smoothstep(0.75, 0.1, cavity);
	col *= mix(1.0, 0.05, deep);
	col = mix(col, col * vec3(0.5, 0.4, 0.38), smoothstep(1.0, 0.7, cavity) * 0.6);
	float eyes = exp(-pow(length((vec3(ax, bind.yz) - vec3(0.034, 2.042, 0.12)) * vec3(1.0, 1.2, 0.6)) / 0.034, 2.0));
	col *= 1.0 - 0.9 * eyes;
	float throat = (1.0-smoothstep(0.02,0.17,abs(bind.y-1.84)))*smoothstep(-0.01,0.06,bind.z);
	float sinew = smoothstep(0.44,0.8,mid.b+fine.a*0.13);
	col = mix(col,col*vec3(0.28,0.24,0.31),throat*sinew*(0.34+decay*0.6));
	// Uneven tear tracks below the sockets, fixed in bind space.
	float mask = smoothstep(0.07, 0.115, bind.z) * smoothstep(1.925, 1.995, bind.y) * (1.0 - smoothstep(2.035, 2.055, bind.y));
	float track = mask * (1.0 - smoothstep(0.002, 0.021, abs(ax - 0.033 + (mid.r - 0.5) * 0.026)));
	col = mix(col, vec3(0.025, 0.019, 0.029), track * (0.46 + fine.r * 0.46));
	col *= mix(vec3(1.0), vec3(0.69, 0.78, 0.88), smoothstep(0.53, 0.8, broad.g + mid.g * 0.14));

	// Grey and dull: lamplight must never bleach it.
	col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 0.75) * mix(0.62, 0.48, decay);
	// Asymmetric healed stitch marks on the left cheek, in bind space.
	float cheek = smoothstep(0.014,0.029,bind.x) * (1.0-smoothstep(0.065,0.09,bind.x)) * smoothstep(0.035,0.085,bind.z);
	float ridge = cheek * (1.0-smoothstep(0.002,0.011,abs(bind.y-1.962-bind.x*0.65+0.006*mid.r)));
	float stitch = ridge * smoothstep(0.17,0.55,sin(bind.x*610.0));
	col = mix(col,vec3(0.12,0.065,0.061),ridge*0.78);
	col *= 1.0-0.84*stitch;
	vec2 atlas = (UV + vec2(UV2.x*0.37,UV2.x*0.14))*2.2;
	float enamel = smoothstep(0.119,0.143,bind.z)*(1.0-smoothstep(0.02,0.037,ax))*(1.0-smoothstep(0.032,0.052,abs(bind.y-1.978)));
	float hollow = (1.0-smoothstep(0.012,0.032,abs(bind.y-2.05+0.115*bind.x-0.23*ax)))*smoothstep(0.081,0.139,bind.z);
	float oil = texture(grain,atlas).r;
	col *= 1.0-0.94*hollow;
	col = mix(col,vec3(0.56,0.48,0.31),enamel*0.7);
	col *= mix(vec3(0.68,0.59,0.56),vec3(1.1,1.13,1.18),oil);
	float ribs = smoothstep(1.18,1.4,bind.y)*(1.-smoothstep(1.52,1.72,bind.y))*(1.-smoothstep(.12,.20,ax));
	float ridge_line = pow(.5+.5*cos((bind.y+ax*.49+mid.r*.013)*113.),4.);
	col *= 1.-.42*ridge_line*ribs;
	float socket = 1.-smoothstep(.0,.033,length(vec2((ax-.044)*.66,bind.y-2.027)));
	col = mix(col,vec3(.014,.006,.005),socket*smoothstep(.035,.083,bind.z));
	float bruise=1.-smoothstep(.009,.045,length(vec2(ax-.047,bind.y-2.008)));
	col=mix(col,col*vec3(.65,.38,.53),bruise*smoothstep(.055,.103,bind.z));
	float veins=1.-smoothstep(.001,.017,abs(mid.g+.09*fine.r-.56));
	col*=1.-vec3(.08,.24,.15)*veins;
	ALBEDO = col * (1.0 - darkness);
	ROUGHNESS = clamp(0.42 + oil*0.42 - 0.22*ridge - track * 0.36 - 0.3 * wet * (0.4 + broad.g) + 0.2 * rot + deep * 0.3 - split * 0.35, 0.16, 1.0);
	SPECULAR = 0.42 * (1.0 - deep) * (1.0 - darkness);
	BACKLIGHT = vec3(0.05, 0.015, 0.01) * (1.0 - rot);
	vec2 slope = texture(pores,atlas).rg*2.0-1.0;
	vec3 du = dFdx(VERTEX);
	vec3 dv = dFdy(VERTEX);
	vec2 u = dFdx(atlas);
	vec2 v = dFdy(atlas);
	vec3 tangent = du*v.y-dv*u.y;
	vec3 across = dv*u.x-du*v.x;
	float gain = inversesqrt(max(1.0e-14,max(dot(tangent,tangent),dot(across,across))));
	NORMAL = normalize(NORMAL + (tangent*slope.x+across*slope.y)*gain*0.51 + (vec3(fine.g, fine.r, mid.g) - 0.5) * (0.28 + 0.35 * rot));
}
