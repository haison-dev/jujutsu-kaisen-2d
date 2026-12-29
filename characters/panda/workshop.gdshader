shader_type canvas_item;
render_mode unshaded;

uniform float age = 0.0;
uniform float opening = 0.0;
uniform float pulse = 1.0;
uniform float strength = 1.0;
uniform vec3 color : source_color;

void fragment() {
	vec2 point = (UV - .5) * 2.12;
	float radius = length(point);
	float wave = smoothstep(0.0, 0.36, opening);
	float edge = 1.0 - smoothstep(.90 * wave, 1.01 * wave + .003, radius);

	// Light filtered through a paper shade onto the workshop's wooden floor.
	vec2 board = mat2(vec2(.91, .41), vec2(-.41, .91)) * point;
	float row = floor(board.y * 11.0);
	float grain = .5 + .5 * sin(164.0 * board.y + sin(13.0 * board.x) + row * 7.6);
	float plank = .5 + .5 * cos(row * 5.3 + floor(board.x * 1.8 + row * .277));
	float lamp = .6 + .4 * sin(age * 4.65 + 1.3 * board.y);
	vec3 floor_color = mix(vec3(.14, .075, .12), vec3(.59, .365, .21), .2 * grain + .36 * plank + .22 * lamp);
	float ring = 1.0 - smoothstep(.002, .045, abs(radius - .82));
	float arc = cos(18.0 * atan(point.y, point.x) - 3.0 * age);
	float rush = 1.0 - smoothstep(.01, .12, abs(radius - smoothstep(0.0, .46, pulse)));
	float flash = (1.0 - smoothstep(.0, .57, pulse)) * strength;
	float beam = (.37 + .32 * arc) * ring + flash * (.29 + rush * .75);
	vec3 lit = mix(floor_color, color, clamp(beam, 0.0, .94));
	COLOR = vec4(lit, edge * COLOR.a * (.44 + .18 * ring + .11 * flash));
}
