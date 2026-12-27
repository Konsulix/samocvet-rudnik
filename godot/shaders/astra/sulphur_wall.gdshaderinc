uniform sampler2D rock : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed : repeat_disable, filter_linear;
uniform vec3 fresh;
uniform vec2 offset_uv;
uniform float map_width;
uniform vec2 tilt;

vec2 column(vec2 pos) {
    return textureLod(bed,pos/map_width+0.5,0.0).rg;
}
