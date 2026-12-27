// The last six cuts and the two pairs of unequal bevels are unique
// to this crystal. Test the first ten faces in conjugate pairs.
uniform sampler2D hulls : filter_nearest, repeat_disable;
uniform sampler2D bed_map : filter_linear, repeat_disable;
uniform vec2 cover = vec2(1.0);
uniform bool floating = false;
uniform vec4 centers[16];
uniform vec4 turns[16];
uniform vec4 extents[16];
uniform vec4 bends[16];
uniform vec2 dip;
uniform int rock;

vec3 rotate_q(vec4 q, vec3 a) {
    return a + 2.0 * cross(q.xyz, cross(q.xyz,a) + q.w*a);
}

vec3 to_axes(vec4 q, vec3 a) {
    return a + 2.0 * cross(q.xyz, cross(q.xyz,a) - q.w*a);
}

void pair_hit(inout vec4 hit, vec3 p, vec3 d, vec3 axis, float low, float high) {
    float a = dot(p,axis);
    float v = dot(d,axis);
    if (abs(v)<0.000001) return;
    float t = (v < 0.0 ? a+low : high-a) / abs(v);
    if (t < hit.w) hit = vec4(axis * sign(v),t);
}

vec4 escape(vec3 p, vec3 d, int id, float h, vec4 cell, vec4 diag) {
    vec3 u = vec3(1.0,0.0,cell.z);
    vec3 v = vec3(cell.x,1.0,cell.y);
    vec3 w = vec3(0,0,1);
    vec4 hit = vec4(0,1,0,1000);
    pair_hit(hit,p,d,u,1.0,1.0);
    if (id>0 && id<sections) {
        vec4 foot = texelFetch(hulls,ivec2(9,id),0);
        float speed = dot(v,d);
        if (speed>0.00001 && h-dot(v,p)<speed*hit.w) hit = vec4(v,(h-dot(v,p))/speed);
        speed = dot(foot.xyz,d);
        if (speed>0.00001 && -dot(foot.xyz,p)<speed*hit.w)
            hit = vec4(foot.xyz,-dot(foot.xyz,p)/speed);
    } else {
        pair_hit(hit,p,d,v,0.0,h);
    }
    pair_hit(hit,p,d,w,cell.w,cell.w);
    pair_hit(hit,p,d,u+w,diag.x,diag.w);
    pair_hit(hit,p,d,u-w,diag.y,diag.z);
    for (int j=2; j<9; j++) {
        vec4 cut = texelFetch(hulls,ivec2(j,id),0);
        float speed = dot(cut.xyz,d);
        float left = cut.w - dot(cut.xyz,p);
        if (speed > 0.00001 && left < speed*hit.w) hit = vec4(cut.xyz, left/speed);
    }
    return vec4(normalize(hit.xyz),max(hit.w,0.0001));
}

float high3(vec3 a) { return max(max(a.x,a.y),a.z); }
float low3(vec3 a) { return min(min(a.x,a.y),a.z); }

vec2 box_hit(vec3 p, vec3 d, vec3 half_size) {
    vec3 inv = (step(vec3(0),d)*2.0-1.0) / max(abs(d),vec3(0.00001));
    vec3 middle = -p * inv;
    vec3 reach = half_size * abs(inv);
    return vec2(high3(middle-reach),low3(middle+reach));
}

float bed_y(vec3 p) {
    return p.y - dot(dip,p.xz);
}

vec3 inclined(vec3 p, vec3 tilt) {
    return p+vec3(p.z*tilt.z,dot(p.xz,tilt.xy),0.0);
}

vec3 wall_color(vec3 loc) {
    vec3 salt = rock == 0 ? vec3(0.48,0.411,0.34) :
                (rock == 1 ? vec3(0.061,0.072,0.096) : vec3(0.116,0.151,0.136));
    vec4 profile = textureLod(bed_map,0.5+loc.xz/cover,0.0);
    vec4 grain = textureLod(fields,loc.xz*0.88+loc.y*0.53,1.7);
    float luster = 0.11+1.47*grain.b*grain.b+0.42*grain.a;
    return salt*luster*(0.24+0.76*profile.b)+vec3(0.09,0.008,0.002)*profile.a;
}

