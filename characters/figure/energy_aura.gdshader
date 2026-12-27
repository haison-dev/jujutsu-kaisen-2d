shader_type canvas_item;
render_mode unshaded;

uniform float seconds;
uniform bool foreground = false;
uniform vec3 edge : source_color;
uniform vec3 light_color : source_color;

// Read the sprite fade before Godot multiplies COLOR by the first cel's alpha.
varying float fade_out;
void vertex() {
	fade_out = COLOR.a;
}

vec2 cell_uv(vec2 p, float frame) {
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	return (cell + clamp(p, vec2(.003), vec2(.997))) / vec2(4.0, 2.0);
}

// The upper wisps turn in over the head. Leave a gap below the player name.
float crest(float x, float h) {
	float turn = 9.0 * x - seconds * 4.1;
	float top = .652 - .36 * x * x - .64 * pow(abs(x), 4.0);
	top += .019 * sin(turn) + .011 * sin(turn * 2.1 + .6);
	float inside = top - h;
	float wisps = .054 * pow(.5 + .5 * sin(2.8 * turn + 6.0 * h), 4.0);
	float flame = smoothstep(-.02, .006, inside + wisps) * (1.0 - smoothstep(.02, .14, inside));
	float glint = exp(-abs(inside - .013) * 115.0) * (.65 + .35 * cos(turn));
	return (flame + glint) * smoothstep(.26, .49, h);
}

vec4 plume(vec4 ink, float h, float x, float wave) {
	float y = clamp(h / .865, 0.0, 1.0);
	float taper = sqrt(max(0.0, sin(3.14159 * pow(y, .76))));
	float curl = .056 * sin(wave) + .031 * sin(1.83 * wave + x * 8.0);
	float radius = abs(x + .036 * y * sin(seconds * 6.0 + y * 3.0));
	float d = (.77 + curl) * taper - radius;
	float fade = smoothstep(-.035, .07, h) * (1.0 - smoothstep(.52, .79, h));
	float flame = smoothstep(-.07, .04, d) * fade;
	// Narrow jets break up the outline and drift upwards at different rates.
	float jets = abs(fract(x * 5.1 + .2 * sin(wave + 3.0 * x) + seconds * .37) - .5);
	float tongue = smoothstep(.0, .035, d + .18 - jets * .64) * fade;
	flame = max(flame, .86 * tongue);
	float gleam = smoothstep(.33, .84, ink.g) + .24 * sin(wave * 1.6) * ink.a;
	float strand = exp(-abs(d - .03) * 55.0) * fade * (.58 + .42 * sin(wave + x));
	float intensity = .45 * ink.a + .33 * flame + .51 * gleam + strand;
	vec3 color = mix(edge, light_color, smoothstep(.08, .56, intensity));
	color = mix(color, vec3(1.0), smoothstep(1.02, 1.37, intensity));

	vec2 center = vec2(x, (h - .36) * 2.1);
	float glow = pow(max(0.0, 1.0 - dot(center,center)), 1.5);
	float foot = exp(-abs(h) * 65.0 - x*x * 3.8);
	float alpha = .28 * glow + .83 * ink.a + .21 * flame + .65 * strand + foot;
	// Fade above the shoulders, especially near the centre where the name is drawn.
	alpha *= 1.0 - smoothstep(.58 + .10 * radius, .78 + .07 * radius, h);
	color = mix(color, light_color, .23 * (1.0 - flame));
	color = mix(color, mix(light_color, vec3(1.0), .76), foot);
	float crown = crest(x, h);
	color = mix(color, light_color, smoothstep(.0, 1.0, crown));
	color = mix(color, vec3(1.0), smoothstep(1.04, 1.76, crown));
	alpha = max(alpha, .86 * crown);
	return vec4(color, clamp(alpha, 0.0, 1.0));
}

// A low crescent passes the ankles, then turns up into the painted side flames.
vec4 sweep(vec2 uv) {
	float x = (uv.x - .5) * 2.0;
	float h = .877 - uv.y;
	float phase = x * 4.5 - seconds * 5.4;
	float radius = abs(x + .018 * sin(phase));
	float turn = pow(radius, 3.0);
	float base = -.024 + .22 * turn + .013 * sin(phase);
	float arch = base + .036 + .15 * turn + .035 * cos(phase * .76);
	float band = abs(h - base);
	float tip = abs(h - arch);
	float ends = 1.0 - smoothstep(.62, .80, radius);
	float width = .009 + .034 * turn + .005 * sin(phase + .7);
	float ribbon = 1.0 - smoothstep(width, width + .009, band);
	float spark = exp(-tip * 120.0) * (.5 + .5 * cos(phase + .25));
	float glow = exp(-band * 26.0) + .58 * exp(-tip * 38.0);
	float brush = smoothstep(.3, .64, radius) * smoothstep(base, base + .024, h);
	brush *= 1.0 - smoothstep(arch, arch + .022, h);
	float core = exp(-band * 185.0) + spark;
	vec3 color = mix(edge, light_color, clamp(ribbon + brush + glow * .45, 0.0, 1.0));
	color = mix(color, vec3(1.0), smoothstep(.27, .94, core));
	float alpha = .44 * glow + .74 * ribbon + .35 * brush + .8 * spark;
	return vec4(color, min(alpha, 1.0) * ends * smoothstep(-.12, -.065, h));
}

void fragment() {
	vec2 uv = UV * vec2(4.0, 2.0);
	if (foreground) {
		COLOR = sweep(uv);
	} else {
		float h = .877 - uv.y;
		float x = (uv.x - .5) * 2.0;
		float wave = h * 16.0 - seconds * 7.6 + x * 1.3;
		vec2 sample_uv = uv;
		sample_uv.x += h * .025 * sin(wave);
		float phase = mod(seconds * 12.0, 8.0);
		float frame = floor(phase);
		vec4 a = texture(TEXTURE, cell_uv(sample_uv, frame));
		vec4 b = texture(TEXTURE, cell_uv(sample_uv, mod(frame + 1.0, 8.0)));
		vec4 ink = mix(vec4(a.rgb * a.a, a.a), vec4(b.rgb * b.a, b.a), smoothstep(0.0, 1.0, fract(phase)));
		COLOR = plume(ink, h, x, wave);
	}
	COLOR.a *= fade_out;
}
