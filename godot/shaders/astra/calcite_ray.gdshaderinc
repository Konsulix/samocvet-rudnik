// Front surface to the first exit, including the two accidental cuts.
void limit_triplet(vec3 p, vec3 d, mat3 m, inout vec4 hit) {
    vec3 rate = d*m;
    vec3 span = (1.0-sign(rate)*(p*m))/max(abs(rate),vec3(0.00001));
    float t = least(span);
    if (t<hit.w) {
        vec3 n = span.x<=t ? m[0]*sign(rate.x) : (span.y<=t ? m[1]*sign(rate.y) : m[2]*sign(rate.z));
        hit = vec4(n,t);
    }
}

void limit_chip(vec3 p, vec3 d, vec4 cut, inout vec4 hit) {
    float q = dot(d,cut.xyz);
    float t = (cut.w-dot(p,cut.xyz))/max(0.00001,q);
    if (q>0.0 && t<hit.w) hit = vec4(cut.xyz,t);
}

vec4 escape(vec3 p,vec3 d,int i,mat3 a,mat3 b,mat3 c) {
    vec4 hit = vec4(d,12.0);
    limit_triplet(p,d,a,hit);
    limit_triplet(p,d,b,hit);
    limit_triplet(p,d,c,hit);
    limit_chip(p,d,chips[4*i],hit);
    limit_chip(p,d,chips[4*i+1],hit);
    limit_chip(p,d,chips[4*i+2],hit);
    limit_chip(p,d,chips[4*i+3],hit);
    return vec4(normalize(hit.xyz),max(0.0001,hit.w));
}

vec2 slab(vec3 p, vec3 d, mat3 m, float r) {
    vec3 inv = reciprocal(d*m);
    vec3 mid = -(p*m)*inv;
    vec3 span = abs(inv)*r;
    return vec2(greatest(mid-span),least(mid+span));
}

vec2 overlap(vec2 a,vec2 b) { return vec2(max(a.x,b.x),min(a.y,b.y)); }

vec2 layers(vec3 p,vec3 d,mat3 a,mat3 b,mat3 c,float r) {
    return overlap(overlap(slab(p,d,a,r),slab(p,d,b,r)),slab(p,d,c,r));
}

vec2 trim(vec2 span,vec3 p,vec3 d,vec4 cut) {
    float q = dot(d,cut.xyz);
    float h = cut.w-dot(p,cut.xyz);
    if (q>0.00001) span.y = min(span.y,h/q);
    else if (q< -0.00001) span.x = max(span.x,h/q);
    else if (h<0.0) span = vec2(1.0,0.0);
    return span;
}

// Wave vectors are in units of the wave number in air. Preserve their
// tangential component at either interface. Energy travels along M k,
// perpendicular to k.M.k=1. In the extraordinary mode the wave normal
// and energy velocity differ, even at normal incidence on a cleavage.
vec3 entering(vec3 incident, vec3 n, vec3 metric) {
    vec3 s = incident-dot(incident,n)*n;
    float a = dot(n*metric,n);
    float b = dot(n*metric,s);
    float c = dot(s*metric,s)-1.0;
    return s-n*((b+sqrt(max(0.0,b*b-a*c)))/a);
}

vec3 reflected_wave(vec3 k,vec3 n,vec3 metric) {
    return k-n*(2.0*dot(n*metric,k)/dot(n*metric,n));
}

vec3 into_air(vec3 k,vec3 n,out float tir) {
    vec3 s = k-dot(k,n)*n;
    float v = dot(s,s);
    tir = smoothstep(0.977,1.023,v);
    return normalize(s+n*sqrt(max(0.000001,1.0-v)));
}

// Distance in specimen units, contact and tip tone. Estimate on the
// bedding plane, refine on the bare rock, then include the young teeth.
// Take the colour from the very same texel as the final height.
vec3 rock_hit(vec3 p,vec3 ray,float bound,bool outside) {
    const vec3 miss = vec3(8.0,0.0,0.0);
    if (floating) return miss;
    vec3 n = vec3(-shelf.z,1,shelf.w);
    float descent = -dot(ray,n);
    float h = dot(p,n);
    if (descent<=0.0001 || h-bound*descent>vug_height+0.18) return miss;
    vec2 uv = 0.5+p.xz/shelf.xy;
    vec2 step_uv = ray.xz/shelf.xy;
    float t = clamp(h/descent,0.0,bound);
    float cover = textureLod(bed_profile,uv+step_uv*t,0.0).r;
    float y = (cover*255.0-106.0)/84.0;
    float amount = dot(vec3(n.x,0,n.z),p+ray*t);
    float next = clamp((h-y-amount)/descent,0.0,bound);
    vec4 profile = textureLod(bed_profile,uv+step_uv*next,0.0);
    cover = outside ? profile.b : profile.r;
    if (cover<0.03) return miss;
    y = (cover*255.0-106.0)/84.0;
    float hit = next+(p.y+ray.y*next-y)/descent;
    return hit< -0.052 ? miss : vec3(max(hit,0.0001),profile.ga);
}

