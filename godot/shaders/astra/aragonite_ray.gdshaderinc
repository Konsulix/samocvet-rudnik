// Tapered pseudohexagonal envelope in crystal coordinates. Select the
// closest exit from two triplets of sides, the cap, and the basal plane.
const float AP = 0.8660254;
const float IOR = 1.622;
const vec3 AXIS = vec3(0,1,0);

vec3 sections(vec3 p) {
    return vec3(p.x,-0.5*p.x+AP*p.z,-0.5*p.x-AP*p.z);
}

vec3 to_face(vec3 t) {
    return vec3(t.x-0.5*(t.y+t.z),0.0,AP*(t.y-t.z));
}

void triplet(inout vec4 hit, vec3 a, vec3 v, float width, float slope, float vy) {
    vec3 rate = v+slope*vy;
    vec3 opposite = -v+slope*vy;
    vec3 fore = mix(vec3(2000.0),max(vec3(0),width-a)/max(rate,vec3(0.00001)),step(0.00001,rate));
    vec3 back = mix(vec3(2000.0),max(vec3(0),width+a)/max(opposite,vec3(0.00001)),step(0.00001,opposite));
    vec3 t = min(fore,back);
    float best = lo(t);
    if (best>=hit.w) return;
    vec3 pick = t.x<=min(t.y,t.z) ? vec3(1,0,0) : (t.y<=t.z ? vec3(0,1,0) : vec3(0,0,1));
    hit = vec4(to_face(pick*(step(fore,back)*2.0-1.0))+slope*AXIS,best);
}

vec4 boundary(vec3 p, vec3 d, float height, float tip, float crown) {
    bool fractured = tip<0.0;
    tip = abs(tip);
    // Real chipped edges and tilted caps can protrude past the fitted
    // envelope. Move the query just inside before solving for the exit.
    // The true entry point still locates the inclusions and the lamp.
    vec3 split = vec3(-0.46,1.0,0.29);
    float cap = fractured ? height-dot(p,split-AXIS) : height;
    float y = clamp(p.y,0.009,cap-0.009);
    float depth = height-y;
    float slope = AP*(1.0-tip)/height;
    float width = AP*tip+slope*depth;
    float bevel = min(0.47*abs(crown),0.28);
    float cut = bevel/max(0.01,abs(crown));
    float rim = width-bevel+cut*(cap-y);
    vec4 h = vec4(0,d.y>0.0 ? 1.0 : -1.0,0,(d.y>0.0 ? depth : y)/max(0.00001,abs(d.y)));
    if (fractured) {
        h=vec4(-AXIS,y/max(0.00001,-d.y));
        float rate = dot(d,split);
        float t = (cap-y)/max(0.00001,rate);
        if (rate>0.0 && t<h.w) h=vec4(split,t);
    }
    vec3 a = sections(p);
    a *= min(1.0,max(0.018,min(width,rim)-0.011)/max(0.0001,hi(abs(a))));
    vec3 v = sections(d);
    triplet(h,a,v,width,slope,d.y);
    if (!fractured) triplet(h,a,v,rim,slope+cut,d.y);
    if (crown<0.0) triplet(h,a,v,width-bevel+cut*y,slope-cut,d.y);
    return vec4(normalize(h.xyz),max(h.w,0.001));
}


