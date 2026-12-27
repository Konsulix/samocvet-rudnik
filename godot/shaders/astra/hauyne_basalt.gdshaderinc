// Both passes look up the same material in the rock's local coordinates.
uniform sampler2D boulder : filter_linear, repeat_disable;
uniform float grid_edge;
uniform mat3 to_bed;
uniform vec3 stone_size;
uniform vec4 etch_offset;
uniform int matrix_id;
uniform sampler2D basalt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D scarp : source_color, repeat_enable, filter_linear_mipmap;

vec3 scan3(sampler2D source, vec3 point, vec3 w) {
    return texture(source,point.yz).rgb*w.x
        + texture(source,point.zx).rgb*w.y
        + texture(source,point.xy).rgb*w.z;
}

vec3 stone_color(vec3 grit, vec3 slab, float rind, float weather, float height) {
    float ash = dot(grit,vec3(0.33,0.52,0.15));
    float crack = dot(slab,vec3(0.36,0.52,0.12));
    float iron = grit.r-grit.b;
    vec3 clear = vec3(0.49,0.46,0.415);
    vec3 skin = vec3(0.30,0.228,0.162);
    vec3 rusty = vec3(0.435,0.247,0.122);
    if (matrix_id==1) {
        clear = vec3(0.093,0.105,0.128);
        skin = vec3(0.054,0.046,0.040);
        rusty = vec3(0.198,0.108,0.053);
    } else if (matrix_id==2) {
        clear = vec3(0.305,0.198,0.149);
        skin = vec3(0.127,0.071,0.054);
        rusty = vec3(0.39,0.134,0.047);
    }
    float patina = smoothstep(0.18,0.90,rind+(0.26-crack)*0.63+iron*0.52);
    float rust = smoothstep(0.26,0.64,iron+0.27*weather+0.12*slab.r);
    vec3 base = mix(mix(clear,skin,patina),rusty,rust*0.78);
    float grit_value = 0.43+3.86*ash;
    float slab_value = 0.26+3.92*crack;
    float line = abs(height+0.093+crack*0.046+0.013*(iron+ash));
    float hair = (1.0-smoothstep(0.001,0.013,line))*smoothstep(0.1,0.47,ash+0.35*crack);
    base += vec3(0.15,0.116,0.091)*hair;
    float gain = matrix_id==1 ? 0.72 : 0.51;
    return base*gain*mix(1.0,grit_value,0.55+patina*0.43)*slab_value;
}
