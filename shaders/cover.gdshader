shader_type canvas_item;
render_mode unshaded;
uniform sampler2D poster : source_color,filter_linear,repeat_disable;
uniform float motion = 1.0;
uniform float pulse = 1.0;
uniform float ending = 0.0;
void fragment(){
	float aspect=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	vec2 film=vec2((UV.x-.694)*aspect*1.5+.5,UV.y);
	float page=smoothstep(0.,.09,film.x)*(1.-smoothstep(.92,1.,film.x));
	vec2 spill=vec2(UV.x, .46+(UV.y-.5)/aspect/1.5);
	vec3 back=texture(poster,spill).rgb*.105+vec3(.014,.022,.021);
	vec3 ink=texture(poster,film).rgb;
	float lamp=1.-smoothstep(.03,.32,distance(film,vec2(.70,.13)));
	float breath=.965+.035*sin(TIME*1.4)+.028*sin(TIME*11.1)*sin(TIME*.72);
	ink*=mix(1.,breath,pulse*lamp);
	vec3 rgb=mix(back,ink,page);
	vec2 q=vec2(UV.x*aspect+UV.y*.038,UV.y)*vec2(145.,3.);
	float seed=fract(sin(floor(q.x)*12.15)*4191.43);
	float rain=fract(q.y-TIME*motion*(.55+seed)+seed*53.);
	float line=(1.-smoothstep(.0,.045,abs(fract(q.x)-.5)))*smoothstep(.89,1.,rain)*step(.69,seed);
	rgb+=vec3(.12,.15,.14)*line*motion*(lamp+.24);
	float phase=mod(TIME,43.);
	float ghost=smoothstep(21.,22.,phase)*(1.-smoothstep(22.5,22.85,phase))*pulse;
	vec2 g=film-vec2(.165,.465);
	float head=length(g*vec2(1.,1.23));
	float shroud=1.-smoothstep(.023,.039,head);
	shroud+=1.-smoothstep(.062,.098,length((g-vec2(.0,.135))*vec2(1.,.55)));
	ink*=1.-.73*ghost*clamp(shroud,0.,1.);
	rgb=mix(back,ink,page)+vec3(.12,.15,.14)*line*motion*(lamp+.24);
	if(ending>.5){
		rgb*=.28;
		rgb+=vec3(.06,.014,.008)*(1.-UV.y);
		if(ending>1.5) rgb+=vec3(.018,.047,.058)*UV.y;
	}
	COLOR=vec4(rgb,1.);
}
