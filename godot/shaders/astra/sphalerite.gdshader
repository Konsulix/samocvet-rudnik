shader_type spatial;
render_mode cull_back, specular_disabled;

// Both the transparent and iron-rich varieties write opaque depth. The
// colour behind a polished face is computed along the refracted chord.
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D flux : repeat_enable, filter_linear_mipmap;
uniform vec3 extinction;
uniform vec3 backdrop;
uniform int colour;
uniform vec4 bud_roots[8];

#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
#include "res://shaders/astra/sphalerite_bed.gdshaderinc"
#include "res://shaders/astra/sphalerite_sand.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/sphalerite_optics.gdshaderinc"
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
    float left=ribbon(u+.78,.019,.024+blur)*smoothstep(-.31,.53,r.z+.52*r.y);
    float right=ribbon(u-.65,.014,.017+blur)*smoothstep(-.18,.21,r.z-.18*r.y);
    float bank=ribbon(v-.758,.033,.031+blur)*smoothstep(-.22,.39,r.z+.27*r.x);
    float back=ribbon(v-.33*r.z-.25,.023,.022+blur)*smoothstep(.15,.83,-r.z);
    float flag=1.-.91*ribbon(v-.72-.29*u,.07,.045+blur);
    float fill=smoothstep(.03,.94,v);
    vec3 silk=vec3(.018,.019,.027)+vec3(.269,.308,.389)*fill;
    silk+=vec3(1.,.952,.87)*(left*2.85+bank*1.02);
    silk*=flag;
    silk+=vec3(.74,.87,1.04)*(right*3.7+back*3.1);
    return silk;
}

// Young grains have just the cubic and two polar forms. Recover their
// actual truncations from the three growth parameters on each vertex.
vec3 small_grain(vec3 ray,vec3 dye,vec2 habit,float salt,float fleck,mat3 view) {
    vec3 q=unwarp(cell,stretch);
    vec3 d=unwarp(ray,stretch);
    vec4 v=tetra(d);
    vec4 plus=mix(1.86,2.77,habit.x)+vec4(.118,-.093,.079,-.061)*(2.*salt-1.);
    vec4 minus=mix(1.71,1.018,habit.x)+vec4(-.083,.114,-.106,.037)*(3.*habit.y-2.);
    vec4 wall=mix(minus,plus,step(vec4(0.),v));
    vec4 polar=(wall-tetra(q)*sign(v))/max(abs(v),vec4(.00001));
    vec3 cube=(vec3(1.)-q*sign(d))/max(abs(d),vec3(.00001));
    float reach=min(lo(cube),min4(polar));
    vec3 back=sign(d)*step(cube,vec3(reach))+diagonal(sign(v)*step(polar,vec4(reach)));
    back=normalize(unwarp(back,stretch)+vec3(1.e-7));
    vec3 bounce=view*turn(spin,reflect(ray,back));
    float skim=.84*bounce.y-.41*bounce.x+.29*bounce.z;
    float light=.051+.89*smoothstep(-.36,.74,skim)+1.4*ribbon(skim-.23,.035,.16);
    float path=.21+.84*max(0.,reach);
    vec3 through=exp2(-dye*path);
    vec3 inner=through*light*vec3(1.,.823,.62);
    inner+=exp2(-dye*.87)*(.06+.13*fleck);
    return inner*(.54+.81*fleck);
}

float root_shade(vec3 p) {
    float nearest=3.;
    for (int i=0; i<8; i++) {
        vec4 c=bud_roots[i];
        if (c.w<=.0) break;
        vec3 delta=p-c.xyz;
        nearest=min(nearest,dot(delta,delta)/(c.w*c.w));
    }
    return .28+.72*smoothstep(.18,2.51,nearest);
}

