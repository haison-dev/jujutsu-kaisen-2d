shader_type canvas_item;
// Bends one painted piece around a joint on the GPU. All positions are pixels of the source picture.
uniform vec2 at;                 // Where the joint sits in the character.
uniform vec2 joint;
uniform vec2 axis_a = vec2(0.0, 1.0);
uniform vec2 axis_b = vec2(0.0, 1.0);
uniform vec2 along = vec2(0.0, 1.0);
uniform vec2 blend = vec2(-1.0, 1.0);
uniform vec2 stretch = vec2(1.0); // Bone length before and after the joint.
uniform float girth = 1.0;       // Width of the cloth.
uniform float size = 1.0;
uniform vec2 turn;               // Rotation before the joint, and what is added after it.
uniform vec2 end;                // Centre of the cuff, where the fist turns.
uniform vec2 hand_axis = vec2(0.0, 1.0);
uniform vec2 cuff;
uniform float cut = 8.0;
uniform vec3 palm;               // Middle and radius of the fist, so that no sleeve follows the wrist.
uniform vec2 hand;               // Fist size (0 for no fist) and wrist rotation.
uniform float grip = 0.0;        // Split a held prop and hand (+1) from a replacement sleeve (-1).
varying float grip_alpha;
uniform vec2 ball;
uniform vec2 toe_axis;
uniform float toe;
uniform vec2 root;               // Hip in the picture and in the pose. The cloth above it stays with the pelvis.
uniform vec2 root_at;
uniform vec2 root_blend;         // Off while both are 0.
uniform vec4 sway_line;          // From xy to zw the piece follows sway more and more.
uniform vec2 sway;
#include "res://characters/figure/outfit.gdshaderinc"

vec2 spin(vec2 v, float a) { float s = sin(a); float c = cos(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }

void vertex() {
	grip_alpha = 1.0;
	vec2 p = VERTEX;
	p = ball + spin(p - ball, -toe * smoothstep(-34.0, 34.0, dot(p - ball, toe_axis)));
	vec2 v = p - joint;
	float w = smoothstep(blend.x, blend.y, dot(v, along));
	if (seam.y > 0.0) {
		garment_uv = cut_cloth(v, w);
		garment_tint = COLOR.rgb;
	}
	// Turning by a blended angle keeps the width of the limb through the bend.
	v = v * girth + mix(axis_a * dot(v, axis_a) * (stretch.x - girth), axis_b * dot(v, axis_b) * (stretch.y - girth), w);
	if (hand.x > 0.0) {
		vec2 wrist = (end - joint) * stretch.y;
		float held = smoothstep(-cut, cut, dot(p - cuff, hand_axis)) * (1.0 - smoothstep(palm.z, palm.z + 8.0, distance(p, palm.xy)));
		if (abs(grip) > 0.5) grip_alpha = grip > 0.0 ? held : 1.0 - held;
		v = mix(v, wrist + spin(p - end, hand.y) * hand.x, held);
		w = mix(w, 1.0, held); // The whole fist turns with the forearm.
	}
	v = spin(v * size, turn.x + turn.y * w);
	vec2 line = sway_line.zw - sway_line.xy;
	v += at;
	if (root_blend.y > root_blend.x) {
		vec2 r = p - root;
		float below = dot(r, axis_a);
		float h = smoothstep(root_blend.x, root_blend.y, below);
		r = r * girth + axis_a * below * (stretch.x - girth);
		v = mix(root_at + spin(r * size, turn.x * h), v, smoothstep(0.5, 1.0, h));
	}
	VERTEX = v + sway * smoothstep(0.0, 1.0, dot(VERTEX - sway_line.xy, line) / max(dot(line, line), 1.0));
}

void fragment() {
	if (abs(grip) > 0.5) COLOR.a *= smoothstep(0.43, 0.57, grip_alpha);
	if (seam.y > 0.0 && COLOR.a > 0.0) {
		vec4 fabric = texture(garment, garment_uv.xy);
		COLOR.rgb = stitch(COLOR.rgb, texture(TEXTURE, UV).rgb, fabric);
	}
}
