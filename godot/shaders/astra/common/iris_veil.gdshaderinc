// A feather of healed fracture on an inclined, finite plane. Intersect
// before evaluating its field: two faces show two displaced slices.
// Host-local Y runs from zero to height. Pass the first refracted segment.
vec4 iris_veil(sampler2D clouds, sampler2D scratches, float height, vec3 tint, float strength,
               vec3 p, vec3 d, float reach, vec3 across, float seed, bool iris, float lod) {
    float slope = (seed-0.5)*1.74;
    if (iris) slope += seed>0.5 ? 0.39 : -0.39;
    vec3 u = normalize(across+vec3(0,slope,0));
    vec3 v = normalize(vec3(0,1,0)-u*u.y+cross(across,vec3(0,1,0))*(0.17+seed*0.42));
    vec3 n = cross(u,v);
    vec3 origin = p-vec3(0,height*(iris ? 0.53 : 0.31+seed*0.25),0);
    float den = dot(d,n);
    float t = (0.32*seed-0.16-dot(origin,n))/(den+(den<0.0 ? -0.0001 : 0.0001));
    float mask = smoothstep(0.0,0.075,min(t,reach-t))*smoothstep(0.04,0.31,abs(den));
    vec3 q = origin+d*clamp(t,0.0,reach);
    vec2 uv = vec2(dot(q,u),dot(q,v));
    vec3 frost = textureLod(clouds,uv*vec2(0.22,0.29)+seed,lod).rgb;
    float lacy = textureLod(scratches,uv*vec2(0.17,0.42)-seed,lod+0.87).b;
    uv.y += 0.31*uv.x*uv.x+0.21*(frost.r-0.5)+0.048*(frost.g-0.5);
    float width = iris ? 0.46+0.22*seed : 0.39;
    float radius = length(vec2(uv.x*(iris ? 0.76 : 0.93),uv.y/width));
    float torn = radius+0.38*(frost.g-0.5)+0.19*(lacy-0.5);
    mask *= 1.0-smoothstep(0.63,1.13,torn);
    float lip = 1.0-smoothstep(0.001,0.039,abs(torn-0.81));
    float split = 1.0-smoothstep(0.001,0.025,abs(uv.y+0.22*width-0.045*frost.g));
    float detail = 0.16*lip+0.38*split+1.07*lacy+0.32*frost.b;
    vec3 col = tint*(0.011+detail*0.48);
    if (iris) {
        float fringe = 0.66*uv.x+0.74*uv.y-0.49*radius+0.13*frost.r+0.067*frost.g;
        float fringe_hue = fringe*(0.55+0.48*abs(den))+seed*1.19+0.63*abs(den);
        vec3 fire = 0.5+0.49*cos(6.283185*(fringe_hue+vec3(0.02,0.695,0.36)));
        float gaps = smoothstep(0.24,0.82,0.60*frost.r+0.40*frost.g+0.36*lacy);
        col += strength*fire*fire*(0.13+0.54*gaps)*(1.02-0.32*radius);
        mask *= min(0.93,0.29+0.79*gaps+0.35*detail);
    } else {
        mask *= min(1.0,0.16+1.55*detail);
    }
    return vec4(col,mask);
}
