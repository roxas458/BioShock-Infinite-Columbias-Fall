shader_type spatial;
render_mode cull_disabled;
uniform bool flag = false;
uniform vec3 ink : source_color = vec3(.6,.05,.025);
void vertex() {
	float t = TIME*2.7 + MODEL_MATRIX[3].x;
	float f = flag ? UV.x : UV.y;
	VERTEX.z += f*(sin(t - f*5.2 + UV.y*.87)*.19 + sin(1.7*t-f*12.)*.038);
	VERTEX.y += f*.034*sin(t*1.14-UV.x*3.1);
}
void fragment() {
	vec2 p = UV;
	if (!flag && abs(p.x-.5)>.5-.49*p.y) discard;
	vec3 cloth=ink;
	if (flag) {
		cloth=mix(ink,vec3(.99,.88,.64),step(.5,fract(4.5*p.y)));
		if (p.x<.42 && p.y<.56) {
			vec2 d=(p-vec2(.21,.28))*vec2(1.55,1.);
			float star=cos(5.*atan(d.x,-d.y));
			cloth=mix(vec3(.015,.062,.157),vec3(1.,.75,.28),1.-step(.158+.047*star,length(d)));
		}
	}
	ALBEDO=cloth;
	ROUGHNESS=.82;
	EMISSION=cloth*.14;
}
