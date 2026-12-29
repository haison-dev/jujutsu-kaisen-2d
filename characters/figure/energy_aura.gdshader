shader_type canvas_item;
render_mode unshaded;

uniform float seconds;
uniform bool foreground = false;
uniform int style_id = 0;
uniform vec3 edge : source_color;
uniform vec3 light_color : source_color;

const int YUJI = 0;
const int MEGUMI = 1;
const int NOBARA = 2;
const int PANDA = 3;

varying float fade_out;
void vertex() {
	fade_out = COLOR.a;
}

vec2 cell_uv(vec2 p, float frame) {
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	return (cell + clamp(p, vec2(.003), vec2(.997))) / vec2(4.0, 2.0);
}

float halo(float d) {
	return 1.0 / (1.0 + d * d);
}

// From outside in: deep coloured penumbra, saturated paint, then a white-hot cut.
vec3 heat(float value) {
	vec3 base = mix(edge * .43, edge, smoothstep(.0, .30, value));
	base = mix(base, light_color, smoothstep(.28, .74, value));
	return mix(base, vec3(1.0), smoothstep(.78, 1.24, value));
}

// Each accent returns body, highlight and soft spill. The sides advance out of phase.
vec3 accent(float r, float h, float t, float side) {
	float clock = t + side * 1.7;
	float v = h * 5.1 - clock * .477465;
	float u = fract(v);
	float crest = sin(3.141593 * u);
	float along = .58 + .12 * sin(h * 5.3) - .33 * h;
	if (style_id == YUJI) {
		// A broken lightning channel. Change direction at the joints, not at random pixels.
		float zig = abs(fract(h * 6.8 - clock * .63662 + .24 * sin(h * 33.0 + t * 2.0)) - .5);
		float tip = abs(r - along - .32 * zig + .05 * sin(19.0 * h - clock * 3.0));
		float gate = smoothstep(.0, .36, crest) * (.73 + .27 * sin(h * 18.0 - clock * 4.0));
		return vec3(halo(tip * 24.0), 1.0 - smoothstep(.004, .020, tip), halo(tip * 9.0)) * gate;
	}
	if (style_id == MEGUMI) {
		// Curl the black edges of the shadow back into the rising tide.
		float turn = h * 16.0 - clock * 3.0;
		float d = r - along - .14 * sin(turn + .72 * sin(turn)) + h * .09;
		float width = .035 + .054 * (.5 + .5 * cos(turn));
		float curl = abs(d + width * .48);
		float vein = 1.0 - smoothstep(width, width + .018, abs(d));
		return vec3(vein, halo(curl * 75.0) * (.5 + .5 * sin(turn)), halo(d * 8.0));
	}
	if (style_id == NOBARA) {
		// Slender, pointed facets on opposite sides of the hammer hand.
		float y = u - .5;
		float dx = r - along - .13 * sin(clock * 2.0 + floor(v) * 2.094395) - .18 * y;
		float cut = abs(dx) * 14.0 + abs(y) * 2.7;
		float shard = 1.0 - smoothstep(.87, 1.05, cut);
		return vec3(shard, shard * (1.0 - smoothstep(-.015, .014, dx)), halo(cut * .76) * crest);
	}
	// Panda's broad concentric pressure waves lift from the shoulders.
	float y = h * 5.1 - .477465 * t + side * .047;
	float weight = .77 + .23 * sin(17.0 * h - 3.0 * t);
	float dist = abs(fract(y + 2.65 * (r - .43) * (r - .43)) - .5);
	float span = smoothstep(.20, .47, r) * (1.0 - smoothstep(.68, .85, r));
	return vec3(1.0 - smoothstep(.10, .15, dist), halo(dist * 25.0), halo(dist * 6.0)) * span * weight;
}

// Signed distance below the moving tips, continuous across the centreline.
float crown_height(vec2 p, float t) {
	float sway = sin(19.0 * p.y - t * 3.0 + p.x * 6.0);
	float x = p.x + .052 * sway;
	float arch = .77 - .51 * x * x;
	float ripple = sin(24.0 * x + t * 2.0);
	if (style_id == MEGUMI) {
		float curl = sin(17.0 * x - t + .85 * sin(32.0 * p.y - t * 4.0));
		return arch - .064 + .11 * curl + .045 * ripple - p.y;
	}
	if (style_id == PANDA) {
		float wave = abs(fract(3.2 * x + .09 * sway) - .5);
		return arch + .04 * ripple - .48 * wave * wave - p.y;
	}
	if (style_id == NOBARA) {
		float thorn = abs(fract(4.6 * x + .5) - .5);
		return arch + .056 * ripple - .41 * thorn - p.y;
	}
	float bolt = abs(fract(x * 5.5 + p.y * 1.8 + .12 * sway) - .5);
	return arch + .06 * ripple - .33 * bolt - p.y;
}

