shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tide : filter_linear_mipmap, repeat_enable;
uniform sampler2D plates : filter_linear_mipmap, repeat_enable;
uniform sampler2D suture : filter_linear_mipmap, repeat_enable;
uniform bool counter;
uniform bool sutured;
uniform int mineral;
uniform float wear;
uniform vec2 offset;
uniform mat4 pose;
uniform bool ancestral;
#include "res://shaders/astra/ammonite_nacre.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"

varying vec3 site;
varying flat mat3 frame;

uniform bool on_bone = false;
#include "res://shaders/astra/skull_inlay.gdshaderinc"
void vertex() {
    site=transpose(mat3(pose))*(VERTEX-pose[3].xyz);
    preserved=CUSTOM0.x;
    mat3 m=mat3(MODELVIEW_MATRIX)*mat3(pose);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    if (on_bone) {
        site=CUSTOM0.xyz;
        frame*=inlay_axes(CUSTOM1);
    }
}

// Reflections of the two soft boxes and their narrow rim, in camera space.
float softbox(vec3 r, float spread) {
    float main=1.0-smoothstep(0.31-spread,0.31+spread,
        length((r.xy-vec2(-0.49,0.54))*vec2(0.83,1.48)));
    float edge=1.0-smoothstep(0.09,0.12+spread,abs(r.x-0.81)+0.26*abs(r.y-0.06));
    return (main+0.74*edge)*smoothstep(-0.13,0.23,r.z);
}

