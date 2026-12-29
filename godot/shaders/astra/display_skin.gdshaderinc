#include "res://shaders/astra/display.gdshaderinc"
uniform mat4 from_world;
uniform vec3 centre;
uniform vec3 crown;
uniform float span = 1.0;
instance uniform float host = 0.0;
varying vec3 site;
varying vec3 face;

void vertex() {
	mat4 to_stone = from_world*MODEL_MATRIX;
	site = (to_stone*vec4(VERTEX,1.0)).xyz;
	face = mat3(from_world)*MODEL_NORMAL_MATRIX*NORMAL;
	VERTEX += NORMAL*(span*0.0007/max(0.001,length(to_stone[0].xyz)));
}
