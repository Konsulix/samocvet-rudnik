// The buried end of each bundle is a short tapered shaft. Find the
// nearest approach of the refracted chord to the eight axes at most,
// then resolve the fibres only in the densest shaft.
uniform int bundle_count;
uniform vec4 germs[16];
uniform vec4 bundles[16];

vec4 joint(vec3 p,vec3 d,float limit,int base,float lod) {
    float best = 1.0;
    int which = -1;
    vec3 section = vec3(0);
    float t = 0.0;
    float along = 0.0;
    for (int i=0;i<8;i++) {
        if (i>=bundle_count) break;
        vec4 g = germs[base+i];
        vec4 axis = bundles[base+i];
        vec3 a = p-g.xyz;
        float b = dot(d,axis.xyz);
        float ray = dot(a,d);
        float s = dot(a,axis.xyz);
        float f = clamp((b*s-ray)/max(0.00001,1.0-b*b),0.0,limit);
        float u = clamp(s+b*f,0.0,axis.w);
        f = clamp(u*b-ray,0.0,limit);
        vec3 r = a+f*d-u*axis.xyz;
        float radius = g.w*(0.15+1.12*smoothstep(0.0,0.81,u/axis.w));
        float distance_sq = dot(r,r)/(radius*radius);
        if (distance_sq<best) {
            best=distance_sq;
            which=base+i;
            section=r/radius;
            t=f;
            along=u/axis.w;
        }
    }
    if (which<0) return vec4(0);
    vec3 axis = bundles[which].xyz;
    vec3 x = normalize(cross(axis,abs(axis.z)>0.88 ? vec3(1,0,0) : vec3(0,0,1)));
    vec2 uv = vec2(dot(section,x)+0.29*dot(section,cross(x,axis)),along);
    vec4 ply = textureLod(tissue,uv*vec2(0.14,0.32)+lot.r,lod);
    vec3 n = frame*axis;
    float band = dot(normalize(frame*(-d)+vec3(-0.57,0.68,0.46)),n);
    float glint = exp2(-95.0*band*band)*ply.r;
    float grain = 0.09+0.38*ply.r+0.23*ply.g+0.49*glint;
    vec3 light = mix(PEARL,vec3(1.0,0.95,0.86),ply.g)*grain;
    light *= exp2(-dye*(0.36+t*0.52));
    float density = (1.0-smoothstep(0.23,1.0,best))*smoothstep(0.04,0.39,along);
    return vec4(light,density*(0.49+0.41*ply.r));
}