// p.x spans -1..1. p.y measures height from the soles in atlas-cell units.
vec4 plume(vec2 p, float t, float z, float drift, vec4 ink) {
	float side = sign(p.x);
	float r = abs(p.x);
	float h = p.y;
	float lift = smoothstep(-.045, .095, h);
	float cap = 1.0 - smoothstep(.59, .854, h + z * z * .19);
	float veil = lift * cap;
	float contour = .40 + .25 * sin(h * 4.8) - .17 * h + .052 * drift;
	float channel = abs(z - contour);
	// The two rising currents bend inward and meet above the hair.
	float peak = smoothstep(.43, .66, h);
	float height = crown_height(p, t);
	float lance = smoothstep(-.012, .012, height) * smoothstep(.07,.32,h) * (1.0 - smoothstep(.49,.78,z));
	float cut = halo(height * 45.0) * smoothstep(.15,.38,h) * (1.0 - smoothstep(.40,.755,z));
	float trail = sin(h * 24.0 - t * 4.0 + 4.0 * p.x);
	float flare = halo(channel * 6.0) * (.75 + .25 * trail);
	float inside = (1.0 - smoothstep(.04, .29, z - contour)) * veil;
	float glow = halo((z - .37) * 2.2) * halo((h - .335) * 2.6);
	float tongues = ink.a * (1.0 - smoothstep(.61, .855, h));
	float stroke = max(ink.g * 1.08, ink.a * .24) * cap;
	vec3 detail = accent(r, h, t, side) * veil;
	float jet = smoothstep(.24, .68, ink.a + flare * .32) * veil;
	float value = .16 * inside + .28 * flare * veil + .18 * tongues + .56 * stroke + .085 * jet + .2 * lance + .4 * cut;
	value += peak * (.26 * lance + .62 * cut);
	value += detail.x * .48 + detail.y * .96 + detail.z * .23;
	float alpha = .28 * inside + .44 * glow + tongues * .70 + .26 * jet + .72 * detail.x + .48 * detail.z + .3 * lance + .27 * cut;
	vec3 color = heat(value);
	if (style_id == NOBARA) {
		float thorns = smoothstep(.12, .51, tongues - stroke * 1.7 - detail.x);
		color = mix(color, vec3(.21, .004, .10), .76 * thorns);
		color += vec3(.1, .01, .19) * jet;
	}
	if (style_id == YUJI) color += vec3(.08, .05, .29) * flare;
	if (style_id == PANDA) color = mix(color, heat(.65 + detail.y * .75), detail.x);
	if (style_id == MEGUMI) {
		float shadow = smoothstep(.27, .68, tongues + detail.x * .32 - stroke * 1.5);
		color = mix(color, vec3(.018, .027, .11), shadow * .94);
		color += light_color * detail.y * .8;
	}
	// Pool of light behind the feet.
	float foot = halo(h * 43.0) * (1.0 - smoothstep(.2, .74, r));
	color = mix(color, heat(1.16), foot);
	alpha += foot;
	// Fade before the sprite bounds.
	float falloff = smoothstep(-.115, -.02, h) * (1.0 - smoothstep(.75, .96, r));
	falloff *= 1.0 - smoothstep(.74, .855, h);
	return vec4(color, clamp(alpha, 0.0, 1.0) * falloff);
}

// The near side of a rising spiral crosses the legs and turns behind the arms.
vec2 spiral(vec2 p, float t) {
	float r = abs(p.x);
	float phase = t * 2.0 + p.x * 2.7 + float(style_id) * 1.57;
	float bend = .105 + .31 * r * r + .045 * sin(phase) + .052 * p.x;
	float d = p.y - bend;
	float weight = .5 + .5 * cos(phase - 1.2);
	float width = .003 + weight * .013;
	float crest = 1.0 - smoothstep(width * .27, width, abs(d));
	float trail = halo((d - width) * 43.0);
	float mask = (1.0 - smoothstep(.45, .68, r)) * (.25 + .75 * weight);
	return vec2(crest + .46 * trail, .72 * crest + .38 * trail) * mask;
}

