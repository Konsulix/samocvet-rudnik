// Analytic quartz hull, in units of prism radius, matching amethyst2_point.gd.
// The even, 120 degree triplet and its negative span all six prism faces.
const float AP = 0.866025403784439;
const float K = 1.275;
const float IOR = 1.544;
const vec3 UP = vec3(0,1,0);

vec3 spin_by(vec4 q, vec3 v) {
    return v + 2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

float low(vec3 t) { return min(t.x,min(t.y,t.z)); }
float high(vec3 t) { return max(t.x,max(t.y,t.z)); }
vec3 triplet(vec3 p) {
    return vec3(p.x,-0.5*p.x+AP*p.z,-0.5*p.x-AP*p.z);
}

vec3 axis(vec3 weights) {
    return weights.x > max(weights.y,weights.z) ? vec3(1,0,0) :
           vec3(-0.5,0,weights.y>weights.z ? AP : -AP);
}

vec3 receding(vec3 offset, vec3 speed) {
    return mix(vec3(200.0),offset/max(speed,vec3(0.000001)),step(vec3(0.000001),speed));
}

// Works on either side of the hull. The entry is -travel(p,-d,...).
// h<0 denotes the doubly terminated habit, with reversed lower rhombs.
float travel(vec3 p, vec3 d, float h, float delay, float apothem) {
    vec3 a = triplet(p);
    vec3 b = triplet(d);
    vec3 reach = (apothem-sign(b)*a)/max(vec3(0.000001),abs(b));
    vec3 u = K*a;
    vec3 v = K*b;
    float cap = abs(h)-p.y;
    reach = min(reach,receding(cap-u,d.y+v));
    reach = min(reach,receding(cap+delay+u,d.y-v));
    if (h<0.0) {
        reach = min(reach,receding(p.y+u,-d.y-v));
        reach = min(reach,receding(p.y+delay-u,-d.y+v));
    } else if (d.y< -0.000001) {
        reach.x = min(reach.x,-p.y/d.y);
    }
    return low(reach);
}

vec3 face_normal(vec3 p, float h, float delay) {
    vec3 a = triplet(p);
    float i = high(a);
    float j = high(-a);
    float pos = K*i;
    float neg = K*j;
    float cap = abs(h)-p.y-max(pos,neg-delay);
    float foot = h<0.0 ? p.y-max(neg,pos-delay) : p.y;
    float edge = AP-max(i,j);
    if (cap<min(foot,edge)) {
        return normalize(UP+K*(pos>neg-delay ? axis(a) : -axis(-a)));
    }
    if (foot<edge) {
        if (h>0.0) return -UP;
        return normalize(-UP+K*(neg>pos-delay ? -axis(-a) : axis(a)));
    }
    return i>j ? axis(a) : -axis(-a);
}

void clip_chip(vec3 p, vec3 d, vec4 cut, inout float depth, inout vec3 n) {
    float f = dot(d,cut.xyz);
    if (f>0.00001) {
        float t = (cut.w-dot(p,cut.xyz))/f;
        if (t<depth) {
            n = cut.xyz;
            depth = t;
        }
    }
}

vec4 escape(vec3 p, vec3 d, float h, float delay, int index) {
    float depth = travel(p,d,h,delay,AP);
    vec3 n = face_normal(p+depth*d,h,delay);
    if (index>=0) {
        float count = shapes[index].w;
        int offset = index*5;
        if (count>0.0) clip_chip(p,d,chips[offset],depth,n);
        if (count>1.0) clip_chip(p,d,chips[offset+1],depth,n);
        if (count>2.0) clip_chip(p,d,chips[offset+2],depth,n);
        if (count>3.0) clip_chip(p,d,chips[offset+3],depth,n);
        if (count>4.0) clip_chip(p,d,chips[offset+4],depth,n);
    }
    return vec4(n,max(0.0,depth));
}

#include "res://shaders/astra/amethyst2_arc.gdshaderinc"

// Exit the elliptical void, then refine the intersected radius with
// the measured depth of the radial profile. No fixed marching step.
float arc_wall(vec3 p, vec3 d, float limit) {
    vec2 a = p.xy/ellipse;
    vec2 b = d.xy/ellipse;
    float aa = dot(a,a);
    float bb = dot(b,b);
    float ab = dot(a,b);
    if (bb<0.0000001 || aa>1.91) return 20.0;
    float disc = ab*ab-bb*(aa-0.9604);
    float t = clamp((sqrt(max(0.0,disc))-ab)/bb,0.0,limit);
    vec3 loc = unroll_arc(p+t*d);
    float h = textureLod(profile,0.5+loc.xz/bed_extent,0.0).r;
    if (h<0.04) return 20.0;
    float radius = 1.94-h*1.328125;
    disc = ab*ab-bb*(aa-radius*radius);
    if (disc<0.0) return 20.0;
    t = max(0.0,(sqrt(disc)-ab)/bb);
    if (t>limit) return 20.0;
    vec3 hit = unroll_arc(p+t*d);
    float next = textureLod(profile,0.5+hit.xz/bed_extent,0.0).r;
    if (next<0.04) return 20.0;
    return t;
}

// The bed is rasterised once on the worker. Resolve the tilted top and
// refine the intercept with its sampled height. Empty texels denote air.
float ground(vec3 p, vec3 d, float limit) {
    if (free_crystal) return 20.0;
    if (mouth<0.0) return arc_wall(p,d,limit);
    vec3 q = slab*p;
    vec3 v = slab*d;
    if (v.y> -0.00005 || q.y+v.y*limit>0.19) return 20.0;
    vec2 uv = 0.5+q.xz/bed_extent;
    vec2 stride = v.xz/bed_extent;
    float base = mouth>0.0 ? -0.39 : 0.0;
    float t = clamp((base-q.y)/v.y,0.0,limit);
    float h = textureLod(profile,uv+t*stride,0.0).r;
    t = clamp((h*1.328125-1.0-q.y)/v.y,0.0,limit);
    float next = textureLod(profile,uv+t*stride,0.0).r;
    if (next<0.05) return 20.0;
    return max(0.0,(next*1.328125-1.0-q.y)/v.y);
}

vec3 ground_colour(vec3 p) {
    vec3 q = mouth<0.0 ? unroll_arc(p) : slab*p;
    float ao = textureLod(profile,0.5+q.xz/bed_extent,0.0).g;
    float mineral = textureLod(stone,q.xz*0.68+phase,1.14).g;
    vec3 tone = kind==0 ? vec3(1.42,1.36,1.23) :
                (kind==1 ? vec3(0.42,0.46,0.49) : vec3(1.18,0.72,0.44));
    if (mouth!=0.0) tone = vec3(0.24,0.12,0.49);
    return vec3(0.009,0.007,0.014)+tone*min(0.62,1.42*mineral)*(1.0-0.65*ao);
}

// Trace a transmitted ray against the largest neighbours. The sphere
// rejects distant candidates before the more expensive plane tests.
vec4 behind(vec3 p, vec3 d, int owner, vec3 dye) {
    float distance = ground(p,d,4.0);
    vec4 result = distance<4.0 ? vec4(ground_colour(p+d*distance),1.0) : vec4(0.0);
    for (int i=0; i<12; ++i) {
        if (i>=total) break;
        if (i==owner) continue;
        vec4 c = anchors[i];
        vec4 shape = shapes[i];
        float height = abs(shape.x);
        vec3 a = spin_by(frames[i],p-c.xyz)/c.w;
        vec3 b = spin_by(frames[i],d);
        vec3 middle = a-UP*height*0.5;
        vec3 close = middle+b*clamp(-dot(middle,b),0.0,distance/c.w);
        if (dot(close,close)>1.0+0.25*height*height) continue;
        float start = max(0.0,-travel(a,-b,shape.x,shape.y,AP));
        if (start*c.w>=distance) continue;
        float stop = travel(a,b,shape.x,shape.y,AP);
        if (stop<=start) continue;
        if (shape.w>0.0) {
            vec4 e = chips[i*5];
            vec4 f = chips[i*5+1];
            vec4 g = chips[i*5+2];
            mat3 normals = mat3(e.xyz,f.xyz,g.xyz);
            vec3 delta = vec3(e.w,f.w,g.w)-a*normals;
            vec3 speed = b*normals;
            start = max(start,-low(receding(delta,-speed)));
            stop = min(stop,low(receding(delta,speed)));
            if (shape.w>3.0) {
                vec4 j = chips[i*5+3];
                vec4 k = chips[i*5+4];
                mat3 extra = mat3(j.xyz,k.xyz,vec3(0.0));
                delta = vec3(j.w,k.w,0.0)-a*extra;
                speed = b*extra;
                start = max(start,-low(receding(delta,-speed)));
                stop = min(stop,low(receding(delta,speed)));
            }
            if (stop<=start || start*c.w>=distance) continue;
        }
        distance = start*c.w;
        vec3 n = face_normal(a+stop*b,shape.x,shape.y);
        float factor = 0.46+0.63*max(0.0,dot(n,b))+0.29*n.y;
        float level = (a.y+0.5*(stop+start)*b.y)/height;
        if (shape.x<0.0) level = abs(2.0*level-1.0);
        float saturation = smoothstep(0.04,0.86,level);
        float optical = (stop-start)*(0.26+0.89*saturation)*(0.84+0.51*shape.z);
        vec3 clear = exp2(-dye*optical);
        vec3 cloud = mix(vec3(0.15,0.13,0.16),vec3(0.013,0.003,0.024),saturation);
        result = vec4((cloud + clear*(0.024+0.30*factor*factor))*(0.43+0.48*level),1.0);
    }
    return result;
}
