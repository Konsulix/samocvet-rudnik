// The crystal shell is convex except for the Tidal well. Handle each
// pair of opposite faces together, including the slight growth taper.
const float IOR = 1.578;
const vec3 ICE = vec3(0.73,0.92,1.0);

vec3 hex_axes(vec3 p) {
    return vec3(p.x,-0.5*p.x+0.8660254*p.z,-0.5*p.x-0.8660254*p.z);
}

vec3 face_normal(vec3 v) {
    return vec3(v.x-0.5*(v.y+v.z),0.0,0.8660254*(v.y-v.z));
}

vec3 first_axis(vec3 t) {
    if (t.x<=min(t.y,t.z)) return vec3(1,0,0);
    return t.y<=t.z ? vec3(0,1,0) : vec3(0,0,1);
}

void bevel_hit(inout vec4 hit, vec3 a, vec3 v, vec3 width, float slope, float rise) {
    vec3 speed = v+rise;
    vec3 other = rise-v;
    vec3 t = mix(vec3(1000),max(vec3(0),width-a)/max(vec3(0.00001),speed),step(vec3(0.00001),speed));
    vec3 s = mix(vec3(1000),max(vec3(0),width+a)/max(vec3(0.00001),other),step(vec3(0.00001),other));
    vec3 first = min(t,s);
    float closest = lo(first);
    if (closest>=hit.w) return;
    vec3 n = face_normal(first_axis(first)*(step(t,s)*2.0-1.0));
    hit = vec4(n.x,slope,n.z,closest);
}

void break_hit(inout vec4 hit, vec3 p, vec3 d, vec4 cut) {
    float speed = dot(cut.xyz,d);
    if (speed<=0.00001) return;
    float t = (cut.w-dot(cut.xyz,p))/speed;
    if (t<hit.w) hit = vec4(cut.xyz,t);
}

// Intersect the open negative prism after the outer termination. The
// inward walls narrow towards the floor, retaining a solid heel below it.
void inner_wall(inout vec4 hit, vec3 p, vec3 d, vec3 a, vec3 v, vec4 w, float height) {
    vec3 slope = w.xyz*(0.332/(height-well.y))-w.w;
    vec3 radius = w.xyz*(well.x+0.058)-slope*(height-p.y);
    vec3 f = v-slope*d.y;
    vec3 b = -v-slope*d.y;
    vec3 ta = (radius-a)*reciprocal(f);
    vec3 tb = (radius+a)*reciprocal(b);
    vec3 left = mix(ta,vec3(-1000.0),step(vec3(0.0),f));
    vec3 right = mix(tb,vec3(-1000.0),step(vec3(0.0),b));
    vec3 near_t = max(left,right);
    vec3 far_t = min(mix(ta,vec3(1000.0),step(f,vec3(0.0))),mix(tb,vec3(1000.0),step(b,vec3(0.0))));
    float t = hi(near_t);
    vec3 axis = first_axis(-near_t);
    vec3 n = face_normal(axis*(step(left,right)*2.0-1.0));
    n.y = dot(slope,axis);
    if (d.y>0.0001 && well.y>p.y+t*d.y) {
        t = (well.y-p.y)/d.y;
        n = vec3(0,1,0);
    }
    if (t>0.0001 && t<min(hit.w,lo(far_t)) && p.y+t*d.y>=well.y-0.0001) hit = vec4(n,t);
}

vec4 escape(vec3 p, vec3 d, int id, bool fine) {
    vec4 habit = habits[id];
    vec4 w = widths[id];
    vec3 a = hex_axes(p);
    vec3 v = hex_axes(d);
    float top = habit.x-p.y;
    vec3 side = w.xyz+w.w*top;
    vec4 hit = vec4(0,sign(d.y),0,(d.y>0.0 ? top : p.y)/max(0.00001,abs(d.y)));
    bevel_hit(hit,a,v,side,w.w,w.w*d.y);
    if (fine) {
        float up = habit.w/habit.y;
        float foot = free_crystal ? 0.115 : 0.31;
        float down = foot/habit.z;
        bevel_hit(hit,a,v,side+up*top-habit.w,w.w+up,(w.w+up)*d.y);
        bevel_hit(hit,a,v,side+down*p.y-foot,w.w-down,(w.w-down)*d.y);
    }
    if (cuts[id*4].w<30.0) {
        break_hit(hit,p,d,cuts[id*4]);
        break_hit(hit,p,d,cuts[id*4+1]);
        break_hit(hit,p,d,cuts[id*4+2]);
        break_hit(hit,p,d,cuts[id*4+3]);
    }
    if (id==0 && well.x>0.0) {
        vec3 axis = hex_axes(vec3(well.z,0,well.w));
        float rate = 0.78/(habit.x-well.y);
        inner_wall(hit,p,d,a-axis*(1.0-rate*top),v-axis*rate*d.y,w,habit.x);
    }
    return vec4(normalize(hit.xyz),max(hit.w,0.0002));
}