vec4 sweep(vec2 p, float cycle) {
	float t = cycle * 6.2831853;
	float r = abs(p.x);
	float side = sign(p.x);
	float w = 6.0 * p.x - t * 3.0;
	float curl = r * r * r;
	float base = -.032 + .24 * curl + .009 * sin(w);
	if (style_id == YUJI) base += .018 * abs(fract(4.5 * p.x + cycle * 2.0) - .5);
	if (style_id == MEGUMI) base += .018 * sin(w + side * r);
	if (style_id == NOBARA) base += .008 * sin(w * 2.0) - .046 * curl;
	if (style_id == PANDA) base += .055 * curl;
	float d = abs(p.y - base);
	float rise = smoothstep(.26, .69, r);
	float stroke = .003 + rise * (.015 + .012 * sin(w));
	float core = 1.0 - smoothstep(stroke, stroke + .007, d);
	float split = base + .012 + rise * (.108 + .053 * sin(w + side));
	float flash = halo((p.y - split) * 155.0) * rise;
	float taper = 1.0 - smoothstep(.54, .79, r);
	float spill = halo(d * 29.0) + .55 * halo((p.y - split) * 32.0) * rise;
	float brush = smoothstep(base, base + .02, p.y) * (1.0 - smoothstep(split, split + .012, p.y)) * rise;
	float value = .33 * spill + .75 * core + .91 * flash + .44 * brush + .21 * halo(d * 220.0);
	float alpha = clamp(.5 * spill + .8 * core + .8 * flash + .55 * brush, 0.0, 1.0);
	float crest = abs(p.y + .01 - .17 * r * r - .020 * sin(t * 2.0 + p.x * 4.0));
	float arc = halo(crest * 198.0) * (.5 + .5 * cos(w)) * smoothstep(.15,.47,r);
	vec2 ribbon = spiral(p, t);
	float fade = smoothstep(-.12, -.068, p.y) * (1.0 - smoothstep(.32, .37, p.y));
	return vec4(heat(value + arc + ribbon.x), clamp(alpha + arc + ribbon.y, 0.0, 1.0) * taper * fade);
}

void fragment() {
	vec2 uv = UV * vec2(4.0, 2.0);
	vec2 p = vec2(uv.x * 2.0 - 1.0, .877 - uv.y);
	// The 1.5x clock advances 2.025 units per 1.35 s loop. Each style plays two or three passes.
	float cycle = fract(seconds / 2.025);
	if (foreground) {
		COLOR = sweep(p, cycle);
	} else {
		float t = cycle * 6.2831853;
		float h = p.y;
		float side = sign(p.x);
		float r = abs(p.x);
		float w = h * 17.0 - t * 3.0 + side * 1.5;
		float drift = sin(w + p.x * 4.0) + .46 * sin(2.0 * w + t);
		float spread = style_id == PANDA ? .94 : .91;
		if (style_id == NOBARA) spread -= .14 * h;
		if (style_id == MEGUMI) spread -= .045 * drift;
		if (style_id == YUJI) spread += .07 * sin(6.0 * h - .8);
		float z = r / spread;
		vec2 sample_uv = vec2(.5 + p.x * .50 / spread + h * .032 * drift, .877 - h);
		float phase = cycle * 24.0;
		if (style_id == MEGUMI) {
			sample_uv.y = .877 - h * 1.06;
			phase = cycle * 16.0 + 3.0;
		} else if (style_id == NOBARA) {
			sample_uv.x = 1.0 - sample_uv.x;
			sample_uv.y += h * .14;
			phase += 5.0;
		} else if (style_id == PANDA) {
			sample_uv.y -= h * .27;
			phase = cycle * 16.0 + 1.0;
		}
		// Interpolate premultiplied paint so gaps between tongues stay clean.
		float frame = mod(floor(phase), 8.0);
		vec4 a = texture(TEXTURE, cell_uv(sample_uv, frame));
		vec4 b = texture(TEXTURE, cell_uv(sample_uv, mod(frame + 1.0, 8.0)));
		vec4 ink = mix(vec4(a.rgb * a.a, a.a), vec4(b.rgb * b.a, b.a), smoothstep(0.0, 1.0, fract(phase)));
		COLOR = plume(p, t, z, drift, ink);
	}
	COLOR.a *= fade_out;
}
