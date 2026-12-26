shader_type spatial;
render_mode unshaded, cull_back;

varying vec3 site;
varying vec3 rock_n;
varying flat mat3 eye_space;
uniform vec4 radius[48];
uniform vec4 slopes[48];
uniform vec4 corner[48];
#include "res://shaders/astra/olivine_bed.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    eye_space=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site=VERTEX;
    rock_n=NORMAL;
}

vec3 spin_back(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

// A contact follows the prisms and the sloping terminal faces. The
// envelope is intentionally softer than the chip and bevel geometry.
float shadow(vec3 at) {
    float gap=1.0;
    for (int i=0;i<12;i++) {
        vec4 anchor=anchors[i];
        if (anchor.w<=0.0) break;
        vec3 delta=at-anchor.xyz;
        if (dot(delta,delta)>anchor.w*anchor.w*1.41) continue;
        vec3 p=abs(spin_back(reverse_spin[i],delta)/radius[i].xyz);
        vec4 k=slopes[i];
        vec4 c=corner[i];
        vec4 h=vec4(p.x+p.z,p.y+k.x*p.x,p.y+k.y*p.z,p.y+k.z*p.x+k.w*p.z)-c;
        float dist=max(max(p.x,max(p.y,p.z))-1.0,max(max(h.x,h.y),max(h.z,h.w))*0.72);
        gap=min(gap,dist);
    }
    return 0.21+0.54*smoothstep(-0.02,0.24,gap)+0.25*smoothstep(0.08,0.70,gap);
}

vec3 triplanar(sampler2D scan,vec3 p,vec3 w) {
    return texture(scan,p.zy).rgb*w.x+texture(scan,p.xz).rgb*w.y+texture(scan,p.xy).rgb*w.z;
}

void fragment() {
    vec3 p=bed_inv*site;
    vec3 local_n=bed_inv*rock_n;
    vec3 w=local_n*local_n;
    w=w*w;
    w/=dot(w,vec3(1));
    vec3 grain=triplanar(grit_map,p*0.36+bed_seed,w);
    vec3 line=triplanar(cleft_map,p*0.49+bed_seed.yzx,w);
    vec3 close=triplanar(grit_map,p*0.99+bed_seed.zxy,w);
    float crust=COLOR.r;
    float fresh=1.0-smoothstep(0.21,0.93,crust+0.34*(0.47-COLOR.g)+0.38*(grain.b-0.43));
    float crack=smoothstep(0.19,0.61,line.g);
    float iron=smoothstep(0.06,0.27,grain.r-grain.b+0.27*(COLOR.g-0.5));
    float fleck=smoothstep(0.6,0.86,close.g+grain.g*0.12);
    float texture_value=clamp(-0.42+1.23*grain.g+0.91*close.g+0.54*line.g,0.18,1.46);
    vec3 albedo=minerals(fresh,iron,texture_value*texture_value);
    albedo*=0.23+0.77*crack;
    vec3 n=normalize(NORMAL);
    vec3 grain_view=eye_space*transpose(bed_inv)*vec3(grain.g-0.48,close.g-0.51,line.g-0.56);
    n=normalize(n+grain_view*(0.37+crust*0.30));
    float key=max(0.0,dot(n,vec3(-0.57,0.71,0.41)));
    float fill=max(0.0,dot(n,vec3(0.90,0.33,0.28)));
    float top=max(0.0,dot(n,vec3(0.26,0.68,-0.68)));
    float wear=clamp(0.39+0.45*COLOR.b+0.55*COLOR.a,0.35,1.21);
    vec3 light=vec3(0.26+0.61*key+0.26*top)+vec3(0.77,0.88,1.0)*(0.30*fill+0.11*n.y);
    vec3 sheen=vec3(0.035,0.038,0.04)*(0.08+0.51*fleck)*(0.29+0.71*key)*fresh;
    vec2 bed=textureLod(bed_top,p.xz/(2.96*bed_size.xz)+vec2(0.5),0.0).rg;
    float joint=1.0-bed.g*smoothstep(-0.19,-0.01,p.y-(255.0*bed.r-193.0)*bed_size.y/79.0);
    ALBEDO=(albedo*light*wear+sheen)*shadow(site)*joint;
}
