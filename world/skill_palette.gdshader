shader_type canvas_item;
// The HUD tags skill portraits with a second UV range. All other draws pass through.
varying float skill;
void vertex() {
	skill = step(1.5, UV.x);
	UV.x -= 2.0 * skill;
}
void fragment() {
	if (skill > 0.5) {
		float value = max(COLOR.r, max(COLOR.g, COLOR.b));
		vec3 red = mix(vec3(0.032,0.008,0.024),vec3(0.98,0.022,0.084),smoothstep(0.1,0.78,value));
		COLOR.rgb = mix(red,vec3(1.0,0.58,0.48),smoothstep(0.78,1.0,value));
	}
}
