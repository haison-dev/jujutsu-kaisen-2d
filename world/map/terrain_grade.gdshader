shader_type canvas_item;

// Compress vivid water and foliage while retaining the painting's light and shade.
// Only the terrain uses this material. Paths, pins and text keep their HUD colors.
void fragment() {
	vec3 paint = COLOR.rgb;
	float high = max(paint.r, max(paint.g, paint.b));
	float chroma = high - min(paint.r, min(paint.g, paint.b));
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	float saturation = chroma / max(high, 0.0001);
	float weight = light / max(light + 1.22 * chroma * saturation, 0.0001);
	COLOR.rgb = mix(vec3(light), paint, weight);
}
