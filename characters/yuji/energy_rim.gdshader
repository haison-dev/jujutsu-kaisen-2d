shader_type canvas_item;
render_mode unshaded;

uniform float seconds;
uniform float burst;
uniform float density = 1.0; // Texture pixels per world unit.
uniform vec4 rim_base = vec4(0.04, 0.42, 1.0, 1.0);
uniform vec3 rim_light = vec3(0.4, 1.0, 1.0);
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
	vec2 p = (UV - 0.5) / TEXTURE_PIXEL_SIZE / density;
	vec4 src = texture(TEXTURE, UV);
	// The transparent viewport has already premultiplied the soft glow.
	src.rgb /= max(src.a, .001);
	if (abs(p.x) < 160.0 && p.y > -116.0 && p.y < 108.0) {
		// Separate painted cels carry the flames. Sample only the narrow rim of the fighter.
		vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x * 3.0 * density, 0.0);
		vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y * 3.0 * density);
		vec4 neighbors = vec4(texture(TEXTURE, UV + dx).a, texture(TEXTURE, UV - dx).a,
			texture(TEXTURE, UV + dy).a, texture(TEXTURE, UV - dy).a);
		float outside = 1.0 - min(min(neighbors.x, neighbors.y), min(neighbors.z, neighbors.w));
		float edge = smoothstep(0.16, 0.78, outside) * smoothstep(0.95, 0.998, src.a);
		float pulse = 0.5 + 0.5 * sin(seconds * 9.0 + p.y * 0.065);
		vec3 rim = mix(rim_base.rgb, rim_light, pulse);
		src.rgb = mix(src.rgb, rim, edge * rim_base.a * (0.58 + burst * 0.26));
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
