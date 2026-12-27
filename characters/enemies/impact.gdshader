shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float phase;
uniform float power;
void fragment() {
	vec2 delta = UV * 2.0 - 1.0;
	float d = length(delta);
	float front = 0.08 + 0.82 * (1.0 - pow(1.0 - phase, 2.0));
	float offset = (d-front)*11.0;
	float envelope = exp(-offset*offset) * (1.0-phase);
	vec2 dir = delta / max(0.001, d);
	vec2 uv = SCREEN_UV - dir * SCREEN_PIXEL_SIZE * power * envelope;
	vec3 col = texture(scene, uv).rgb;
	col += vec3(0.105, 0.115, 0.13) * envelope;
	col *= 1.0 - 0.36 * (1.0-smoothstep(0.0,0.88,d)) * (1.0-phase);
	COLOR = vec4(col, 1.0);
}
