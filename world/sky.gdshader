shader_type sky;
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform float dusk=0.;
void sky() {
	vec3 c = texture(clouds, SKY_COORDS).rgb;
	float f = smoothstep(.19, .68, (c.r+c.g)*.55);
	vec3 sun = vec3(1.,.86,.6);
	vec3 heaven = mix(vec3(.54,.77,.94),vec3(.24,.58,.87),smoothstep(.0,.54,EYEDIR.y));
	heaven = mix(heaven,mix(vec3(.82,.85,.86),vec3(1.0,.99,.97),f),smoothstep(.00,.78,f));
	float mist=1.-smoothstep(-.24,.15,EYEDIR.y);
	float glow=pow(max(0.,dot(EYEDIR,normalize(vec3(.27,.29,-1.)))),15.);
	vec3 morning=mix(heaven,vec3(.96,.91,.79),mist)+sun*.28*glow;
	vec3 late=mix(vec3(1.,.51,.196),vec3(.207,.18,.384),smoothstep(.0,.56,EYEDIR.y));
	late+=f*vec3(.57,.285,.108)+vec3(1.,.51,.19)*glow*.52;
	COLOR=mix(morning,late,dusk);
}
