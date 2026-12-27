// All records are intersected inside the ray. Dates of deposition stay
// fixed in the lattice as the crystal turns and the path length changes.
uniform int record_kind;
uniform sampler2D oxide : repeat_disable, filter_linear_mipmap;
uniform mat3 plume_plane;
uniform vec3 inclusion_center;
uniform vec2 oxide_span;

vec4 black_oxide(vec3 p, vec3 d, float reach, vec3 filter_v, float lod) {
    vec3 n = plume_plane[2];
    float q = dot(d,n);
    float t = dot(inclusion_center-p,n)*sign(q)/max(0.00001,abs(q));
    if (t<=0.0 || t>=reach) return vec4(0.0);
    vec3 at = (p+d*t-inclusion_center)*plume_plane;
    vec2 uv = at.xy/oxide_span+0.5;
    float edge = min(min(uv.x,uv.y),1.0-max(uv.x,uv.y));
    if (edge<=0.0) return vec4(0.0);
    float grain = textureLod(oxide,uv,lod+0.29).b;
    float stain = textureLod(oxide,uv,lod+1.79).b;
    float attenuation = smoothstep(0.0,0.043,min(t,reach-t))*smoothstep(0.0,0.015,edge);
    vec3 manganese = mix(vec3(0.067,0.028,0.011),vec3(0.004,0.002,0.003),smoothstep(0.05,0.49,grain));
    return vec4(manganese*exp2(-filter_v*t),attenuation*smoothstep(0.043,0.58,grain+0.53*stain));
}

// Exact near and far event for each band. A ray travelling almost
// parallel to a layer sees a much longer, milkier path inside it.
vec2 interval(float u,float rate,float limit,float lo_layer,float hi_layer) {
    float q = abs(rate)<0.00001 ? 0.00001 : rate;
    vec2 ends_v = (vec2(lo_layer,hi_layer)-u)/q;
    return clamp(vec2(min(ends_v.x,ends_v.y),max(ends_v.x,ends_v.y)),0.0,limit);
}

vec4 snow(vec3 p,vec3 d,float reach,float inv_height,vec3 filter_v,float fleck,float shift) {
    float q = p.y*inv_height+0.018*(fleck-0.44);
    float r = d.y*inv_height;
    vec2 a = interval(q,r,reach,0.311+shift,0.414+shift+0.037*fleck);
    vec2 b = interval(q,r,reach,0.527+shift,0.546+shift);
    vec2 c = interval(q,r,reach,0.239+shift,0.251+shift);
    vec3 dist = vec3(a.y-a.x,b.y-b.x,c.y-c.x);
    float span = dot(dist,vec3(1.0,2.1,1.79));
    float surface = min(a.y>a.x ? a.x : reach,min(b.y>b.x ? b.x : reach,c.y>c.x ? c.x : reach));
    vec3 color = mix(vec3(0.92,0.82,0.77),vec3(1.0,0.52,0.49),0.47*fleck);
    vec3 transmission = exp2(-filter_v*surface);
    return vec4(color*(0.46+0.29*fleck)*transmission,1.0-exp2(-span*16.0));
}
