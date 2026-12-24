shader_type canvas_item;
render_mode unshaded;

// Coordinates are in the source atlas. The collar sits in front of the neck.
uniform vec2 chin = vec2(0.0);
uniform vec2 waist = vec2(0.0);
uniform float boot_line = 10000.0;
uniform float unit = 1.0;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec3 c = COLOR.rgb;
	// Tuck the rear jacket corner into the hip silhouette on the torso atlas.
	if (waist.y > 0.0 && p.y > waist.y - 68.0) {
		float edge = waist.x - 96.0 + clamp((p.y - waist.y + 23.0) * 0.16, 0.0, 10.0);
		if (p.x < edge) {
			discard;
		}
		if (p.x < edge + 12.0) {
			COLOR.rgb = vec3(0.027, 0.024, 0.035);
		}
	}
	bool fabric = c.r > 1.72 * c.g && c.r > 1.6 * c.b;
	if (chin.y > 0.0) {
		vec2 d = (p - chin) / unit;
		float seam = clamp(d.x * 0.65 + 3.0, -27.0, 3.0);
		if (d.y < seam && !(fabric && d.y > -32.0 && d.x < 0.0)) {
			discard;
		}
	}
	if (fabric) {
		vec3 shade = p.y >= boot_line ? vec3(1.0, 0.70, 0.35) : vec3(0.31, 0.32, 0.52);
		COLOR.rgb = shade * c.r;
	}
}
