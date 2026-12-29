shader_type canvas_item;
render_mode unshaded;

// Fade the border inside each 512 px cell, including the blue charge silhouette.
void fragment() {
	vec2 local = fract(UV * vec2(3.0, 2.0));
	float r = length((local - vec2(0.51, 0.5)) * vec2(1.02, 0.94));
	float fire = smoothstep(0.24, 0.89, UV.y < 0.5 ? COLOR.b : COLOR.r);
	COLOR.a *= fire * (1.0 - smoothstep(0.40, 0.49, r));
}