float ground(vec3 p, vec3 d) {
    float fall = -bed_y(d);
    vec2 range = textureLod(bed_map,0.5+p.xz/cover,0.0).rg;
    if (p.y<range.x && p.y>range.y) return 0.0;
    if (fall<0.0001 || bed_y(p)>3.4*fall+0.28) return 90.0;
    float t = clamp(bed_y(p)/fall,0.0,3.4);
    vec3 loc = p+d*t;
    float h = textureLod(bed_map,0.5+loc.xz/cover,0.0).r;
    t = clamp(t+(loc.y-h)/fall,0.0,3.4);
    loc = p+d*t;
    range = textureLod(bed_map,0.5+loc.xz/cover,0.0).rg;
    if (range.x<range.y || loc.y>range.x+0.2) return 90.0;
    return max(0.0,t+(loc.y-range.x)/fall);
}

// Exit to an analytic studio, the bed, or another growth. No screen
// buffer or transparent sorting. The entry point gets the contact
// attenuation from the same oriented neighbour boxes.
vec3 scene_light(int id, vec3 entry, vec3 p, vec3 d, vec3 sky, inout float contact) {
    float nearest = floating ? 90.0 : ground(p,d);
    int body = -1;
    float width = 0.0;
    vec3 crystal = vec3(0);
    for (int j=0; j<12; j++) {
        vec4 c = centers[j];
        if (c.w == 0.0) break;
        if (j == id) continue;
        // An outgoing ray already in a neighbour needs no more intersections.
        if (nearest<0.0001 && contact<0.33) break;
        vec4 q = turns[j];
        vec3 size = extents[j].xyz;
        vec3 tilt = bends[j].xyz;
        vec3 delta = abs(inclined(rotate_q(q,entry-c.xyz),tilt))-size;
        float gap = length(max(delta,vec3(0)));
        contact = min(contact,0.32+0.68*smoothstep(0.0,0.035+0.49*c.w,gap));
        vec3 local = inclined(rotate_q(q,p-c.xyz),tilt);
        vec3 dir = inclined(rotate_q(q,d),tilt);
        vec2 span = box_hit(local,dir,size);
        float first = max(0.0,span.x);
        if (first < nearest && span.y > first) {
            nearest = first;
            body = j;
            width = span.y-first;
            crystal = local+first*dir;
        }
    }
    if (body >= 0) {
        float hot = extents[body].w;
        vec3 size = extents[body].xyz;
        vec3 uvw = crystal/max(size.x,0.018);
        vec2 uv = vec2(uvw.x+0.77*uvw.z,uvw.y-0.42*uvw.z)*0.46+bends[body].w;
        vec4 seeds = textureLod(fields,uv,2.4);
        vec3 face = abs(crystal)/size;
        float ridge = max(min(face.x,face.y),min(face.z,max(face.x,face.y)));
        float glint = smoothstep(0.86,1.0,ridge)*(0.29+0.56*seeds.b);
        float depth = width*(0.69+0.68*seeds.b);
        vec3 through = exp(-depth*mix(vec3(3.21,17.4,19.5),vec3(1.47,9.1,14.4),hot));
        vec3 red = vec3(0.096+0.16*hot,0.001+0.012*hot,0.003);
#ifdef ONE_BLOOD
        // Approximate the neighbouring prism with a chord through
        // the same reservoir instead of a uniformly red obstacle.
        vec3 meniscus = p+d*(nearest+0.5*width)-vec3(0,tide,0);
        float pale = smoothstep(-0.06,0.09,dot(meniscus,surface_up));
        through = mix(through,exp(-depth*vec3(1.7,2.4,4.7)),pale);
        red = mix(red,vec3(0.046,0.034,0.028),pale);
#endif
        vec3 behind = sky*through+(1.0-through)*red*(0.4+0.79*seeds.b+0.4*seeds.a);
        return behind+vec3(0.21,0.093,0.072)*glint*smoothstep(0.0,0.019,width);
    }
    if (nearest < 10.0) {
        return wall_color(p+nearest*d);
    }
    return sky;
}
