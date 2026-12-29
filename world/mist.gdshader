shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform float phase;
void fragment() {
	vec2 p = UV-.5;
	float n = texture(vapor,UV*vec2(1.5,.87)+vec2(phase+TIME*.003,.1)).r;
	float w = texture(vapor,UV*vec2(3.9,1.7)+vec2(.42+TIME*.001,phase)).r;
	float f = smoothstep(.08,.51,.63*n+.37*w-1.42*dot(p,p));
	ALBEDO=mix(vec3(.64,.74,.87),vec3(1.,.98,.93),smoothstep(.1,.79,n+.39-.64*UV.y));
	ALPHA=.92*f;
}
