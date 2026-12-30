// The lattice turns with the body. Map a unit vector to rates along
// the two rhomb edges and the sheared thickness, in model length units.
vec3 rates(vec3 direction) {
    vec3 local = direction * axes;
    vec2 h = (local.xy - local.z * vec2(.31, -.29)) / habit.xy;
    return vec3(h.y+h.x, h.y-h.x, local.z/habit.z);
}

vec3 at_length(vec3 p, vec3 r, float d) {
    vec3 q = p+r*d;
    q.z += habit.w*(bend(p.xy)-bend(q.xy));
    return q;
}

vec3 gradient(vec3 point, vec3 edge) {
    vec2 h = edge.xy - edge.z * habit.w * (.85*point.yx+.46*point.xy);
    vec2 f = vec2(h.x-h.y, h.x+h.y) / habit.xy;
    vec3 g = vec3(f, edge.z/habit.z-dot(f,vec2(.31,-.29)));
    return axes*normalize(g);
}

// First outward intersection with one of the two hyperbolic paraboloids.
// Starting inside the solid selects the increasing root. Use its conjugate
// for shallow curvatures, including the zero-curvature case on a side.
float cap(float a, float b, float h) {
    float disc = b*b + 4.0*a*h;
    if (disc < 0.0) return 20.0;
    float s = sqrt(disc);
    if (b >= 0.0) return 2.0*h / max(.000001, s+b);
    if (a <= 0.0) return 20.0;
    return (s-b)/max(.000001,2.0*a);
}

// First exit from the curved body, including all four corner cleavages.
// The top few hundredths of an individual growth step are left to the
// surface normal. There is no ray marching or viewport copy.
vec4 exit_point(vec3 p, vec3 r) {
    float a = -habit.w*(.85*r.x*r.y+.23*dot(r.xy,r.xy));
    float b = r.z-habit.w*dot(p.xy,.85*r.yx+.46*r.xy);
    float top = cap(a,b,max(.00001,1.0-p.z));
    float bottom = cap(-a,-b,max(.00001,1.0+p.z));
    float reach_v = min(top,bottom);
    vec3 n = vec3(0,0,top<bottom ? 1.0 : -1.0);
    vec4 planes = vec4(p.x,p.y,p.x+p.y,p.y-p.x);
    vec4 slope = vec4(r.x,r.y,r.x+r.y,r.y-r.x);
    vec2 trim = mix(snips.zw,snips.xy,step(vec2(0),slope.zw));
    vec4 reach = (vec4(1,1,2.0-trim) - sign(slope)*planes)/max(abs(slope),vec4(.000001));
    float bound = min(min(reach.x,reach.y),min(reach.z,reach.w));
    if (bound < reach_v) {
        reach_v = bound;
        n = bound == reach.x ? vec3(sign(slope.x),0,0)
          : bound == reach.y ? vec3(0,sign(slope.y),0)
          : bound == reach.z ? vec3(1,1,0)*sign(slope.z)
          : vec3(-1,1,0)*sign(slope.w);
    }
    reach_v = max(.00001,reach_v);
    return vec4(gradient(at_length(p,r,reach_v),n),reach_v);
}

vec3 coating(vec3 p, float seed) {
    return textureLod(silt, .296*(p.xy+vec2(.36,-.14)*p.z)+seed, 1.07).rgb;
}

// A thin buried plane of goethite specks. Intersect the actual
// refracted chord. Looking across an edge changes the apparent depth.
vec3 silt_fault(vec3 p, vec3 r, float travel, float seed, float lod) {
    vec2 tangent = vec2(.41,-.26);
    float z = p.z + habit.w*bend(p.xy);
    float rate = r.z-dot(tangent,r.xy);
    float left = .65*(seed-.5)+dot(tangent,p.xy)-z;
    float d = left*sign(rate)/max(abs(rate),.00001);
    vec2 uv = p.xy + r.xy*d;
    vec4 grain = textureLod(silt, .46*uv + vec2(seed, .47*seed),lod);
    float weight = smoothstep(0.0,.047,min(d,travel-d)/habit.z);
    return vec3(grain.b*weight,clamp(d,0.0,travel),(grain.a-.50196)*2.*weight);
}

