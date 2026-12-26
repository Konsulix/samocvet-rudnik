// The lattice turns with the body. Map a unit vector to rates along
// the two rhomb edges and the sheared thickness, in model length units.
vec3 rates(vec3 direction) {
    vec3 local = direction * axes;
    vec2 h = (local.xy - local.z * vec2(.31, -.29)) / habit.xy;
    return vec3(h.y+h.x, h.y-h.x, local.z/habit.z);
}

vec3 at_length(vec3 p, vec3 r, float d) {
    vec3 q = p+r*d;
    q.z += habit.w*(p.x*p.y-q.x*q.y);
    return q;
}

vec3 gradient(vec3 point, vec3 edge) {
    vec2 h = edge.xy - edge.z * habit.w * point.yx;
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
    float a = -habit.w*r.x*r.y;
    float b = r.z-habit.w*dot(p.xy, r.yx);
    float top = cap(a,b,max(.00001,1.0-p.z));
    float bottom = cap(-a,-b,max(.00001,1.0+p.z));
    float span = min(top,bottom);
    vec3 n = vec3(0,0,top<bottom ? 1.0 : -1.0);
    vec4 planes = vec4(p.x,p.y,p.x+p.y,p.y-p.x);
    vec4 slope = vec4(r.x,r.y,r.x+r.y,r.y-r.x);
    vec2 trim = mix(snips.zw,snips.xy,step(vec2(0),slope.zw));
    vec4 reach = (vec4(1,1,2.0-trim) - sign(slope)*planes)/max(abs(slope),vec4(.000001));
    float bound = min(min(reach.x,reach.y),min(reach.z,reach.w));
    if (bound < span) {
        span = bound;
        n = bound == reach.x ? vec3(sign(slope.x),0,0)
          : bound == reach.y ? vec3(0,sign(slope.y),0)
          : bound == reach.z ? vec3(1,1,0)*sign(slope.z)
          : vec3(-1,1,0)*sign(slope.w);
    }
    span = max(.00001,span);
    return vec4(gradient(at_length(p,r,span),n),span);
}

vec3 coating(vec3 p, float seed) {
    return textureLod(silt, .296*(p.xy+vec2(.36,-.14)*p.z)+seed, 1.07).rgb;
}

// A thin buried plane of goethite specks. Intersect the actual
// refracted chord. Looking across an edge changes the apparent depth.
vec2 silt_fault(vec3 p, vec3 r, float travel, float seed, float lod) {
    vec2 tangent = vec2(.41,-.26);
    float z = p.z + habit.w*p.x*p.y;
    float rate = r.z-dot(tangent,r.xy);
    float left = .65*(seed-.5)+dot(tangent,p.xy)-z;
    float d = left*sign(rate)/max(abs(rate),.00001);
    vec2 uv = p.xy + r.xy*d;
    vec3 grain = textureLod(silt, .46*uv + vec2(seed, .47*seed),lod).rgb;
    float weight = smoothstep(0.0,.047,min(d,travel-d)/habit.z);
    return vec2(grain.b*weight,clamp(d,0.0,travel));
}
