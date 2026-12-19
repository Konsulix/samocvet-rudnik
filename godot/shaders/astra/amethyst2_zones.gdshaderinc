// Earlier generations, sampled only along a refracted path. The apex
// coordinate includes a sector term so a growth boundary turns a corner
// when it crosses a prism edge, even if the viewer stays still.
vec2 particles(vec3 q, float seed) {
    vec2 uv = vec2(q.x-0.64*q.z,q.y+0.38*q.z);
    return texture(fields,uv*0.41+vec2(seed,0.64*seed)).ba;
}

float level_at(vec3 p, float h) {
    float x = p.y/abs(h);
    return h>0.0 ? x : abs(2.0*x-1.0);
}

float zone_density(vec3 q,float h,float delay,float cloud,float seed) {
    vec3 tr = triplet(q);
    float side = max(high(tr),high(-tr)-delay/K);
    float level = level_at(q,h);
    float stair = level+side*(K/abs(h))*(h<0.0 ? 1.37 : 0.82);
    float sector = high(tr)-high(-tr);
    float edge = 0.46+seed*0.22+0.091*(cloud-0.5);
    float burst = smoothstep(edge-0.047,edge,stair)-0.82*smoothstep(edge+0.09,edge+0.12,stair);
    float violet = smoothstep(0.113+0.10*seed,0.86,level+0.15*side+0.19*(cloud-0.5));
    float layer = 0.19*smoothstep(0.46,0.92,sin(49.0*stair+seed*23.1+cloud)*0.5+0.5);
    return max(0.11,0.095+1.59*violet+0.49*burst+0.65*sector+0.31*(cloud-0.5)+layer);
}

// Intersect the actual earlier, narrower hull, then sample the two sides
// separately. Fissures, snow and amethyst between them have different depths.
vec4 ghost(vec3 p,vec3 d,float reach,float h,float delay,float fraction,
        vec3 extinction,float seed) {
    vec3 offset = vec3(0.105*(seed-0.5),0,0.073*(0.6-seed));
    if (h<0.0) offset.y = abs(h)*0.5*(1.0-fraction);
    vec3 a = p-offset;
    float mid = h*fraction;
    float width = AP*(fraction-0.068);
    float enter = max(0.0,-travel(a,-d,mid,delay*fraction,width));
    float leave = min(reach,travel(a,d,mid,delay*fraction,width));
    float span = leave-enter;
    if (span<=0.0) return vec4(0.0);
    vec3 near = a+d*enter;
    vec3 far = a+d*leave;
    vec2 dust = particles(near*1.41,seed);
    vec2 back = particles(far*1.26,seed-0.17);
    float l = level_at(near,mid);
    float r = level_at(far,mid);
    float crystal = 1.0-smoothstep(0.09,0.276,span);
    float border = smoothstep(0.0,0.061,span);
    vec3 a1 = triplet(near);
    vec3 a2 = triplet(far);
    float rim = abs(mid)-near.y-max(high(a1)*K,-low(a1)*K-delay*fraction);
    float other = abs(mid)-far.y-max(high(a2)*K,-low(a2)*K-delay*fraction);
    float face = 1.0-smoothstep(0.003,0.046+0.041*dust.x,rim);
    float edge = 1.0-smoothstep(0.0,0.077,width-high(abs(a1)));
    float rear = 1.0-smoothstep(0.003,0.054,other);
    float ice = face*(0.13+0.25*dust.x+0.36*edge+0.51*dust.y)+0.11*rear*(0.41+back.x);
    // The sediment collects on the terminal faces. A tangent ray along
    // the vertical side of the older prism must not draw a hairline.
    float settle = 1.0-smoothstep(0.013,0.154,min(rim,other));
    float presence = (0.88*crystal*settle+ice)*border*smoothstep(0.28,0.64,max(l,r));
    vec3 filtered = exp2(-extinction*(0.027+enter)*0.57);
    return vec4(filtered*vec3(0.91,0.996,1.14)*(0.53+0.62*dust.x),clamp(presence,0.0,0.95));
}