vec3 underfoot(vec3 p,vec2 coat) {
    vec3 grain = textureLod(stone,p.xz*0.56+phase,1.38).rgb;
    float silt = textureLod(stone,p.xz*0.94-vec2(phase),1.01).g;
    vec3 rock = host_colour(p,grain,silt,1.0,0.51)*(0.31+1.51*silt);
    vec3 tint = mix(vec3(0.75,0.72,0.67),mix(rim_tint,water,0.59),0.69);
    vec3 druse = tint*(0.037+0.335*coat.y*coat.y);
    return mix(rock*(1.0-0.59*coat.x),druse,smoothstep(0.054,0.36,coat.y));
}

// The local relief of the companion is visible through either mode,
// including at the back of a turning stone. Choose the most nearly
// perpendicular stack and composite the four thin slabs in ray order.
vec4 ore_hit(vec3 p,vec3 d,float distance,vec4 behind) {
    if (ore_kind==0) return behind;
    vec3 origin = (p-ore_low)/ore_span;
    vec3 ray = d/ore_span;
    vec3 r = reciprocal(ray);
    vec3 a = -origin*r;
    vec3 b = (vec3(1)-origin)*r;
    float start = max(0.0,greatest(min(a,b)));
    float stop = min(distance,least(max(a,b)));
    if (start>=stop) return behind;
    float row = 0.0;
    vec3 speed = abs(ray);
    if (speed.x>max(speed.y,speed.z)) {
        origin = origin.yzx;
        ray = ray.yzx;
        row = 1.0;
    } else if (speed.y>speed.z) {
        origin = origin.zxy;
        ray = ray.zxy;
        row = 2.0;
    }
    vec2 sample_v = vec2(0);
    for (int j=0; j<4; j++) {
        float layer = ray.z>0.0 ? float(j) : float(3-j);
        float t = ((layer+0.5)*0.25-origin.z)/ray.z;
        float here = clamp(t,start,stop);
        float weight = 1.0-smoothstep(0.01,0.115,abs(t-here)*abs(ray.z));
        if (weight<=0.0) continue;
        vec2 uv = (origin.xy+ray.xy*here+vec2(layer,row))*vec2(0.25,0.333333333);
        vec2 hit = textureLod(ore_bands,uv,0.0).rg;
        sample_v += hit*(1.0-sample_v.y)*weight;
    }
    float light = sample_v.x/max(0.01,sample_v.y);
    vec3 shade = ore_kind==2 ? vec3(0.086,0.018,0.009) : vec3(0.003,0.008,0.053);
    vec3 full = ore_kind==2 ? vec3(0.69,0.243,0.069) : vec3(0.029,0.172,0.78);
    vec3 color = mix(shade,full,light*light);
    float alpha = mix(behind.a,1.0,sample_v.y);
    return vec4(mix(behind.rgb,color,sample_v.y/max(alpha,0.001)),alpha);
}

// A transmitted ray can see the other crystals and the rock. Use a
// bounding ball before clipping against the exact opposite plane sets.
// No screen or depth buffer, and no recursion through another crystal.
vec4 scene_ray(vec3 p,vec3 d,int owner) {
    vec3 bed = rock_hit(p,d,6.0,true);
    float nearest = min(6.0,bed.x);
    int found = -1;
    vec3 x = vec3(0);
    vec3 y = vec3(0);
    for (int i=0; i<10; i++) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 ctr = cores[i];
        vec3 dp = p-ctr.xyz;
        vec3 close = dp+d*clamp(-dot(dp,d),0.0,nearest);
        float r = axes[3*i].w;
        if (dot(close,close)>r*r) continue;
        vec3 v = unspin(spins[i],dp)/ctr.w;
        vec3 f = unspin(spins[i],d)/ctr.w;
        vec2 span = slab(v,f,primary(i),1.0);
        span.x = max(0.0,span.x);
        if (span.y<=span.x || span.x>=nearest) continue;
        span = overlap(span,slab(v,f,triplet(axes[3*i+1].xyz),1.0));
        span = overlap(span,slab(v,f,triplet(axes[3*i+2].xyz),1.0));
        span = trim(span,v,f,chips[4*i]);
        span = trim(span,v,f,chips[4*i+1]);
        span = trim(span,v,f,chips[4*i+2]);
        span = trim(span,v,f,chips[4*i+3]);
        if (span.y>span.x && span.x<nearest) {
            nearest = span.x;
            found = i;
            x = v+f*span.x;
            y = v+f*span.y;
        }
    }
    vec4 behind = vec4(0);
    if (found>=0) {
        vec3 mid = (x+y)*0.5;
        float deep = length(x-y);
        float interior = box_distance(mid,found)+1.0;
        vec3 c = mix(water,rim_tint,smoothstep(0.45,0.78,interior));
        vec4 rot = spins[found];
        vec3 facet = studio_normal(rotate_by(vec4(-rot.xyz,rot.w),normalize(y+0.00001)));
        float light = clamp(0.49+dot(facet,vec3(-0.41,0.27,-0.23)),0.03,1.0);
        float edge = 1.0-smoothstep(0.0,0.081,abs(interior-0.69));
        vec3 color = c*(0.064+0.39*light*light)+0.085*edge*(0.43+rim_tint);
        behind = vec4(color,0.95*smoothstep(0.0,0.12,deep));
    } else if (nearest<6.0) {
        behind = vec4(underfoot(p+d*nearest,bed.yz),1.0);
    }
    return ore_hit(p,d,nearest,behind);
}
