shader_type canvas_item;

// Apply the displacement after skinning to preserve the pose of the strike.
uniform vec2 shift;
void vertex() {
	VERTEX += shift;
}
