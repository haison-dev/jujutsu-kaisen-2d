shader_type canvas_item;
render_mode unshaded;

uniform float seconds;

vec2 cell_uv(vec2 p, float frame) {
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	return (cell + p) / vec2(4.0, 2.0);
}

void fragment() {
	// The sprite displays cell zero. Keep the waterline fixed while the tips curl.
	vec2 p = UV * vec2(4.0, 2.0);
	float height = max(0.0, 0.877 - p.y);
	float wave = height * 12.0 - seconds * 7.0;
	p.x += 0.028 * height * sin(wave + 4.0 * p.x);
	p.x = clamp(p.x, 0.002, 0.998);
	float phase = mod(seconds * 12.0, 8.0);
	float frame = floor(phase);
	vec4 a = texture(TEXTURE, cell_uv(p, frame));
	vec4 b = texture(TEXTURE, cell_uv(p, mod(frame + 1.0, 8.0)));
	a.rgb *= a.a;
	b.rgb *= b.a;
	// Blend premultiplied paint so transparent edges don't flash between cels.
	vec4 ink = mix(a, b, smoothstep(0.0, 1.0, fract(phase)));
	ink.rgb *= 1.1 + 0.22 * sin(wave * 1.8 + p.x * 6.0);
	vec2 center = (p - vec2(0.5, 0.51)) * 2.0;
	float glow = max(0.0, 1.0 - dot(center, center)) * (0.34 + 0.08 * sin(seconds * 5.4));
	float light = (1.0 - ink.a) * glow;
	float alpha = ink.a + light;
	vec3 rgb = (ink.rgb + vec3(0.01, 0.97, 0.81) * light) / max(alpha, 0.001);
	COLOR = vec4(rgb, alpha * COLOR.a);
}
