shader_type canvas_item;
uniform float power = 1.;
void fragment(){
	vec2 p = (UV-.5)*2.;
	p.x *= 1.33;
	float a = atan(p.y,p.x);
	float t = TIME*5.;
	float r = length(p);
	float pulse = sin(t*1.6);
	float offset = .054*sin(a*6.+t)+.04*cos(a*11.-t*2.)+.022*sin(a*27.+t*2.);
	float d = abs(r-.68-.075*pulse-offset);
	float flash = smoothstep(.1,.9,pulse)*smoothstep(-.35,.5,cos(4.*a+t));
	float arc = exp(-d*21.)*flash;
	float glow = exp(-7.*d)*.54;
	vec3 color = mix(vec3(.48,.04,1.),vec3(.04,.12,.93),flash);
	color=mix(color,vec3(.04,.02,.29),clamp(arc*2.,0.,1.));
	float inner = max(0.,1.-r*1.45);
	COLOR=vec4(color+inner*vec3(.1,.65,.6),power*min(1.,glow+arc+inner)*(1.-smoothstep(.82,1.,r)));
}
