shader_type canvas_item;

uniform vec2 map_size;
uniform vec4 floor_light = vec4(0.0);
uniform bool school;
uniform bool bamboo;
uniform sampler2D canopy : filter_linear, repeat_disable;
varying vec2 ground;

void vertex() {
	// The school backdrop is stitched from several mirrored texture regions.
	ground = VERTEX / map_size;
}

void fragment() {
	vec3 art = COLOR.rgb;
	float value = dot(art, vec3(0.299, 0.587, 0.114));
	vec2 edge = abs(ground * 2.0 - 1.0);
	float border = smoothstep(0.6, 1.3, length(edge));
	float floor_band = smoothstep(0.17, 0.34, ground.y) * (1.0 - smoothstep(0.73, 0.90, ground.y));
	float saturation = 0.93 - floor_band * (bamboo ? 0.35 : 0.14);
	vec3 base = mix(vec3(value), art, saturation);
	if (school || bamboo) {
		// Soft tree shade at the sides leaves the combat lane evenly lit.
		float leaves = texture(canopy, ground).r;
		float shade = smoothstep(0.37, 0.63, leaves) * smoothstep(0.35, 1.0, edge.x);
		float sun = 1.0 - smoothstep(0.06, 0.56, abs(ground.x + ground.y * 0.42 - 0.61));
		vec3 tint = vec3(1.0, 0.975, 0.91) * sun + vec3(0.73, 0.81, 0.96) * (1.0 - sun);
		base *= mix(vec3(1.0), tint - shade * vec3(0.19, 0.14, 0.08), floor_band);
		if (bamboo) base *= vec3(0.88, 0.93, 0.94);
	} else {
		// Preserve the colored windows, lamps and wet reflections in darker areas.
		base += (1.0 - value) * vec3(0.025, 0.036, 0.059);
		base += smoothstep(0.58, 0.96, value) * vec3(0.07, 0.055, 0.032);
		// A neon sign can have a low luminance but one very bright channel.
		float shadow = 1.0 - smoothstep(0.16, 0.76, max(art.r, max(art.g, art.b)));
		vec3 fill = floor_light.rgb * mix(0.31, 1.0, floor_band);
		base += shadow * (fill + (vec3(value) - art) * floor_light.w);
	}
	COLOR.rgb = base * (1.0 - border * 0.15);
}