// A discontinuity in the nearest two supporting planes is a ridge on
// the far side. Its reflected highlight moves with the refracted chord.
float rear_ridge(vec3 p, int id) {
    vec4 w = widths[id];
    vec4 habit = habits[id];
    float h = habit.x-p.y;
    vec3 a = abs(w.xyz+w.w*h-abs(hex_axes(p)));
    float first = lo(a);
    float second = min(max(a.x,a.y),max(min(a.x,a.y),a.z));
    float cap = min(abs(h),abs(p.y));
    return min(second,max(first,cap));
}

vec2 hex_segment(vec3 p, vec3 d, vec3 w, float h) {
    vec3 a = hex_axes(p);
    vec3 v = hex_axes(d);
    vec3 inv = reciprocal(v);
    vec3 origin = -a*inv;
    vec3 span = w*abs(inv);
    float y = (0.5*h-p.y)*(d.y<0.0 ? -1.0 : 1.0)/max(abs(d.y),0.00001);
    float dy = 0.5*h/max(abs(d.y),0.00001);
    return vec2(max(hi(origin-span),y-dy),min(lo(origin+span),y+dy));
}

// Find the top of the rock in specimen coordinates. The second sample
// corrects the dip-plane hit for relief. Red zero is outside the lip.
float ground_hit(vec3 p, vec3 d, float limit) {
    if (free_crystal) return 100.0;
    float fall = dot(bed.zw,d.xz)-d.y;
    float start = p.y-dot(bed.zw,p.xz);
    if (fall<0.0001 || start-limit*fall>0.55 || start< -0.31) return 100.0;
    float t = clamp(start/fall,0.0,limit);
    float a = textureLod(profile,0.5+(p.xz+t*d.xz)/bed.xy,0.0).r;
    t = clamp((start-(max(0.013,a)-0.5)/0.87)/fall,0.0,limit);
    float b = textureLod(profile,0.5+(p.xz+t*d.xz)/bed.xy,0.0).r;
    if (b<0.012) return 100.0;
    return max(0.001,(start-(b-0.5)/0.87)/fall);
}

vec3 pegmatite(vec3 p) {
    vec2 uv = p.xz*0.52+bed_shift;
    float diffuse = textureLod(stone,uv,1.8).g;
    float shade = textureLod(profile,0.5+p.xz/bed.xy,0.0).g;
    vec3 salt = textureLod(veils,uv*4.29+bed_shift,1.7).rgb;
    vec3 base = mix(pigment,crust,salt.g);
    base = mix(base,vec3(0.67,0.57,0.46),smoothstep(0.44,0.8,salt.r));
    return base*(0.13+5.0*diffuse)*(1.0-0.89*shade);
}

// Neighbouring columns have their own axes. Resolve only the first
// silhouette reached on leaving the host, without a screen texture.
vec4 beyond(vec3 origin, vec3 ray, int id) {
    float nearest = ground_hit(origin,ray,3.8);
    vec4 found = vec4(0.0);
    if (nearest<3.8) found = vec4(pegmatite(origin+ray*nearest),1.0);
    for (int j=0; j<min(count,7); j++) {
        if (j==id || cores[j].w<0.127) continue;
        vec4 c = cores[j];
        vec4 q = spins[j];
        vec3 p = rotate_by(q,origin-c.xyz)/c.w;
        vec3 d = rotate_by(q,ray);
        vec2 interval = hex_segment(p,d,widths[j].xyz,habits[j].x);
        float start = max(0.0,interval.x);
        if (interval.y<=start || start*c.w>=nearest) continue;
        nearest = start*c.w;
        vec3 hit = p+start*d;
        vec3 n = abs(hex_axes(hit));
        float facet = step(n.x,n.y)+0.48*step(n.z,n.y);
        float frost = textureLod(veils,hit.xy*0.33+hit.z*0.24,2.4).g;
        float length_in_gem = (interval.y-start)*c.w;
        vec3 tone = exp2(-beryl_dye*length_in_gem*1.52);
        found = vec4(tone*(0.072+0.18*facet+0.23*frost)+ICE*(0.026+0.064*frost),
                smoothstep(0.0,0.063,length_in_gem)*0.92);
    }
    return found;
}
