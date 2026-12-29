shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap,repeat_disable;
uniform vec2 sun = vec2(.63,.04);
uniform float flare = 0.;
uniform float damage = 0.;
uniform float fade = 0.;
uniform float warmth = 0.;
void fragment() {
	vec2 uv=SCREEN_UV;
	vec3 rgb=textureLod(screen,uv,0.).rgb;
	vec3 soft=textureLod(screen,uv,2.).rgb;
	vec3 halo=textureLod(screen,uv,4.).rgb;
	// Haze in front of very bright surfaces and a cooler, quieter shadow range.
	float lum=dot(rgb,vec3(.2126,.7152,.0722));
	vec3 shade=vec3(.034,.035,.064)*(1.-smoothstep(.2,.82,lum));
	vec3 under=rgb*vec3(.97,.92,.99)+shade;
	vec3 high=rgb*vec3(1.,.945,.905);
	rgb=mix(under,high,smoothstep(.32,.97,lum));
	rgb += .11*(rgb-soft);
	rgb += .14*max(soft-.72,vec3(0.))+.24*max(halo-.65,vec3(0.));
	rgb -= .22*max(rgb-.89,vec3(0.));
	rgb = mix(rgb, rgb*vec3(1.13,.887,.80),warmth);
	vec2 d=(uv-sun)*vec2(1.78,1.);
	float rays=sin(39.*atan(d.y,d.x))*.018+sin(11.*atan(d.y,d.x))*.028;
	rgb+=vec3(1.,.78,.41)*flare*(.64*exp(-length(d)*9.)+.24*exp(-length(d)*3.)+rays*exp(-length(d)*4.));
	float edge=smoothstep(.24,.74,length((uv-.5)*vec2(.9,1.05)));
	rgb*=1.-edge*.21;
	rgb=mix(rgb,vec3(.72,.035,.01),damage*edge);
	COLOR=vec4(rgb*(1.-fade),1.);
}
