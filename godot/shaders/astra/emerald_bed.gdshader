shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/emerald_bed.gdshaderinc"
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

uniform sampler2D rough_map : repeat_enable, filter_linear_mipmap;
uniform vec4 seats[20];
varying vec3 site;
varying flat vec3 stone_n;
varying flat mat3 bed_to_view;
varying float contact;

void vertex() {
    site=bed_frame*VERTEX;
    stone_n=bed_frame*NORMAL;
    mat3 m=mat3(MODELVIEW_MATRIX)*transpose(bed_frame);
    bed_to_view=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    // Contact shadows move with individual oblique prisms, including
    // the horizontal arm of a broken twin and the small basal shoots.
    contact=1.0;
    for (int i=0; i<16; i++) {
        vec4 c=centres[i];
        if (c.w<=0.0) break;
        vec4 q=turns[i];
        vec3 delta=VERTEX-c.xyz;
        vec3 s=delta+2.0*cross(q.xyz,cross(q.xyz,delta)+q.w*delta);
        vec2 v=abs(s.xz);
        float lateral=max(v.y,v.x*0.8660254+0.5*v.y)+habit[i].y*s.y;
        vec2 gap=max(vec2(0.0),vec2(lateral-0.821*c.w,abs(s.y)-habit[i].x*c.w));
        float visibility=smoothstep(0.0,0.041+0.54*c.w,length(gap));
        contact=min(contact,visibility);
    }
    for (int j=0; j<20; j++) {
        vec4 c=seats[j];
        if (c.w<=0.0) break;
        contact=min(contact,smoothstep(0.18,1.4,distance(c.xyz,VERTEX)/c.w));
    }
}

void fragment() {
    vec3 p=site*0.59+strata.x;
    vec3 w=stone_n*stone_n;
    w*=w;
    w/=max(0.0001,dot(w,vec3(1.0)));
    vec3 grain=w.x*texture(grit_map,p.zy).rgb+w.y*texture(grit_map,p.xz).rgb+w.z*texture(grit_map,p.xy).rgb;
    vec2 uv=vein_map(site);
    vec3 vein=texture(slip_map,uv).rgb;
    vec3 specks=texture(grit_map,uv*vec2(1.64,2.31)).rgb;
    vec3 bump=texture(rough_map,uv*1.72).rgb*2.0-1.0;
    vec3 rough=bed_to_view*vec3(bump.x-0.15*bump.y,bump.y,0.69*bump.x-0.64*bump.y);
    NORMAL=normalize(NORMAL+0.61*(rough-NORMAL*dot(NORMAL,rough)));
    vec3 color=broken_stone(site,mix(grain,specks,0.31),vein,COLOR.r,COLOR.g);
    float side=smoothstep(-0.77,0.05,site.y);
    float shade=(0.11+0.89*contact)*(0.42+0.58*side);
    float planes=0.5+0.5*sin(fold(site)*31.0+strata.x+3.2*vein.g);
    float mica=smoothstep(0.11,0.42,specks.r*planes)*(matrix_kind==2 ? 0.22 : 1.0);
    color*=clamp(0.85+0.23*bump.z-0.53*bump.x+0.47*bump.y,0.18,1.56);
    if (limonite) {
        vec3 clean=color;
        stain_rock(site.y,contact,1.0-side,1.0-planes,grain,specks.r,
                   0.5-0.5*bump.y,planes,vein.r,color,shade);
        color=mix(clean,color,smoothstep(0.14,0.77,planes*0.46+vein.r+0.41*specks.r));
    }
    if (COLOR.b>0.5) {
        float cleavage=0.11+0.84*smoothstep(-0.24,0.82,stone_n.y+0.4*stone_n.x);
        vec3 fresh=matrix_kind==2 ? vec3(0.24,0.219,0.204) : vec3(0.11,0.13,0.158);
        color=mix(color,fresh*(0.39+vein.r),0.17+0.22*COLOR.a);
        color*=(0.22+COLOR.a*1.44)*(0.45+cleavage);
        shade=max(shade,0.28+0.29*cleavage);
        mica=max(mica,0.53*cleavage);
    }
    ALBEDO=color*shade;
    ROUGHNESS=0.91-0.13*COLOR.r-0.33*mica;
    SPECULAR=(0.097+0.35*mica)*shade;
}
