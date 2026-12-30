// Instance axes for the local exit ray of a nodule in a shared surface.
mat3 inlay_axes(vec4 q) {
    vec3 u = 2.0*q.xyz;
    vec3 v = u*q.xyz;
    vec3 w = u*q.w;
    vec3 a = u*q.yzx;
    return mat3(vec3(1.0-v.y-v.z, a.x+w.z, a.z-w.y),
                vec3(a.x-w.z, 1.0-v.x-v.z, a.y+w.x),
                vec3(a.z+w.y, a.y-w.x, 1.0-v.x-v.y));
}