void fragment() {
    vec2 st=offset+site.xy+site.z*vec2(0.46,-0.75);
    vec4 cloud=texture(tide,st*0.49);
    vec4 grains=texture(tide,st*1.83+0.19);
    vec4 ore=texture(plates,st*0.46+0.016*cloud.rg);
    vec4 grit=texture(plates,st*3.86+0.05*cloud.rg);
    float tooth=grains.g-0.5;
    float facet=grit.a-0.5;
    float facing=clamp(dot(NORMAL,VIEW),0.0,1.0);
    float raised=COLOR.g;
    float ao=COLOR.r;
    float chip=0.87*cloud.r+0.33*cloud.b+0.22*grains.b+0.05*tooth-0.25*raised;
    float old=smoothstep(0.73,1.08,chip+wear*0.22);
    float vein=cloud.a*0.51+0.36*grains.a;
    float lamella=sin(6.283*UV.x*5.0+2.6*cloud.r+1.23*grains.b);
    float lime=0.24*cloud.b+0.51*cloud.r+0.18*grains.r+0.083*tooth+0.138*raised;
    float pigment=0.69+0.42*grains.g+0.17*facet+0.077*lamella;
    vec3 color=mix(vec3(0.034,0.011,0.007),vec3(0.395,0.179,0.058),smoothstep(0.22,0.63,lime));
    color=mix(color,vec3(0.91,0.71,0.43),smoothstep(0.51,0.94,lime));
    vec3 cortex=mix(vec3(0.021,0.012,0.009),vec3(0.27,0.144,0.065),grains.b);
    float metal=0.0;
    float rough=0.34+0.18*cloud.g;
    float gloss=0.022;
    float relief=0.22;
    vec3 glint=vec3(0.0);
    if (mineral==4) {
        color=mix(vec3(0.023,0.012,0.039),vec3(0.189,0.084,0.152),smoothstep(0.23,0.62,lime));
        color=mix(color,vec3(0.679,0.49,0.31),smoothstep(0.56,0.81,lime));
        cortex*=vec3(0.66,0.52,0.87);
    } else if (mineral==1) {
        color=mix(vec3(0.004,0.012,0.024),vec3(0.015,0.115,0.167),smoothstep(0.21,0.56,lime));
        color=mix(color,vec3(0.56,0.795,0.80),smoothstep(0.5,0.88,lime));
        cortex*=vec3(0.29,0.71,1.33);
        rough-=0.103;
        gloss=0.061;
    } else if (mineral==2) {
        color=mix(vec3(0.135,0.056,0.016),vec3(0.89,0.585,0.186),smoothstep(0.09,0.84,lime));
        color*=0.64+0.29*grit.r+0.23*ore.a;
        float tarnish=0.36*smoothstep(0.44,0.83,0.66*cloud.b+0.55*cloud.r-0.22*raised);
        color=mix(color,vec3(0.117,0.106,0.092),tarnish);
        metal=0.89;
        rough=0.23+0.19*grit.g;
        gloss=0.62;
        relief=0.36;
    } else if (mineral==3) {
        float nacre=preserved*smoothstep(0.027,0.174,ore.b+0.053*tooth);
        vec3 hue=platelet(ore,cloud,facing,dot(VIEW,frame[0]),UV2.x,TIME);
        // Where plates flaked away a charcoal-brown shell remains.
        vec3 skin=mix(vec3(0.017,0.011,0.009),vec3(0.198,0.130,0.067),lime);
        skin=mix(skin,vec3(0.409,0.31,0.197),smoothstep(0.57,0.82,lime));
        skin*=0.68+0.54*grains.b;
        cortex*=0.55;
        color=mix(skin*(1.0-0.77*preserved),hue,nacre);
        glint=hue*nacre*(0.041+0.153*ore.a+flow_k*0.60);
        metal=0.31*nacre;
        rough=mix(0.57,0.19+0.19*ore.g,nacre);
        relief=0.23-0.105*nacre;
        gloss=0.018+nacre*0.069;
        old*=1.0-0.74*nacre;
    }
    if (ancestral) {
        // A rim of the earlier growth remains on each actual miniature.
        vec4 ghost=phantom_layer(UV2.x*0.12,abs(UV.y-0.25),1.0-raised,
            grains.rgb,vec3(0.51,0.68,0.67),1.0);
        color=mix(color,ghost.rgb,0.32*ghost.a);
        glint+=ghost.rgb*ghost.a*0.043;
    }
    if (sutured && UV2.y<0.5 && abs(UV2.x-(counter ? 43.0 : 0.0))<6.28) {
        float b=UV.y*6.283185;
        float along=UV2.x*(1.67+offset.x*0.52)+0.087*sin(2.7*UV2.x);
        float curl=0.18*sin(2.0*b)+0.29*cos(b)+0.044*cloud.r+0.012*grains.b;
        float arch=UV.y+0.024*sin(b+UV2.x*2.13)+0.005*cloud.r;
        vec3 line=texture(suture,vec2(along+curl,arch),-0.68).rgb;
        float uncovered=smoothstep(0.39,0.89,UV2.x+0.23*grains.r)*COLOR.b;
        uncovered*=smoothstep(0.25,0.51,0.65*cloud.b+0.36*grains.r+0.145-0.18*wear);
        vec3 stain=vec3(0.086,0.041,0.019);
        vec3 inlay=vec3(0.673,0.452,0.194);
        if (mineral==1) {
            stain=vec3(0.014,0.032,0.045);
            inlay=vec3(0.36,0.706,0.71);
        } else if (mineral==2) {
            stain=vec3(0.039,0.044,0.042);
            inlay=vec3(0.943,0.562,0.146);
        }
        float leaf=clamp(0.33*line.r+1.12*line.g+0.24*line.b,0.0,1.0);
        vec3 oxide=mix(stain,color,0.05+0.09*cloud.b)*max(0.17,1.11-2.37*line.b);
        vec3 lobes=mix(oxide,inlay*(0.47+0.56*grains.b),leaf);
        color=mix(color,lobes,uncovered);
        metal*=mix(1.0,0.15+0.81*leaf,uncovered);
        gloss*=mix(1.0,0.046+leaf,uncovered);
        rough+=uncovered*(0.17-0.22*leaf);
        old*=1.0-0.78*uncovered;
        relief*=0.69;
    }
    if (UV2.y<0.0) {
        float exposed=smoothstep(0.06,0.34,-UV2.y+0.14*(grains.b-0.5));
        float band=smoothstep(0.19,0.32,-UV2.y)-smoothstep(0.39,0.5,-UV2.y);
        color=mix(color,cortex*0.8+vec3(0.37,0.22,0.103)*band,exposed);
        glint*=1.0-exposed;
        gloss*=1.0-exposed;
        rough+=0.25*exposed;
        metal*=1.0-exposed;
    } else if (UV2.y>0.5) {
        float v=UV.y+0.029*(grains.b-0.5);
        float rim=smoothstep(0.837,0.86,v);
        float band=smoothstep(0.86,0.91,v)-smoothstep(0.94,0.968,v);
        float exposed=step(1.4,UV2.y);
        float recess=mix(smoothstep(0.0,0.64,1.0-v),0.73+0.23*grains.r,exposed);
        vec3 broken=cortex*(0.25+0.57*ore.r+0.73*vein+0.29*facet)*recess;
        broken+=vec3(0.034,0.023,0.014)*exposed*grains.b;
        color=mix(broken,mix(color,vec3(0.73,0.51,0.29),band),rim);
        color=mix(color,broken,0.48*exposed);
        rough=mix(0.74,rough,rim);
        relief=mix(0.66,relief,rim);
        glint*=rim;
        metal*=rim;
        gloss*=rim;
    }
    vec3 shards=vec3(grit.rg-0.5,facet);
    vec3 bump=frame*(vec3(tooth,grains.b-0.5,cloud.g-0.5)+0.69*shards);
    NORMAL=normalize(NORMAL+bump*(relief+0.2*old));
    float reflection=softbox(reflect(-VIEW,NORMAL),rough*0.48);
    color=mix(color,cortex,old*0.77);
    glint+=mix(vec3(1.0),color,metal)*gloss*reflection;
    ALBEDO=color*pigment*ao*(1.0-0.54*vein);
    METALLIC=metal*(1.0-old);
    ROUGHNESS=clamp(rough+0.31*old,0.1,0.94);
    SPECULAR=0.37*ao;
    EMISSION=glint*ao*(1.0-old);
}