// Thin healed plates alternate between a dark oxide seam and a pale
// reflecting lip. The same ray parameter governs depth and attenuation.
vec3 parting(vec3 body, vec3 beer, float layers, vec3 ray, vec3 plane, float etch) {
    vec3 direction = reflect(ray,plane);
    float light = smoothstep(-.43,.88,dot(direction,vec3(-.72,.59,.403)));
    vec3 flash = vec3(.919,.761,.499)*(.133+.83*light*light);
    float weight = (.41+.67*etch)*abs(layers);
    vec3 tone = layers>.0 ? beer*flash : body*.073;
    return mix(body,tone,weight);
}

float central_layer(vec3 p, vec3 r, float radius, float distance_v) {
    vec2 inv = (step(vec2(0),r.xy)*2.-1.)/max(abs(r.xy),vec2(.00001));
    vec2 mid = -p.xy*inv;
    vec2 half_span = abs(inv)*radius;
    vec2 lo = mid-half_span;
    vec2 hi = mid+half_span;
    return max(0.,min(distance_v,min(hi.x,hi.y))-max(.0,max(lo.x,lo.y)));
}

// Trace the rays that leave the back of a saddle against the displaced
// bed and the eight largest siblings. Use their tangent slabs for the
// distant image, with one correction for the bend at the point of entry.
vec4 beyond(vec3 source, vec3 direction, int owner) {
    vec3 p = to_bed*source;
    vec3 d = to_bed*direction;
    float best = 12.;
    vec4 result = vec4(0.);
    if (bed_span>.0 && (p.y<.24 || d.y<-.01)) {
        float t = clamp(p.y/max(-d.y,.0001),0.,2.);
        vec4 wall = textureLod(host,.5+(p.xz+d.xz*t)/bed_span,1.18);
        float floor_v = (wall.r/max(.01,wall.a)-.53)/.63;
        if (p.y < floor_v || d.y<-.01) {
            t = clamp((p.y-floor_v)/max(-d.y,.0001),0.,3.);
            vec3 q = p+t*d;
            wall = textureLod(host,.5+q.xz/bed_span,.44);
            if (wall.a>.29 && t<2.5) {
                best = t;
                vec3 grit = textureLod(ore,q.xz*.79,1.45).rgb;
                vec3 face = mix(crust,fresh,clamp(grit.r*2.7,.0,1.));
                result = vec4(face*(.41+1.67*grit.g)*(1.-.78*wall.g),wall.a);
            }
        }
    }
    for (int i=0;i<8;i++) {
        if (i>=count) break;
        if (i==owner) continue;
        vec3 q = lattice(source,i);
        vec4 m = frames[4*i+3];
        vec3 r = vec3(dot(frames[4*i].xyz,direction),dot(frames[4*i+1].xyz,direction),dot(frames[4*i+2].xyz,direction));
        vec3 inv = (step(vec3(0),r)*2.-1.)/max(abs(r),vec3(.00001));
        vec3 near = -q*inv-abs(inv);
        vec3 far_v = -q*inv+abs(inv);
        float low = max(.0,max(near.x,near.y));
        float high = min(best,min(far_v.x,far_v.y));
        if (low>=high) continue;
        vec2 uv = q.xy+r.xy*clamp(near.z,low,high);
        float rise = m.x*bend(uv)*inv.z;
        low = max(low,near.z+rise);
        high = min(high,far_v.z+rise);
        if (low>=high) continue;
        best = low;
        vec3 face = mix(vec3(.64,.304,.082),vec3(.08,.029,.012),m.w);
        float scatter = .18+.27*abs(uv.x)+.14*uv.y+.31*step(low,near.z+rise);
        result = vec4(face*scatter,smoothstep(.0,.017,high-low));
    }
    return result;
}