// Iron oxides on three intersecting, non-parallel healed fractures.
// The plume's frame follows the specimen, never the camera.
vec4 plumes(vec3 p,vec3 d,float reach,float height,vec3 extinction,float seed) {
    vec3 side = spin_by(vec4(-spin.xyz,spin.w),vec3(0.0,0.18,1.0));
    side = normalize(vec3(side.x+0.012,0.0,side.z));
    vec3 u = cross(UP,side);
    vec3 s = vec3(dot(p,u),p.y-height*0.53,dot(p,side));
    vec3 v = vec3(dot(d,u),d.y,dot(d,side));
    vec3 a = vec3(-0.49,0.083,0.57);
    vec3 b = vec3(0.095,-0.27,0.18);
    vec3 speed = v.z+v.x*a+v.y*b;
    vec3 sign_v = 2.0*step(vec3(0),speed)-1.0;
    vec3 depths = (vec3(-0.28,0.088,0.31)-s.z-s.x*a-s.y*b)*sign_v/max(abs(speed),vec3(0.00001));
    vec3 inside = smoothstep(vec3(0),vec3(0.053),min(depths,reach-depths));
    depths = clamp(depths,vec3(0.0),vec3(reach));
    vec3 along = s.y+depths*v.y;
    vec3 x = vec3(0.31,0.57,0.49)+(s.x+depths*v.x)*vec3(0.78,0.62,0.85);
    x += along*vec3(0.16,-0.05,0.093)*(0.42+seed);
    vec3 y = vec3(0.47,0.62,0.71)-along*max(0.418,1.71/height);
    vec3 edge = min(min(x,y),min(1.0-x,1.0-y));
    inside *= smoothstep(vec3(0.0),vec3(0.071),edge);
    vec3 buds = vec3(texture(iron,vec2(x.x,y.x)).r,texture(iron,vec2(x.y,y.y)).g,
                     texture(iron,vec2(x.z,y.z)).b);
    vec3 valid = inside*smoothstep(vec3(0.08),vec3(0.39),abs(speed));
    vec3 weights = valid*buds*vec3(0.63,1.0,0.46);
    float mask = dot(weights,vec3(1.0));
    float centre = dot(weights,depths)/max(0.0001,mask);
    float grain = particles((p+d*centre)*2.12,seed).x;
    vec3 dust = mix(vec3(0.159,0.012,0.008),vec3(1.174,0.331,0.048),grain);
    vec3 atten = exp2(-extinction*centre*0.88);
    return vec4(dust*atten*(0.49+0.51*buds.r+0.29*buds.g),1.0-exp2(-mask*2.94));
}

// A little veiled fissure crossing a growth face. The same fracture
// appears at different heights through two neighbouring prism facets.
vec3 fissure(vec3 p,vec3 d,float reach,float h,vec3 extinction,float seed,float wear) {
    vec3 n = normalize(vec3(0.64-1.23*seed,0.68,0.65));
    float speed = dot(n,d);
    float t = (dot(vec3(0,h*(0.27+0.29*seed),0)-p,n))/(abs(speed)>0.00001 ? speed : 0.00001);
    float inside = smoothstep(0.0,0.064,min(t,reach-t))*smoothstep(0.071,0.26,abs(speed));
    vec3 q = p+clamp(t,0.0,reach)*d;
    vec2 uv = vec2(q.x-0.412*q.y,q.z+0.63*q.x);
    vec4 sheet = texture(fields,uv*vec2(0.56,0.39)+seed);
    float frost = smoothstep(0.26,0.86,sheet.b+0.42*sheet.a+0.25*wear);
    float bands = smoothstep(0.078,0.38,abs(sheet.r-0.5)+0.4*abs(sheet.g-0.5));
    float patch = 1.0-smoothstep(0.16,0.91,abs(q.x-0.21+0.36*seed)+0.13*sheet.g);
    float dust = 0.069+0.39*sheet.a+0.115*bands;
    return exp2(-extinction*(0.11+max(0.0,t)))*inside*patch*frost*dust*(0.12+wear);
}

// Fraction of the path in the citrine sector. Diffusion softens the front
// without asking for a second transparent surface or a full ray march.
float citrine(vec3 p,vec3 d,float reach,float height,float seed) {
    vec3 n = normalize(vec3(0.75-1.42*seed,1.0,0.27+0.52*seed));
    float a = dot(p-vec3(0,height,0),n);
    float b = a+dot(d,n)*reach;
    float depth = -min(a,b);
    return smoothstep(-0.068,abs(a-b)+0.068,depth);
}
