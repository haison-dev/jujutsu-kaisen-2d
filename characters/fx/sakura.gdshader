shader_type canvas_item;

// Map the dragon and spray to the same stepped palette. Keep the gold eye,
// ivory horns and foam intact, including the canvas item's fade.
void fragment() {
	vec3 c = COLOR.rgb;
	if (c.b > c.r + 0.12 || c.g > c.r + 0.16) {
		float light = dot(c, vec3(0.21, 0.60, 0.19));
		vec3 ink = vec3(0.12, 0.09, 0.24);
		ink = mix(ink, vec3(0.29, 0.20, 0.46), step(0.19, light));
		ink = mix(ink, vec3(0.58, 0.24, 0.55), step(0.33, light));
		ink = mix(ink, vec3(0.91, 0.36, 0.64), step(0.49, light));
		ink = mix(ink, vec3(1.0, 0.66, 0.76), step(0.68, light));
		ink = mix(ink, vec3(1.0, 0.94, 0.86), step(0.86, light));
		COLOR.rgb = ink;
	}
}
