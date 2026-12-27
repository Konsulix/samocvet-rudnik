shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Both the transparent and iron-rich varieties write opaque depth. The
// colour behind a polished face is computed along the refracted chord.
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D flux : repeat_enable, filter_linear_mipmap;
uniform vec3 extinction;
uniform vec3 backdrop;
uniform int colour;

#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
#include "res://shaders/astra/sphalerite_bed.gdshaderinc"
#include "res://shaders/astra/sphalerite_sand.gdshaderinc"
#include "res://shaders/astra/sphalerite_ray.gdshaderinc"

varying vec3 site;
varying vec3 cell;
varying flat vec4 spin;
varying flat float stretch;
varying vec3 lattice_normal;

void vertex() {
    site=VERTEX;
    cell=CUSTOM0.xyz;
    stretch=CUSTOM0.w;
    spin=CUSTOM1;
    lattice_normal=into(spin,NORMAL);
}

float ribbon(float x, float width, float feather) {
    return 1.-smoothstep(width,width+feather,abs(x));
}

vec3 lamps(vec3 r,float blur) {
    // Silk tent, a cool tall strip and two narrow black flags. Parallax
    // of nearby softboxes splits the reflection on gently bowed faces.
    float u=.87*r.x+.36*r.y-.31*r.z;
    float v=.933*r.y-.317*r.x+.16*r.z;
    float left=ribbon(u+.78,.108,.086+blur)*smoothstep(-.31,.53,r.z+.52*r.y);
    float right=ribbon(u-.65,.04,.036+blur)*smoothstep(-.18,.21,r.z-.18*r.y);
    float bank=ribbon(v-.758,.095,.073+blur)*smoothstep(-.22,.39,r.z+.27*r.x);
    float back=ribbon(v-.33*r.z-.25,.054,.043+blur)*smoothstep(.15,.83,-r.z);
    float flag=1.-.91*ribbon(v-.72-.29*u,.07,.045+blur);
    float fill=smoothstep(.03,.94,v);
    vec3 silk=vec3(.024,.024,.031)+vec3(.31,.38,.49)*fill;
    silk+=vec3(1.,.952,.87)*(left*3.2+bank*1.27);
    silk*=flag;
    silk+=vec3(.74,.87,1.04)*(right*3.7+back*3.1);
    return silk;
}

void fragment() {
    mat3 m=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    int id=int(UV.x+.5);
    float salt=UV.y;
    float f=COLOR.r;
    float wear=COLOR.g;
    float scar=step(.8,COLOR.b);
    float edge=1.-COLOR.a;
    vec3 n=normalize(lattice_normal);
    vec3 a=normalize(cross(n,abs(n.x)<.85 ? vec3(1.,0.,0.) : vec3(0.,0.,1.)));
    vec3 b=cross(n,a);
    vec2 st=vec2(dot(cell,a),dot(cell,b));
    vec4 raw=texture(skin,.62*st+vec2(f,salt));
    vec4 grain=texture(skin,.31*st+vec2(salt,phase));
    float haze=smoothstep(.29,.83,raw.b*.52+grain.b*.63+.36*wear-.28);
    float bloom=clamp(.19*raw.a+.61*haze+.41*scar,0.,1.);
    float etch=smoothstep(.45,.87,raw.a);
    // Each face has one of three allowed directions for its growth steps.
    float band=st.y*36. + .57*raw.b + .21*grain.b + salt;
    float stripes=ribbon(fract(band)-.53,.036,.088);
    stripes*=(1.-smoothstep(.14,.55,fwidth(band)))*smoothstep(.29,.78,grain.a+.51*wear);
    vec2 slope=(raw.rg-.5)*(.078+.145*wear+.21*scar+.16*etch);
    slope+=(grain.rg-.5)*(.038+.12*wear);
    slope+=st*(.023+.063*wear)*(.46+f);
    slope.y+=stripes*.088*(.41+wear);
    n=normalize(n+(a*slope.x+b*slope.y)*(1.-edge*.73));
    vec3 eye=into(spin,transpose(view)*VIEW);
    if (dot(n,eye)<.005) n=normalize(n+eye*(.01-dot(n,eye)));
    float angle=clamp(dot(n,eye),0.,1.);
    float fresnel=pow(1.-angle,4.);
    vec3 faced=view*turn(spin,n);
    vec3 r=reflect(-VIEW,faced);
    float blur=.011+wear*.034+bloom*.052;
    vec3 light=lamps(normalize(r+.44*view*site),blur);
    if (bed.x>0.) {
        float floor_mask=smoothstep(.11,.81,-dot(view[1],r)-site.y*.33);
        light=mix(light,host*(.27+.79*grain.b),floor_mask*.81);
    }
    vec3 dye=extinction*(.67+.78*UV2.y);
    vec3 body;
    if (id<24) {
        body=transmit(cell,n,eye,id,spin,view,dye,haze,salt,wear);
    } else {
        vec3 q=unwarp(cell,stretch);
        vec3 d=unwarp(refract(-eye,n,.422),stretch);
        vec4 v=tetra(d);
        vec4 wall=mix(vec4(1.31),vec4(2.42),step(vec4(0.),v));
        float distance_v=min4((wall-tetra(q)*sign(v))/max(abs(v),vec4(.00001)));
        float glint=.33+.47*raw.b+.31*faced.y;
        body=exp2(-dye*(.36+.63*max(0.,distance_v)))*max(.09,glint);
        body+=exp2(-dye*.62)*(.027+.128*raw.b);
    }
    float polish=(.115+.031*f+.017*edge);
    polish=mix(polish,.77,fresnel)*(1.-.49*bloom-.19*scar);
    vec3 reflection=light*polish*(.81+.37*raw.b+.53*edge+.41*stripes);
    if (id>=24) reflection*=.32+.36*salt;
    reflection/=1.+.95*max(0.,hi(reflection)-.26)*(1.-edge);
    vec3 color=body*(1.-polish)*(.88+.21*grain.b)+reflection;
    float contact=bed.x>0. ? mix(.14,1.,smoothstep(-.02,.108,site.y-floor_data(site.xz).x)) : 1.;
    if (id<24) contact*=mix(.21,1.,contacts(site,id));
    else contact*=.75;
    float relief=1.-.38*etch-.23*stripes*wear;
    NORMAL=faced;
    ALBEDO=vec3(.006,.004,.003)*contact;
    SPECULAR=.15;
    ROUGHNESS=clamp(.23+.25*bloom+.18*etch+.09*scar,.19,.63);
    EMISSION=color*contact*relief;
}
