shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

varying float flicker;
void vertex() {
	float phase = dot(MODEL_MATRIX[3].xyz, vec3(3.,7.,13.));
	flicker = .93 + .07 * sin(phase + 10.*TIME) + .09*cos(2.72*phase+5.73*TIME);
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV-.5)*vec2(2.,2.1);
	float d = length(p);
	ALBEDO=vec3(1.,.61,.15) + vec3(0.,.26,.42)*exp(-7.*d);
	ALPHA = flicker * (exp(-4.3*d)*.78+.22*exp(-19.*d));
}
