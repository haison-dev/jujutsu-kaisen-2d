shader_type canvas_item;
uniform bool school = true;
void fragment(){
	vec3 c = texture(TEXTURE, UV).rgb;
	float light = dot(c,vec3(0.299,0.587,0.114));
	vec3 base = mix(vec3(light),c,0.61)*0.87+vec3(0.075,0.083,0.094);
	if(school) base = mix(vec3(light),c,0.82)*0.94+vec3(0.03);
	COLOR = vec4(base,1.0);
}
