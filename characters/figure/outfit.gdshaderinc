// Project the same embroidery seen in the inventory onto each skin, before the joint bends.
uniform sampler2D garment : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 seam; // Zero when bare. Chest centre and spine length or the two arm lengths.
varying vec3 garment_uv;
varying vec3 garment_tint;

vec3 cut_cloth(vec2 q, float bend) {
	if (hand.x == 0.0) {
		vec2 right = vec2(-axis_a.y, axis_a.x);
		float x = seam.x + dot(q, right) * 0.50 / seam.y;
		float y = 0.78 - dot(q, axis_a) * 0.56 / seam.y;
		return vec3(clamp(x, 0.285, 0.67), clamp(y, 0.25, 0.835), 1.0);
	}
	// Map the shoulder and cuff to the two ends of the sleeve. Leave hands and tools clear.
	vec2 along_arm = vec2(dot(q, axis_a), dot(q, axis_b));
	float reach = mix(along_arm.x / seam.x, along_arm.y / seam.y, bend);
	vec2 axis = mix(axis_a, axis_b, bend);
	float across = dot(q, vec2(-axis.y, axis.x)) / seam.x;
	float sleeve = 1.0 - smoothstep(0.78, 0.94, reach);
	sleeve *= 1.0 - smoothstep(0.48, 0.69, abs(across));
	float y = clamp(0.48 + 0.14 * reach, 0.355, 0.625);
	float x = clamp(0.214 - (y - 0.4) * 0.13 + across * 0.105, 0.163, 0.236);
	return vec3(x, y, sleeve);
}

vec3 stitch(vec3 base, vec3 source, vec4 fabric) {
	// Respect the painted shadows and outer ink, and retain the actor's combat tint.
	float light = dot(source, vec3(0.25, 0.56, 0.19));
	float shade = 0.57 + 0.48 * smoothstep(0.055, 0.30, light);
	float weight = garment_uv.z * fabric.a * smoothstep(0.03, 0.098, light);
	// The red hood and brown tool belt share the torso in some source views.
	float accessory = source.r - max(source.g, source.b) * 1.24;
	weight *= 1.0 - smoothstep(0.015, 0.10, accessory);
	return mix(base, fabric.rgb * shade * garment_tint, weight);
}
