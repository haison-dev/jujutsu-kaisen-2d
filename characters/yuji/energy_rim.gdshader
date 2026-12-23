shader_type canvas_item;
render_mode unshaded;

uniform float seconds;
uniform float burst;
uniform bool punching;
uniform vec2 knuckles;
uniform vec2 guard_hand;
uniform vec2 axis;
uniform float drive;
uniform float contact;
varying vec4 actor_tint;

void vertex() {
	actor_tint = COLOR;
}

void fragment() {
	vec2 p = (UV - 0.5) / TEXTURE_PIXEL_SIZE;
	vec4 src = texture(TEXTURE, UV);
	if (abs(p.x) < 160.0 && p.y > -116.0 && p.y < 108.0) {
		float t = seconds * 8.2;
		float swirl = sin(p.y*0.103 + t + p.x*0.078) + 0.52*sin(p.y*0.19 - p.x*0.14 + t*1.63);
		float wick = 0.5 + 0.5*sin(p.x*0.205 + swirl*1.6 + t*0.51);
		vec2 rise = vec2(swirl*3.5, 3.0 + (16.0+burst*7.0)*wick*wick);
		float fire = 0.0;
		float halo = 0.0;
		float rim = 0.0;
		float outside = 0.0;
		for(int i=0; i<8; i++){
			float angle = float(i)*0.78539816;
			vec2 dir = vec2(cos(angle),sin(angle));
			float near_sample = smoothstep(0.95, 0.998, texture(TEXTURE, UV + dir * TEXTURE_PIXEL_SIZE * 3.4).a);
			rim = max(rim, near_sample);
			outside += 1.0 - near_sample;
			vec2 offset = rise * (0.55 + 0.45*dir.y) + dir*(9.0+swirl+burst*4.0);
			fire += smoothstep(0.95, 0.998, texture(TEXTURE, UV + offset * TEXTURE_PIXEL_SIZE).a);
			offset += dir*9.0;
			halo += smoothstep(0.95, 0.998, texture(TEXTURE, UV + offset * TEXTURE_PIXEL_SIZE).a);
		}
		fire *= 0.125;
		float strength = (1.0-smoothstep(135.0,160.0,abs(p.x))) * smoothstep(-110.0,-97.0,p.y) * (1.0-smoothstep(96.0,107.0,p.y));
		float shell = smoothstep(0.0,0.62,fire);
		vec3 flame = mix(vec3(0.008,0.025,0.08),vec3(0.10,0.54,0.96),shell);
		float alpha = max(max(rim, smoothstep(0.08,0.42,fire)*0.93), min(0.45,halo*0.105)) * strength;
		// Avoid highlighting tiny holes between overlapping parts of the rig.
		alpha *= smoothstep(0.5, 3.0, outside);
		float edge = smoothstep(1.0, 3.5, outside) * strength;
		vec3 tint = vec3(0.22,0.84,1.0);
		src.rgb = mix(src.rgb, tint, (0.68*edge + 0.085*strength)*src.a*src.a);
		src.rgb = mix(flame, src.rgb, src.a / max(0.001, src.a + alpha*(1.0-src.a)));
		src.a += alpha*(1.0-src.a);
	}
	// Keep the trail in the forearm's frame so it turns upward on the uppercut.
	if (punching && abs(p.x)<225.0 && abs(p.y)<165.0) {
		vec2 delta = p-knuckles;
		float along = dot(delta,axis);
		float across = dot(delta,vec2(-axis.y,axis.x));
		float wake = clamp(-along/(33.0+65.0*drive),0.0,1.0);
		float clock = seconds*17.0;
		float curl = sin(along*0.095+clock)*7.0 + sin(along*0.18+clock*1.4)*3.0;
		float width = 19.0 + drive*8.0 + contact*6.0;
		float brush = sin(across*0.37+along*0.06+clock)*3.4 + sin(across*0.81-clock)*1.7;
		float field = width-length(delta)+brush;
		if (along<0.0 && wake<1.0) {
			float ribbon = width*(1.0-wake)-abs(across-curl*wake*2.0)+brush;
			field = max(field,ribbon-8.0*smoothstep(0.77,1.0,wake));
		}
		field = max(field,17.0-distance(p,guard_hand)+brush*0.55);
		float core = smoothstep(0.0,5.0,field);
		float ink = smoothstep(-5.0,-2.0,field);
		float shine = exp(-dot(delta,delta)/850.0);
		vec3 cyan = mix(vec3(0.02,0.46,0.94),vec3(0.65,1.0,1.0),shine+contact*0.2);
		vec3 paint = mix(vec3(0.006,0.018,0.045),cyan,core);
		float opacity = ink*mix(0.95,0.60,core*src.a);
		float coverage = src.a+opacity*(1.0-src.a);
		src.rgb = mix(src.rgb,paint,opacity/max(coverage,0.001));
		src.rgb += vec3(0.18,0.57,0.68)*shine*(0.49+contact);
		src.a = coverage;
	}
	COLOR = src * actor_tint;
}
