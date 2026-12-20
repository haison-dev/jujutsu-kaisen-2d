shader_type canvas_item;

void fragment() {
	vec2 grid = vec2(768.0, 432.0);
	vec2 sample_uv = (floor(UV * grid) + 0.5) / grid;
	vec3 c = texture(TEXTURE, sample_uv).rgb;
	COLOR = vec4(round(c * 31.0) / 31.0, 1.0);
}
