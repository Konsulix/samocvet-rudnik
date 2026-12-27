// The crystal has four independent shoulder cuts. Work in its own
// orthogonal frame throughout the optical path, in actual mesh units.
vec3 spin_by(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

vec4 undo(vec4 q) { return vec4(-q.xyz,q.w); }
float small3(vec3 a) { return min(a.x,min(a.y,a.z)); }
float big3(vec3 a) { return max(a.x,max(a.y,a.z)); }
float small4(vec4 a) { return min(min(a.x,a.y),min(a.z,a.w)); }

vec4 first4(vec4 v) {
    return min(v.x,v.y) < min(v.z,v.w)
        ? (v.x < v.y ? vec4(1,0,0,0) : vec4(0,1,0,0))
        : (v.z < v.w ? vec4(0,0,1,0) : vec4(0,0,0,1));
}

const vec4 REST_X = vec4(1,-1,0,0);
const vec4 REST_Y = vec4(0,0,1,-1);
const vec4 CAP_X = vec4(1,-1,-1,1);
const vec4 CAP_Y = vec4(1,1,-1,-1);

vec4 arrive(vec4 gap, vec4 rate) {
    return mix(vec4(500.0),max(gap,vec4(0.0))/max(rate,vec4(0.00001)),step(vec4(0.00001),rate));
}

// Intersect four outward planes, then the upper and lower row of
// truncations. Both signs of z matter near the critical angle.
vec4 sides(vec3 p, vec3 d, vec4 nx, vec4 ny, vec4 w) {
    vec4 gap = w-nx*p.x-ny*p.y;
    vec4 v = nx*d.x+ny*d.y;
    float slope = profile.w;
    vec4 base = arrive(gap,v);
    vec4 front = arrive(gap+(profile.z-p.z)*slope,v+d.z*slope);
    vec4 back = arrive(gap+(profile.z+p.z)*slope,v-d.z*slope);
    vec4 all_t = min(base,min(front,back));
    vec4 mask = first4(all_t);
    float h = dot(all_t,mask);
    float z = h < dot(base,mask) ? (dot(front,mask)<dot(back,mask) ? slope : -slope) : 0.0;
    return vec4(normalize(vec3(dot(nx,mask),dot(ny,mask),z)),h);
}

void bevel_hit(vec3 p, vec3 d, vec4 plane, inout vec4 hit) {
    float speed = dot(plane.xyz,d);
    if (speed>0.00002) {
        float t = (plane.w-dot(plane.xyz,p))/speed;
        if (t<hit.w) hit = vec4(plane.xyz,t);
    }
}

vec4 leave(vec3 p, vec3 d) {
    vec4 cap = sides(p,d,CAP_X*profile.x,CAP_Y*profile.y,cuts);
    vec4 side = sides(p,d,REST_X,REST_Y,radii.xxyy);
    vec4 result = cap.w<side.w ? cap : side;
    float reach = (radii.z-sign(d.z)*p.z)/max(0.00001,abs(d.z));
    if (reach<result.w) result = vec4(0,0,sign(d.z),reach);
    if (scar0.w<10.0) {
        bevel_hit(p,d,scar0,result);
        bevel_hit(p,d,scar1,result);
        bevel_hit(p,d,scar2,result);
    }
    result.w = max(result.w,0.00001);
    return result;
}

// At a crease the medium is continuous. Only the coordinate shear
// changes. Carry the original ray across that boundary without bending
// it a second time until it actually meets the outside of the plate.
vec3 fold_frame(float y, float dy, vec4 bend) {
    float x = (y-bend.x)/bend.y;
    float t = x+sign(dy)*0.00002;
    float grad = 2.0*bend.z/(0.65*bend.y);
    float h = bend.z;
    float slope = 0.0;
    float a = -100.0;
    float b = 100.0;
    if (t<0.175) {
        b = 0.175;
    } else if (t<0.825) {
        a = 0.175; b = 0.825;
        slope = -grad;
        h += (x-a)*bend.y*slope;
    } else if (t<1.175) {
        a = 0.825; b = 1.175;
        h = -h;
    } else if (t<1.825) {
        a = 1.175; b = 1.825;
        slope = grad;
        h = (x-a)*bend.y*slope-h;
    } else if (t<2.64) {
        a = 1.825; b = 2.64;
    } else {
        a = 2.64;
        slope = bend.w;
        h += (x-a)*bend.y*slope;
    }
    float remain = (dy<0.0 ? x-a : b-x)*bend.y/max(abs(dy),0.000001);
    return vec3(h,slope,remain);
}

vec4 exit_table(vec3 p, vec3 d, vec4 bend) {
    if (bend.y==0.0) return leave(p,d);
    float length_in = 0.0;
    vec4 hit = vec4(0.0);
    for (int i=0; i<6; i++) {
        vec3 basis = fold_frame(p.y,d.y,bend);
        hit = leave(p-vec3(0,0,basis.x),d-vec3(0,0,d.y*basis.y));
        if (hit.w<=basis.z || i==5) {
            hit.xyz = normalize(hit.xyz-vec3(0,basis.y*hit.z,0));
            break;
        }
        p += d*basis.z;
        length_in += basis.z;
    }
    hit.w += length_in;
    return hit;
}

vec2 safe2(vec2 a) {
    return (2.0*step(vec2(0),a)-1.0)/max(abs(a),vec2(0.00001));
}

vec3 safe3(vec3 a) {
    return (2.0*step(vec3(0),a)-1.0)/max(abs(a),vec3(0.00001));
}

// Correct the ray-plane intersection for the relief of the host.
vec4 bed_ray(vec3 start, vec3 ray, float polarity, inout float nearest) {
    vec4 result = vec4(0.0);
    start.y *= polarity;
    ray.y *= polarity;
    if (rock_span.x<=0.0 || ray.y>0.0 || start.y+ray.y*nearest>0.27) return result;
    float inv = 1.0/max(-ray.y,0.001);
    float t = clamp(start.y*inv,0.0,nearest);
    vec4 rough = textureLod(rock_map,0.5+(start.xz+t*ray.xz)/rock_span,0.0);
    float ref = polarity<0.0 ? 1.0-rough.a : rough.r;
    t = clamp((start.y-(ref-0.5)*2.5)*inv,0.0,nearest);
    vec4 detail = textureLod(rock_map,0.5+(start.xz+t*ray.xz)/rock_span,0.0);
    vec2 top = detail.rg;
    if (polarity<0.0) top.x = detail.r>0.04 ? 1.0-detail.a : 0.0;
    if (top.x>0.06 && t<nearest) {
        vec2 uv = start.xz+t*ray.xz;
        vec3 ore = textureLod(scan,uv*0.82+vec2(shift,0.27*shift),1.8).rgb;
        vec3 bed = mix(fresh,crust,0.61+0.27*ore.r);
        float height = start.y+t*ray.y-(top.x-0.5)*2.5;
        float coverage = (1.0-smoothstep(0.0,0.12,height))*smoothstep(0.07,0.36,top.x);
        coverage *= smoothstep(0.0,0.15,-ray.y)*smoothstep(0.0,0.36,nearest-t);
        result = vec4(bed*(0.27+1.1*ore.g)*(1.0-0.68*top.y),coverage*0.77);
        nearest = t;
    }
    return result;
}

// Only the first unobstructed neighbour is shaded. The actual glass
// batch writes depth, so there is no transparency sorting or screen copy.
vec4 through(vec3 start, vec3 v, int id, float polarity, out float occlusion) {
    float nearest = 6.0;
    vec4 other = bed_ray(start,v,polarity,nearest);
    float separation = 1.0;
    vec3 impact = vec3(0);
    vec3 up = vec3(0,1,0);
    vec3 size = vec3(1);
    float thickness = 0.0;
    float frost = 0.0;
    float alternate = 0.0;
    for (int i=0; i<nearby; i++) {
        if (i==id) continue;
        vec4 pivot = pivots[i];
        vec4 q = spins[i];
        vec3 h = bounds[i].xyz;
        vec4 trim = profiles[i];
        vec3 p = spin_by(q,start-pivot.xyz);
        vec3 d = spin_by(q,v);
        vec3 c = spin_by(q,site-pivot.xyz);
        if (loom && i<6) {
            vec4 bend = folds[i];
            c.z -= fold_frame(c.y,0.0,bend).x;
            float t = clamp(-p.z*safe3(d).z,0.0,2.1);
            vec3 section = fold_frame(p.y+t*d.y,d.y,bend);
            p.z -= section.x-t*d.y*section.y;
            d.z -= d.y*section.y;
        }
        vec2 s = abs(c.xy)*trim.xy;
        separation = min(separation,max(big3(abs(c)-h),s.x+s.y-0.5*(trim.z+trim.w)));
        vec3 r = safe3(d);
        vec3 mid = -p*r;
        vec3 extent = abs(r)*h;
        float enter = max(0.0,big3(mid-extent));
        float last = small3(mid+extent);
        if (last<=enter || enter>nearest) continue;
        vec2 o = p.x*trim.x*vec2(1,-1)+p.y*trim.y;
        vec2 b = safe2(d.x*trim.x*vec2(1,-1)+d.y*trim.y);
        vec2 lo = -o*b-abs(b)*trim.zw;
        vec2 hi = -o*b+abs(b)*trim.zw;
        enter = max(enter,max(lo.x,lo.y));
        last = min(last,min(hi.x,hi.y));
        if (last<=enter || enter>nearest) continue;
        nearest = enter;
        impact = p+d*enter;
        size = h;
        thickness = last-enter;
        frost = pivot.w;
        alternate = bounds[i].w;
        up = pose*spin_by(undo(q),vec3(0,1,0));
    }
    occlusion = 0.48*(1.0-smoothstep(-0.007,0.042,separation))
              + 0.52*(1.0-smoothstep(0.0,0.235,separation));
    if (thickness>0.0) {
        vec3 limit = abs(impact)/size;
        float edge = smoothstep(0.89,0.99,max(limit.x,limit.y));
        vec3 fog = textureLod(satin,impact.xy*0.84+frost,1.7).bgr;
        vec3 t = exp2(-mix(dye,other_dye,alternate)*thickness*(1.09+0.82*fog.r));
        float light = clamp(0.071+0.21*up.y*impact.y/size.y+0.15*fog.r+0.17*frost,0.026,0.57);
        vec3 color = t*light + sqrt(t)*(0.009+0.062*fog.g);
        other = vec4(color+edge*edge*(0.014+0.41*light),0.96*smoothstep(0.0,0.024,thickness));
    }
    return other;
}
