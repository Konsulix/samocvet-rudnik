// A 60^3 volume of surface normals, reconstructed in local space.
// Never depends on a screen copy, the scene tree or the camera's depth pass.
uniform sampler3D field : filter_linear, repeat_disable;
uniform vec4 voxel;
const float HEM_STEP = 1.0 / 60.0;

float occupancy(vec3 pos) {
    return textureLod(field, pos, 0.0).a;
}

float contacts(vec3 p, vec3 n, vec3 key) {
    vec3 q = p*voxel.w+voxel.xyz;
    vec3 start = q+1.68*HEM_STEP*n;
    float close = 0.54*occupancy(start)+0.32*occupancy(start+1.2*HEM_STEP*n);
    vec3 axis = normalize(cross(n, abs(n.y)>0.88 ? vec3(1.,0.,0.) : vec3(0.,1.,0.)));
    vec3 side = 1.91*HEM_STEP*axis;
    vec3 up = cross(n,side);
    float surround = occupancy(start+side)+occupancy(start-side)
                   + occupancy(start+up)+occupancy(start-up);
    vec3 ray = key*HEM_STEP;
    float shade = occupancy(start+ray*1.6)+occupancy(start+ray*3.1)+occupancy(start+ray*5.2);
    return exp2(-2.3*close-0.42*surround-0.51*shade);
}
