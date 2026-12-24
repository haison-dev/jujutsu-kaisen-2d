shader_type canvas_item;

// Reuse the same keyed poses. Preserve the ink, eyes, forehead seal and mouth.
void fragment() {
	vec4 pixel = COLOR;
	if (TEXTURE_PIXEL_SIZE.x < 0.001 && pixel.b >= pixel.r && pixel.b > 0.06) {
		float value = smoothstep(0.055, 0.39, pixel.g);
		vec3 fur = mix(vec3(0.42, 0.48, 0.62), vec3(1.0, 0.995, 0.97), value);
		pixel.rgb = mix(pixel.rgb, fur, smoothstep(0.05, 0.14, pixel.g));
	}
	COLOR = pixel;
}
