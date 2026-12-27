shader_type canvas_item;
render_mode unshaded;

// Use the luminous silhouette inside the lower-right cell of the skill sheet.
void fragment() {
	vec2 local = UV * vec2(3.0, 2.0) - vec2(2.0, 1.0);
	float r = length((local - vec2(0.51, 0.5)) * vec2(1.02, 0.94));
	float fire = smoothstep(0.24, 0.89, COLOR.r);
	COLOR.a *= fire * (1.0 - smoothstep(0.40, 0.49, r));
}
