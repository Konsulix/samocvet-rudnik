varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;

vec3 rotate_by(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

mat3 optical_frame(mat3 m, vec4 orientation) {
    return mat3(normalize(m*rotate_by(orientation,vec3(1,0,0))),
                 normalize(m*rotate_by(orientation,vec3(0,1,0))),
                 normalize(m*rotate_by(orientation,vec3(0,0,1))));
}

const float IOR = 1.544;
const vec3 SILVER = vec3(0.79,0.92,1.0);
float hi(vec3 v) { return max(max(v.x,v.y),v.z); }
float lo(vec3 v) { return min(min(v.x,v.y),v.z); }
float sq(float v) { return v*v; }

// Three projections describe all six side faces. The alternate triplets
// of rhombs meet on oblique ridges, including those below a chipped tip.
vec3 axes(vec3 p) {
    return vec3(p.x,-0.5*p.x+0.8660254*p.z,-0.5*p.x-0.8660254*p.z);
}

vec3 normal_for(vec3 k) {
    return vec3(k.x-0.5*(k.y+k.z),0.0,0.8660254*(k.y-k.z));
}

vec3 minimum_axis(vec3 t) {
    if (t.x<=min(t.y,t.z)) return vec3(1,0,0);
    return t.y<=t.z ? vec3(0,1,0) : vec3(0,0,1);
}

void cap(inout vec4 hit, vec3 slack, vec3 speed, vec3 slopes, float rise) {
    vec3 travel = mix(vec3(1e4),max(vec3(0.0),slack)/max(vec3(0.00001),speed),step(vec3(0.00001),speed));
    float t = lo(travel);
    if (t<hit.w) {
        vec3 n = normal_for(slopes*minimum_axis(travel));
        hit = vec4(n.x,rise,n.z,t);
    }
}

vec4 escape(vec3 p, vec3 d, vec4 r, vec4 crown, vec4 chip, float height) {
    vec3 x = axes(p);
    vec3 u = axes(d);
    vec3 sign_u = sign(u);
    vec3 travel = (r.xyz-x*sign_u)/max(abs(u),vec3(0.00001));
    vec4 hit = vec4(normal_for(sign_u*minimum_axis(travel)),lo(travel));
    vec3 offset = x-axes(vec3(crown.x,0,crown.y));
    cap(hit,height-p.y-offset*crown.z,d.y+u*crown.z,vec3(crown.z),1.0);
    cap(hit,height-p.y+offset*crown.w,d.y-u*crown.w,vec3(-crown.w),1.0);
    cap(hit,p.y-x*r.w,-d.y+u*r.w,vec3(r.w),-1.0);
    cap(hit,p.y+x*r.w,-d.y-u*r.w,vec3(-r.w),-1.0);
    float speed = dot(chip.xyz,d);
    if (speed>0.00001) {
        float t = (chip.w-dot(chip.xyz,p))/speed;
        if (t<hit.w) hit = vec4(chip.xyz,t);
    }
    return vec4(normalize(hit.xyz),max(hit.w,0.0002));
}

// Distance between the two closest planes at the rear surface. A ray
// crossing a real rear ridge sees an abrupt change of reflected direction.
float rim_gap(vec3 p, vec4 r, vec4 crown, vec4 chip, float height) {
    vec3 x = axes(p);
    vec3 a = abs(r.xyz-abs(x));
    vec3 off = x-axes(vec3(crown.x,0,crown.y));
    vec3 b = abs(height-p.y-max(off*crown.z,-off*crown.w))*0.66;
    vec3 c = abs(p.y-abs(x)*r.w)*0.72;
    vec3 s = min(a,min(b,c));
    float gap = max(min(s.x,s.y),min(max(s.x,s.y),s.z));
    float pair = lo(min(max(a,b),max(a,c)));
    float cut = abs(chip.w-dot(chip.xyz,p));
    return min(min(gap,pair),max(cut,lo(s)));
}

// A studio panorama with dark gaps between pale silk, cool edge lights
// and a warmer card. The same lamps light a returning ray and the outside.
vec3 studio(vec3 v) {
    float sky = smoothstep(-0.49,0.91,v.y);
    float left = v.x+0.23*v.z-0.16*v.y;
    float right = v.x-0.43*v.z+0.13*v.y;
    float key = (1.0-smoothstep(0.036,0.15,abs(left+0.66)))*smoothstep(-0.41,0.17,v.y);
    float panel = (1.0-smoothstep(0.018,0.076,abs(right-0.84)))*smoothstep(-0.65,0.33,v.y);
    float gold = (1.0-smoothstep(0.006,0.056,abs(left-0.13)))*smoothstep(-0.93,-0.45,-v.z);
    float high = smoothstep(0.77,0.98,v.y+0.16*v.x);
    float slit = 1.0-smoothstep(0.006,0.032,abs(v.y-0.26+0.16*v.x));
    vec3 light = mix(vec3(0.012,0.016,0.033),vec3(0.31,0.47,0.69),sky*sky);
    light += vec3(0.97,1.0,1.0)*(key*5.1+high*3.1);
    light += vec3(0.52,0.77,1.0)*(panel*6.4+slit*1.54);
    return light+vec3(1.0,0.77,0.49)*(3.66*gold);
}
