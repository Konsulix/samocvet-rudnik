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
    // Shear the old oxide deposit along the bedding. These offsets are
    // tied to the specimen, so its reflection follows the same branches.
    uv.x += uv.y*(1.0-uv.y)*(seed_shift.x-0.5)*0.54;
    uv.y += (uv.x-0.5)*(seed_shift.y-0.5)*0.36;
    if (seed_shift.y<0.5) uv.x = 1.0-uv.x;
    float edge = min(min(uv.x,uv.y),1.0-max(uv.x,uv.y));
    if (edge<=0.0) return vec4(0.0);
    float grain = textureLod(oxide,uv,lod+0.53).b;
    float stain = textureLod(oxide,uv,lod+2.01).b;
    float attenuation = smoothstep(0.0,0.043,min(t,reach-t))*smoothstep(0.0,0.015,edge);
    vec3 manganese = mix(vec3(0.17,0.048,0.021),vec3(0.022,0.003,0.009),smoothstep(0.08,0.57,grain));
    vec3 silk = textureLod(mist,at.xy*0.35+0.29,lod).rgb;
    float veil = (0.03+0.14*silk.g)*min(t,1.3);
    vec3 fluid = mix(manganese*exp2(-filter_v*t),vec3(0.41,0.064,0.107),veil);
    float branch = smoothstep(0.081,0.67,grain+0.46*stain);
    return vec4(fluid,attenuation*(0.913*branch+0.08*stain));
}

// Exact near and far event for each band. A ray travelling almost
// parallel to a layer sees a much longer, milkier path inside it.
vec2 interval(float u,float rate,float limit,float lo_layer,float hi_layer) {
    float q = abs(rate)<0.00001 ? 0.00001 : rate;
    vec2 ends_v = (vec2(lo_layer,hi_layer)-u)/q;
    return clamp(vec2(min(ends_v.x,ends_v.y),max(ends_v.x,ends_v.y)),0.0,limit);
}

vec4 snow(vec3 p,vec3 d,float reach,float inv_height,vec3 filter_v,float fleck,float shift) {
    float r = d.y*inv_height;
    float near = clamp((0.39+shift-p.y*inv_height)*sign(r)/max(0.0001,abs(r)),0.0,reach);
    vec3 zone = p+d*near;
    vec3 swirls = textureLod(mist,zone.xz*0.25+shift,1.36).rgb;
    float q = p.y*inv_height+0.026*(fleck-0.44)+0.048*(swirls.r-0.46);
    vec2 a = interval(q,r,reach,0.341+shift,0.399+shift+0.019*swirls.g);
    vec2 b = interval(q,r,reach,0.521+shift,0.539+shift);
    vec2 c = interval(q,r,reach,0.276+shift,0.285+shift);
    vec3 dist = vec3(a.y-a.x,b.y-b.x,c.y-c.x);
    float span = dot(dist,vec3(1.0,1.65,1.39));
    float surface = min(a.y>a.x ? a.x : reach,min(b.y>b.x ? b.x : reach,c.y>c.x ? c.x : reach));
    vec3 color = mix(vec3(0.92,0.82,0.77),vec3(1.0,0.52,0.49),0.47*fleck);
    vec3 transmission = exp2(-filter_v*surface);
    float milk = 1.0-exp2(-span*(5.2+5.76*swirls.g));
    return vec4(color*(0.38+0.21*fleck)*transmission,milk*(0.69+0.32*swirls.r));
}
