shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float luminance = dot(art.rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(art.rgb, vec3(luminance), 0.56) * 0.58, art.a);
}
