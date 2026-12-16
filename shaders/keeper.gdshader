shader_type spatial;
render_mode cull_disabled;
uniform float darkness;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void fragment(){
	vec2 u=UV*vec2(1.45,1.);
	float dirt=texture(grain,u).r;
	float thread=texture(grain,u*8.).r;
	float edge=min(UV.x,1.-UV.x);
	float seam=1.-smoothstep(.004,.009,abs(edge-.022));
	float band=1.-smoothstep(.017,.023,abs(UV.y-.42+.018*UV.x));
	float wet=smoothstep(.49,1.,UV.y+.29*(dirt-.5));
	vec3 cloth=mix(vec3(.028,.033,.031),vec3(.153,.137,.096),dirt);
	cloth=mix(cloth,vec3(.05,.018,.01),wet*.8);
	ALBEDO=(cloth*(.68+.54*thread)+vec3(.09,.07,.045)*seam+vec3(.12,.105,.074)*band)*(1.-darkness);
	ROUGHNESS=.94-.41*wet-.16*thread-.18*band;
}
