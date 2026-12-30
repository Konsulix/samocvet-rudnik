// The card does not provide a back buffer to individual prisms. Resolve
// the first occluder in specimen space, where it stays as the player spins.
uniform int neighbours;
uniform vec4 origins[10];
uniform vec4 inverse_axes[10];
uniform vec4 measures[10];
uniform vec4 bed_axis = vec4(0,0,0,1);
uniform vec3 bed_size = vec3(0);
uniform bool hollow = false;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform sampler2D calc : repeat_enable, filter_linear_mipmap;
uniform vec4 flake : source_color;
uniform vec4 patina : source_color;
uniform float seam_seed;

vec2 box_range(vec3 p, vec3 d, vec3 bound) {
    vec3 inv = reciprocal(d);
    vec3 centre = -p*inv;
    vec3 radius = abs(inv)*bound;
    return vec2(hi(centre-radius),lo(centre+radius));
}

vec3 contour(vec2 q) {
    return textureLod(bed_profile,q/bed_size.xz*(1.0/2.56)+0.5,0.0).rgb;
}

float clearance(vec3 p) {
    vec3 profile = contour(p.xz);
    return max(max(p.y-profile.x,profile.y-p.y),-profile.z*bed_size.x);
}

float bed_distance(vec3 p) {
    if (bed_size.y<0.01) return 4.0;
    return clearance(rotate_by(bed_axis,p));
}

// Clip to the enclosing slab, then step along the field from the same
// surface function that produced the rock. The extra steps matter most
// in the steep bowl. A very thin shell of air keeps the rim translucent.
float intercept(vec3 pos, vec3 dir) {
    if (bed_size.y<0.01) return 8.0;
    vec3 p = rotate_by(bed_axis,pos);
    vec3 d = rotate_by(bed_axis,dir);
    vec3 box = bed_size*vec3(1.16,0.75,1.16);
    vec2 span = box_range(p+vec3(0,0.47*bed_size.y,0),d,box);
    float t = max(0.0,span.x);
    if (t>=span.y) return 8.0;
    for (int j=0;j<4;j++) {
        vec3 q = p+t*d;
        vec3 profile = contour(q.xz);
        float h = max(q.y-profile.x,profile.y-q.y);
        float r = -profile.z*bed_size.x;
        if (max(h,r)<0.009) return t;
        float speed = hollow ? 0.96 : max(0.47,abs(d.y));
        t += max(r,h/speed);
        if (t>span.y) return 8.0;
    }
    return clearance(p+t*d)<0.035 ? t : 8.0;
}

vec3 limestone(vec3 p) {
    vec3 q = rotate_by(bed_axis,p);
    // Reuse the grain on the exposed surface right through the crystal.
    vec2 uv = hollow ? q.xz+q.y*vec2(0.38,0.84) : p.xz;
    vec3 grit = textureLod(calc,uv*1.17+seam_seed,2.1).rgb;
    float cleavage = smoothstep(0.35,0.67,grit.r);
    float exposure = (hollow ? 0.39 : 0.73)*clamp(0.47+0.87*studio_normal(p).y,0.14,0.86);
    return mix(patina.rgb,flake.rgb,cleavage)*(0.12+exposure)*clamp(3.21*grit.g-0.31,0.24,1.63);
}

vec4 surroundings(vec3 origin, vec3 ray, float id, inout float light) {
    float nearest = intercept(origin,ray);
    float contact = 1.0;
    int which = -1;
    vec3 q = vec3(0);
    float chord = 0.0;
    for (int j=0;j<neighbours;j++) {
        vec4 m = measures[j];
        if (abs(m.w-id)<0.25) continue;
        vec4 core = origins[j];
        vec4 a = inverse_axes[j];
        vec3 bound = vec3(1,m.x,m.y);
        vec3 gap = abs(rotate_by(a,site-core.xyz))-bound*core.w;
        contact = min(contact,hi(gap)/(0.085+0.57*core.w));
        vec3 p = rotate_by(a,origin-core.xyz)/core.w;
        vec3 d = rotate_by(a,ray);
        vec2 span = box_range(p,d,bound);
        if (span.y<=max(span.x,0.0) || span.x*core.w>nearest) continue;
        // Intersect the two roofs as well. A square-ended proxy would
        // put large rectangular shadows behind the tips.
        vec2 dp = p.y+vec2(p.x,-p.x)*m.z;
        vec2 dd = d.y+vec2(d.x,-d.x)*m.z;
        vec2 inv = (2.0*step(vec2(0),dd)-1.0)/max(abs(dd),vec2(0.00001));
        vec2 mid = -dp*inv;
        vec2 half_span = (m.x+0.14*m.z)*abs(inv);
        float start = max(0.0,max(span.x,max(mid.x-half_span.x,mid.y-half_span.y)));
        float end = min(span.y,min(mid.x+half_span.x,mid.y+half_span.y));
        if (end<=start || start*core.w>=nearest) continue;
        nearest = start*core.w;
        chord = (end-start)*core.w;
        // Inside a penetration twin the first interface is an exit.
        q = p+(start>0.0001 ? start : end)*d;
        which = j;
    }
    light *= 0.63+0.37*smoothstep(-0.09,0.95,contact);
    if (which<0) {
        if (nearest<7.9) return vec4(limestone(origin+ray*nearest),1.0);
        return vec4(0);
    }
    vec4 m = measures[which];
    vec4 a = inverse_axes[which];
    vec3 side = abs(q)/vec3(1,m.x,m.y);
    vec3 n = (side.x>side.y && side.x>side.z) ? vec3(sign(q.x),0,0) : vec3(0,0,sign(q.z));
    if (abs(q.y)+m.z*abs(q.x)>m.x+0.11*m.z) n=normalize(vec3(m.z*sign(q.x),sign(q.y),0));
    vec3 wall = studio_normal(rotate_by(vec4(-a.xyz,a.w),n));
    vec3 wall_lamp = reflect(studio_normal(ray),wall);
    vec4 grit = textureLod(cloud,q.xy*0.43+q.z*0.39+a.x,2.8);
    float lit = clamp(0.45+dot(wall,vec3(-0.39,0.49,0.18)),0.0,1.0);
    vec3 trans = exp2(-colour_loss*(0.92+grit.r)*chord*2.13);
    vec3 gap = vec3(1,m.x,m.y)-abs(q);
    float roof_gap = m.x+0.14*m.z-abs(q.y)-m.z*abs(q.x);
    gap.y = min(gap.y,roof_gap);
    float edge = min(max(gap.x,gap.y),max(gap.z,min(gap.x,gap.y)));
    float lip = 1.0-smoothstep(0.0,0.039,edge);
    vec3 colour = trans*(0.012+0.21*lit*lit+0.19*grit.b+0.12*grit.g);
    colour *= 0.52+1.17*lit;
    colour += PEARL*(0.013+0.26*grit.b*lit)+0.085*bank_light(wall_lamp);
    colour += sqrt(trans)*PEARL*lip*(0.23+0.49*lit);
    return vec4(colour,smoothstep(0.0,0.039,chord)*0.97);
}