void fragment() {
    mat3 m=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    int id=int(UV.x+.5);
    float salt=UV.y;
    float f=COLOR.r;
    float wear=COLOR.g;
    float scar=step(.8,COLOR.b);
    float fresh=step(.94,COLOR.b);
    float edge=1.-COLOR.a;
    // A subpixel rolled edge must not sample a different side of the
    // studio at every other pixel. Resolve towards its supporting face.
    vec3 dx=dFdx(cell);
    vec3 dy=dFdy(cell);
    vec3 flat_n=cross(dx,dy);
    flat_n*=sign(dot(flat_n,lattice_normal))*inversesqrt(max(dot(flat_n,flat_n),1.e-19));
    float fine=smoothstep(.22,1.3,fwidth(COLOR.a));
    vec3 n=normalize(mix(lattice_normal,flat_n,edge*(.41+.59*fine)));
    vec3 a=normalize(cross(n,abs(n.x)<.85 ? vec3(1.,0.,0.) : vec3(0.,0.,1.)));
    vec3 b=cross(n,a);
    vec2 st=vec2(dot(cell,a),dot(cell,b));
    vec4 raw=texture(skin,.62*st+vec2(f,salt));
    vec4 grain=texture(skin,.31*st+vec2(salt,phase));
    float haze=smoothstep(.29,.83,raw.b*.52+grain.b*.63+.36*wear-.28);
    float bloom=clamp(.19*raw.a+.61*haze+.41*scar,0.,1.);
    float etch=smoothstep(.45,.87,raw.a);
    // Each face has one of three allowed directions for its growth steps.
    float band=st.y*(30.+11.*salt)+.47*raw.b+.23*grain.b+salt;
    float stripes=ribbon(fract(band)-.53,.039,.096);
    stripes*=(1.-smoothstep(.14,.55,fwidth(band)))*smoothstep(.29,.78,grain.a+.51*wear);
    stripes*=.43+.57*smoothstep(.22,.62,raw.b+.09*grain.r);
    vec2 slope=(raw.rg-.5)*(.047+.124*wear+.22*scar+.19*etch);
    slope+=(grain.rg-.5)*(.031+.093*wear);
    slope+=st*(.019+.061*wear)*(.46+f);
    slope.y+=stripes*.088*(.41+wear);
    n=normalize(n+(a*slope.x+b*slope.y)*(1.-edge*.73));
    vec3 eye=into(spin,transpose(view)*VIEW);
    if (dot(n,eye)<.005) n=normalize(n+eye*(.01-dot(n,eye)));
    float angle=clamp(dot(n,eye),0.,1.);
    float fresnel=pow(1.-angle,4.);
    vec3 faced=view*turn(spin,n);
    vec3 r=reflect(-VIEW,faced);
    float blur=.011+wear*.034+bloom*.052+fresh*.04;
    vec3 light=lamps(normalize(r+.44*view*site),blur);
    if (bed.x>0.) {
        float floor_mask=smoothstep(.11,.81,-dot(view[1],r)-site.y*.33);
        light=mix(light,host*(.27+.79*grain.b),floor_mask*.81);
    }
    float lod=clamp(log2(332.*max(length(dx),length(dy))),.47,3.8);
    vec3 dye=extinction*(.713+.67*(id<24 ? habits[id].w : UV2.y));
    if (rising && id<2 && colour!=3) dye*=1.57;
    vec3 body;
    if (id<24) {
        body=transmit(cell,n,eye,id,spin,view,dye,haze,salt,wear,lod);
    } else {
        body=small_grain(refract(-eye,n,.422),dye,UV2,salt,raw.b,view);
    }
    float polish=(.071+.026*f+.014*edge);
    polish=mix(polish,.49,fresnel)*(1.-.49*bloom-.19*scar);
    vec3 reflection=light*polish*(.79+.33*raw.b+.18*edge+.29*stripes);
    if (id>=24) reflection*=.28+.32*salt;
    reflection/=1.+4.8*max(0.,hi(reflection)-.055);
    reflection*=mix(vec3(1.),normalize(exp2(-.24*dye)),.31);
    if (irid_area>0. && (id<24 || irid_area>=.9999)) {
        vec3 patina=rainbow(UV2,st,angle,grain.rgb,salt,.46);
        float tone=dot(patina,vec3(.26,.55,.19));
        reflection+=mix(patina,vec3(tone),.22)*vec3(.86,.81,.72)*(.41+.72*raw.b);
    }
    vec3 color=body*(1.-polish)*(.88+.21*grain.b)+reflection;
    if (id<24 && edge>0.) {
        // A grazing microfacet can otherwise flash the entire white
        // source through one sample of an almost black bevel.
        float grazing=1.-smoothstep(.08,.51,angle);
        float energy=max(0.,hi(color)-.056);
        color/=1.+energy*edge*(2.5+13.*grazing+5.*fine);
    }
    if (fresh>.5) {
        // A stepped, ground fracture catches more scattered light
        // than the old growth surfaces. Its milky areas stay tinted.
        float rake=sin(43.*st.x+9.*st.y+24.*grain.b+11.*raw.b);
        float frost=smoothstep(.31,.77,raw.a*.69+.61*grain.b+.056*rake);
        vec3 dust=vec3(.62,.54,.43)*exp2(-.29*dye);
        color=mix(color,dust*(.27+.79*raw.b+.073*rake),.19+.44*frost);
    }
    float contact=bed.x>0. ? mix(.14,1.,smoothstep(-.02,.108,site.y-floor_data(site.xz).x)) : 1.;
    if (id<24) contact*=mix(.21,1.,contacts(site,id))*root_shade(site);
    else contact*=.42+.44*smoothstep(-.02,.31,contacts(site,id));
    float relief=1.-.38*etch-.23*stripes*wear;
    NORMAL=faced;
    ALBEDO=vec3(.006,.004,.003)*contact;
    SPECULAR=0.;
    ROUGHNESS=clamp(.29+.21*bloom+.16*etch+.079*scar,.23,.63);
    EMISSION=color*contact*relief;
}
