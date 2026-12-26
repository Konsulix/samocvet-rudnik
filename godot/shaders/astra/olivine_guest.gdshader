shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_top : repeat_disable, filter_linear;
uniform mat3 bed_inv;
uniform vec3 bed_size;
varying vec3 site;
varying vec3 grain;
varying flat float cut;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    site=VERTEX;
    grain=CUSTOM0.xyz;
    cut=CUSTOM0.w;
    spin=CUSTOM1;
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
}

// The truncated octahedron seen through its front face. Very little
// blue or green survives a long chord of the wine-coloured spinel.
float through_spinel(vec3 p,vec3 d) {
    vec4 x=vec4(1,1,-1,-1);
    vec4 y=vec4(1,-1,1,-1);
    vec4 speed=d.z+x*d.x+y*d.y;
    vec4 h=(cut-sign(speed)*(p.z+x*p.x+y*p.y))/max(abs(speed),vec4(0.00001));
    return max(0.0,min(lo(ends(p,d,1.0)),min(min(h.x,h.y),min(h.z,h.w))));
}

void fragment() {
    vec3 n=normalize(transpose(frame)*NORMAL);
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec2 uv=grain.xy+vec2(0.46,-0.73)*grain.z;
    if (cut<0.5) uv=(grain.xy+vec2(0.61,0.01)*grain.z)*vec2(9.7,0.51);
    vec4 skin=texture(growth,uv+COLOR.rg);
    n=normalize(n+vec3(skin.rg-0.5,skin.b-0.49)*0.11);
    vec3 mirror=frame*reflect(-eye,n);
    float facing=clamp(dot(n,eye),0.0,1.0);
    float key=clamp(0.43+dot(frame*n,vec3(-0.48,0.71,0.13)),0.0,1.0);
    vec3 color;
    if (cut>0.5) {
        vec3 ray=refract(-eye,n,0.578);
        float len=through_spinel(grain,ray);
        vec3 far=frame*(grain+ray*len);
        float bright=clamp(0.43+0.52*far.y-0.41*far.x+0.25*key,0.02,1.0);
        vec3 dye=vec3(1.91+0.77*COLOR.g,6.91,4.87+1.12*COLOR.r);
        vec3 body=exp2(-dye*(len+0.18)*(0.61+skin.b));
        color=body*(0.11+0.65*bright*bright)+vec3(0.094,0.013,0.023)*(0.14+key);
        color+=bank_light(normalize(mirror+frame*grain*0.18))*(0.018+0.096*pow(1.0-facing,5.0));
    } else {
        // Broken fibres run along the prism and stop at its end faces.
        // Sampling at two scales keeps the bronze streaks irregular.
        vec4 fibres=texture(growth,vec2(uv.x*1.47+skin.g*0.021,uv.y*0.33)+COLOR.gb);
        float streaks=(0.61*(fibres.b-0.45)+0.29*(fibres.r-0.50)+0.17*(skin.b-0.46));
        float side=1.0-smoothstep(0.22,0.76,abs(n.y));
        vec3 base=mix(vec3(0.25,0.146,0.063),vec3(0.69,0.58,0.42),COLOR.r);
        float silk=pow(max(0.,1.0-abs(dot(mirror,frame[1]))),4.0);
        float tone=0.16+0.44*key+0.19*COLOR.b+0.29*skin.b+0.32*streaks*side;
        float tip=smoothstep(-0.51,0.81,grain.y/UV.y);
        float stain=smoothstep(0.63,0.91,skin.b+0.15*(1.0-tip));
        color=base*tone*(0.48+0.52*tip)*mix(vec3(1),vec3(0.73,0.56,0.38),stain);
        color+=vec3(1,0.88,0.68)*(silk*(0.08+skin.r*0.11+0.10*streaks*side)+skin.a*0.046)+bank_light(mirror)*0.013;
    }
    vec3 p=bed_inv*site;
    float height=(textureLod(bed_top,p.xz/(2.96*bed_size.xz)+vec2(0.5),0.0).r*255.0-193.0)*bed_size.y/79.0;
    float foot=smoothstep(-0.029,0.14,p.y-height);
    ALBEDO=color*(0.31+0.69*foot)*(0.79+0.21*COLOR.a);
}
