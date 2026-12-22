// Pair opposite prism walls in three lanes. A single extra min covers
// all six upper or lower terminations. Distances are in crystal radii.
uniform vec3 plus_wall[16];
uniform vec3 minus_wall[16];
uniform vec4 scars[48];
uniform bool rooted = false;
uniform sampler2D bed_map : repeat_disable, filter_linear;
uniform vec4 bed_rect;

vec3 hex_axes(vec3 p) {
    return vec3(p.z,0.8660254*p.x+0.5*p.z,-0.8660254*p.x+0.5*p.z);
}

vec3 hex_normal(vec3 v) {
    return vec3(0.8660254*(v.y-v.z),0.0,v.x+0.5*(v.y+v.z));
}

float edge3(vec3 gap, vec3 speed) {
    vec3 valid=step(vec3(0.00001),speed);
    return lo(mix(vec3(128.0),gap/max(speed,vec3(0.00001)),valid));
}

float open_hex(vec3 p, vec3 d, int id) {
    vec4 h=habit[id];
    vec3 proj=hex_axes(p);
    vec3 speed=hex_axes(d);
    float t=min(edge3(plus_wall[id]-proj-h.y*p.y,speed+h.y*d.y),
                edge3(minus_wall[id]+proj-h.y*p.y,-speed+h.y*d.y));
    return min(t,(h.x-sign(d.y)*p.y)/max(0.00001,abs(d.y)));
}

vec4 depart(vec3 p, vec3 d, int id) {
    vec4 h=habit[id];
    vec3 proj=hex_axes(p);
    vec3 speed=hex_axes(d);
    vec3 a=plus_wall[id]-proj-h.y*p.y;
    vec3 b=minus_wall[id]+proj-h.y*p.y;
    vec3 u=speed+h.y*d.y;
    vec3 v=-speed+h.y*d.y;
    float wall=min(edge3(a,u),edge3(b,v));
    float cap=(h.x-sign(d.y)*p.y)/max(0.000001,abs(d.y));
    float da=h.x-h.z-p.y;
    float db=h.x-h.w+p.y;
    float crown=min(edge3(da+0.74*a,d.y+0.74*u),edge3(da+0.74*b,d.y+0.74*v));
    float heel=min(edge3(db+0.83*a,0.83*u-d.y),edge3(db+0.83*b,0.83*v-d.y));
    float t=min(min(wall,cap),min(crown,heel));
    vec3 n=vec3(0,sign(d.y),0);
    if (t!=cap) {
        vec3 left=a-u*t;
        vec3 right=b-v*t;
        float small=min(lo(left),lo(right));
        n=hex_normal(step(left,vec3(small))-step(right,vec3(small)))+vec3(0,h.y,0);
        if (t==crown) n=vec3(0,1,0)+0.74*n;
        if (t==heel) n=vec3(0,-1,0)+0.83*n;
    }
    for (int j=0; j<3; j++) {
        vec4 cut=scars[id*3+j];
        if (cut.w<=0.0) break;
        float rate=dot(d,cut.xyz);
        if (rate<0.00001) continue;
        float limit=(cut.w-dot(p,cut.xyz))/rate;
        if (limit<t) {
            t=limit;
            n=cut.xyz;
        }
    }
    return vec4(normalize(n+vec3(1e-8)),max(0.0,t));
}

// Refine a bed-plane crossing against the same CPU elevation samples
// that supplied the plant roots. Empty texels are outside the specimen.
float elevation(vec3 p) {
    vec2 uv=(p.xz-bed_rect.xy)/bed_rect.zw;
    float z=textureLod(bed_map,uv,0.0).r;
    return (255.0*z-144.0)/94.0;
}

float bed_limit(vec3 p, vec3 d, float reach) {
    if (!rooted) return 128.0;
    float slope=(bed_frame*d).y;
    if (slope>=-0.0005) return 128.0;
    float start=(bed_frame*p).y;
    if (start+reach*slope>0.21) return 128.0;
    float t=clamp(-start/slope,0.0,reach);
    float h=elevation(p+t*d);
    if (h< -1.44) return 128.0;
    t=clamp(t+(h-p.y-t*d.y)/slope,0.0,reach);
    float k=elevation(p+t*d);
    if (k< -1.44) return 128.0;
    return max(0.0,t+(k-p.y-t*d.y)/slope);
}

vec3 bed_light(vec3 p) {
    vec3 v=bed_frame*p;
    vec3 grain=textureLod(grit_map,v.xz*0.59+strata.x,1.9).rgb;
    vec3 vein=textureLod(slip_map,vein_map(v),1.9).rgb;
    return broken_stone(v,grain,vein,0.27,0.5)*0.81+vec3(0.009);
}

vec4 beyond(vec3 p, vec3 d, int id, vec3 dye) {
    vec4 found=vec4(0.0);
    float depth=bed_limit(p,d,5.0);
    if (depth<5.0) found=vec4(bed_light(p+depth*d),1.0);
    // Only rays through an open exit need this short neighbour test.
    // First reject by distance to the bounding sphere of each pillar.
    for (int i=0; i<16; i++) {
        vec4 c=centres[i];
        if (c.w<=0.0) break;
        if (i==id) continue;
        vec3 delta=p-c.xyz;
        vec3 off=delta-clamp(dot(delta,d),-depth,0.0)*d;
        if (dot(off,off)>c.w*c.w*(1.46+habit[i].x*habit[i].x)) continue;
        vec3 o=rotate_by(turns[i],delta);
        vec3 way=rotate_by(turns[i],d);
        float start=max(0.0,-open_hex(o/c.w,-way,i)*c.w);
        if (start>=depth) continue;
        float end=open_hex(o/c.w,way,i)*c.w;
        if (end<=start) continue;
        depth=start;
        vec3 back=(o+end*way)/c.w;
        float rise=back.y/habit[i].x;
        float light=clamp(0.27+0.21*rise+0.12*back.x-0.19*back.z,0.045,0.76);
        found=vec4(vec3(0.006,0.014,0.010)+light*exp2(-dye*((end-start)/c.w+0.24)),1.0);
    }
    return found;
}
