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
    float depth = height-p.y;
    float slope = AP*(1.0-tip)/height;
    float width = AP*tip+slope*depth;
    vec4 h = vec4(0,sign(d.y),0,(d.y>0.0 ? depth : p.y)/max(0.00001,abs(d.y)));
    vec3 a = sections(p);
    vec3 v = sections(d);
    triplet(h,a,v,width,slope,d.y);
    float bevel = min(0.47*crown,0.28);
    float cut = bevel/max(0.01,crown);
    triplet(h,a,v,width-bevel+cut*depth,slope+cut,d.y);
    return vec4(normalize(h.xyz),max(h.w,0.001));
}

// Other large prisms along the emergent ray. Meet their finite outer
// cylinders, including the end plates. No separate transparent draws.
vec4 beyond(vec3 eye, vec3 ray, int self) {
    float nearest = 6.0;
    vec4 result = vec4(0.0);
    for (int j=0; j<min(n_cores,12); j++) {
        if (j==self) continue;
        vec4 base = cores[j];
        vec4 stem = poles[j];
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
    }
    return result;
}