// Penumbra of finite pillars, in specimen space. A wall lying off the
// refracted path can still occlude the key light. Ignore the host itself.
vec2 shelter(vec3 pos, vec3 sun, vec3 normal, int self, int limit) {
    float gap = 1.0;
    float key = 1.0;
    for (int j=0; j<min(n_cores,limit); j++) {
        if (j==self) continue;
        vec4 c = cores[j];
        vec4 stem = poles[j];
#ifdef AR_MOLT
        stem.w = max(c.w,stem.w*exposure(births[j],pearl_front));
#endif
        vec3 delta = pos-c.xyz;
        float z = dot(delta,stem.xyz);
        float start = 0.51*c.w;
        float end = stem.w-0.42*c.w;
        vec3 near_v = delta-stem.xyz*clamp(z,start,end);
        float r = max(0.0001,length(near_v));
        float angle = clamp(0.88-0.55*dot(normal,near_v)/r,0.38,1.0);
        gap = min(gap,1.0-angle*(1.0-smoothstep(0.82,1.89,r/c.w)));
        float along = dot(sun,stem.xyz);
        float cast = (z-along*dot(delta,sun))/max(0.0001,1.0-along*along);
        vec3 q = stem.xyz*clamp(cast,start,end)-delta;
        float depth = dot(q,sun)/c.w;
        float dist = length(q/c.w-sun*depth);
        float size = max(0.0,depth)*0.45;
        float mask = 1.0-smoothstep(0.64-0.46*size,1.18+size,dist);
        mask *= smoothstep(-0.2,0.78,depth)/(1.0+0.016*depth*depth);
        key = min(key,1.0-mask);
        if (gap<0.015 && key<0.024) break;
    }
    return vec2(gap,key);
}

float crossing(vec3 eye, vec3 ray, float reach) {
    vec3 p = bed_axes*eye/bed_dims;
    vec3 d = bed_axes*ray/bed_dims;
    if (d.y>=-0.0001 || p.y+reach*d.y>0.41 || p.y< -1.43) return 100.0;
    float t = clamp(-p.y/d.y,0.0,reach);
    float v = textureLod(map_y,0.5+(p.xz+t*d.xz)/3.2,0.0).r;
    t = clamp(((v-0.71)/0.38-p.y)/d.y,0.0,reach);
    v = textureLod(map_y,0.5+(p.xz+t*d.xz)/3.2,0.0).r;
    if (v<=0.01) return 100.0;
    return max(0.001,((v-0.71)/0.38-p.y)/d.y);
}

vec3 behind_foot(vec3 pos) {
    vec3 q = bed_axes*pos;
    vec3 layer = textureLod(chips_map,q.xz*0.52+bed_offset,2.38).rgb;
    return patina*(0.091+1.36*layer.r);
}

// Other large prisms along the emergent ray. Meet their finite outer
// cylinders, including the end plates. No separate transparent draws.
vec4 beyond(vec3 eye, vec3 ray, int self) {
    float nearest = 6.0;
    vec4 result = vec4(0.0);
    if (bed_dims.y>0.0) {
        float t = crossing(eye,ray,nearest);
        if (t<nearest) {
            nearest = t;
            result = vec4(behind_foot(eye+ray*t),1.0);
        }
    }
    for (int j=0; j<min(n_cores,9); j++) {
        if (j==self) continue;
        vec4 base = cores[j];
        vec4 stem = poles[j];
#ifdef AR_MOLT
        stem.w *= exposure(births[j],pearl_front);
#endif
        vec3 delta = eye-base.xyz;
        float pos = dot(delta,stem.xyz);
        float speed = dot(ray,stem.xyz);
        vec3 q = delta-pos*stem.xyz;
        vec3 v = ray-speed*stem.xyz;
        float aa = max(0.00001,dot(v,v));
        float bb = dot(v,q);
        float cc = dot(q,q)-0.84*base.w*base.w;
        float det = bb*bb-aa*cc;
        if (det<=0.0) continue;
        float inv = (speed<0.0 ? -1.0 : 1.0)/max(abs(speed),0.00001);
        float mid = (0.5*stem.w-pos)*inv;
        float span = 0.5*stem.w*abs(inv);
        float chord = sqrt(det);
        float t = max(0.0,max((-bb-chord)/aa,mid-span));
        float far_t = min((-bb+chord)/aa,mid+span);
        if (t>=min(nearest,far_t)) continue;
        nearest = t;
        float height = clamp((pos+t*speed)/stem.w,0.0,1.0);
        float edge = dot(ray,normalize(q+t*v+vec3(0.0001)));
        float facet = floor(3.0*abs(edge))*0.16;
        vec3 light = exp2(-dye*(1.5-1.16*height));
        vec3 tint = mix(light,pearl,0.13+0.43*height);
        result = vec4(tint*(0.073+0.31*height+facet),smoothstep(0.001,0.060,far_t-t));
        if (nearest<=0.0) break;
    }
    return result;
}
