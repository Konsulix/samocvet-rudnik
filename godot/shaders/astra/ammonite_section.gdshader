shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D tide : filter_linear_mipmap, repeat_enable;
uniform sampler2D plates : filter_linear_mipmap, repeat_enable;
uniform mat4 pose;
uniform int mineral;
uniform float wear;
uniform vec2 offset;

varying vec3 site;
varying flat mat3 frame;
varying vec4 condition;
uniform vec3 water_at;
uniform float water_size;
uniform sampler2D veils : filter_linear_mipmap, repeat_enable;
const vec4 spin = vec4(0.0,0.0,0.0,1.0);
#include "res://shaders/astra/ammonite_nacre.gdshaderinc"
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"

void vertex() {
    preserved=CUSTOM0.x;
    condition=CUSTOM1;
    site=transpose(mat3(pose))*(VERTEX-pose[3].xyz);
    mat3 m=mat3(MODELVIEW_MATRIX)*mat3(pose);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

vec3 silica(float t) {
    if (mineral==4) {
        vec3 col=mix(vec3(0.007,0.003,0.019),vec3(0.039,0.025,0.061),smoothstep(0.18,0.55,t));
        col=mix(col,vec3(0.128,0.081,0.158),smoothstep(0.51,0.83,t));
        return mix(col,vec3(0.356,0.32,0.352),smoothstep(0.78,1.08,t));
    }
    if (mineral==3) {
        vec3 col=mix(vec3(0.009,0.007,0.007),vec3(0.071,0.041,0.023),smoothstep(0.15,0.56,t));
        return mix(col,vec3(0.34,0.199,0.073),smoothstep(0.59,1.02,t));
    }
    if (mineral==1) {
        vec3 col=mix(vec3(0.002,0.005,0.019),vec3(0.002,0.074,0.128),smoothstep(0.25,0.61,t));
        col=mix(col,vec3(0.064,0.343,0.379),smoothstep(0.55,0.82,t));
        return mix(col,vec3(0.662,0.76,0.71),smoothstep(0.82,1.14,t));
    }
    if (mineral==2) {
        vec3 col=mix(vec3(0.003,0.006,0.009),vec3(0.024,0.048,0.057),smoothstep(0.2,0.48,t));
        col=mix(col,vec3(0.118,0.118,0.082),smoothstep(0.42,0.72,t));
        return mix(col,vec3(0.54,0.41,0.21),smoothstep(0.69,1.12,t));
    }
    vec3 col=mix(vec3(0.012,0.003,0.002),vec3(0.183,0.017,0.004),smoothstep(0.16,0.62,t));
    col=mix(col,vec3(0.59,0.176,0.017),smoothstep(0.55,0.86,t));
    return mix(col,vec3(0.84,0.619,0.341),smoothstep(0.76,1.08,t));
}

void fragment() {
    // Visible-light path through a thin, cloudy chalcedony rind down to
    // the coarser opaque fill. Refraction moves the crystals below the polish.
    vec2 st=offset+site.xy;
    vec4 skin=texture(tide,st*0.68);
    vec4 grain=texture(tide,st*2.7+offset);
    vec3 ray=transpose(frame)*refract(-VIEW,NORMAL,0.65);
    vec4 liquid=vec4(0.0);
    float gain=1.0;
    float wet_depth=0.0;
    float gas=0.0;
    if (condition.z>0.5 && water_size>0.0) {
        vec3 start=(site-water_at)/water_size+vec3(0.0,0.0,1.035);
        liquid=fluid(start,transpose(frame)*VIEW,offset.x,vec3(0.39,0.86,0.97),ray,gain,wet_depth,gas);
    }
    float width=length(site.xy)*(0.79+0.29*UV.y);
    float thickness=width*(0.032+0.154*condition.y+0.038*skin.r+0.049*COLOR.g);
    thickness=mix(thickness,1.87*water_size,condition.z);
    float travel=thickness/max(0.5,-ray.z);
    vec2 under=st+ray.xy*travel;
    vec4 pool=texture(tide,under*0.97+0.17);
    vec4 facets=texture(plates,under*(1.0+0.68*COLOR.g)+0.01*pool.rb);
    vec4 sand=texture(plates,under*3.71);
    float edge=min(UV.y,1.0-UV.y);
    float border=mix(0.047,0.015,smoothstep(5.96,6.31,UV2.x));
    float lip=mix(border,0.018,smoothstep(0.25,0.73,UV.y));
    float a=min(UV.x,1.0-UV.x)*COLOR.a*1.92*(1.0-0.58*UV.y);
    float b=edge-lip+0.016;
    float d=min(a,b)-0.25*max(0.081-abs(a-b),0.0)*max(0.081-abs(a-b),0.0)/0.081;
    float w=clamp(0.57*fwidth(d),0.001,0.06);
    float wall=1.0-smoothstep(0.011-w,0.019+w,d+0.011*(grain.b-0.5));
    float seam=1.0-smoothstep(0.023,0.042+1.6*w,d);
    float height=d+0.048*(pool.r-0.5)+0.022*(skin.b-0.5)+0.007*(grain.g-0.48);
    float growth=height*(89.0+72.0*COLOR.g)+6.0*COLOR.r;
    float band=0.5+0.5*cos(growth+0.86*sin(growth*0.64));
    float line=smoothstep(0.8,0.98,band)*(1.0-smoothstep(0.7,3.8,fwidth(growth)));
    float fringe=1.0-smoothstep(0.059,0.195,abs(height));
    float crystalline=smoothstep(0.046,0.176,height+0.043*pool.b);
    float stone=0.38*pool.r+0.53*COLOR.r+0.14*pool.b+0.067*skin.r-0.112;
    stone+=(0.29*(facets.r-0.5)+0.26*(sand.a-0.5))*crystalline;
    stone+=fringe*(0.11*band+0.238*line-0.034);
    float growth_ring=1.0-smoothstep(w,0.017+w,abs(height-0.051));
    vec3 fill=silica(stone+0.17*growth_ring);
    if (mineral==4) {
        float amber=smoothstep(0.72,0.97,COLOR.g+0.27*pool.b);
        fill=mix(fill,vec3(0.254,0.115,0.072)*(stone+0.2),amber*0.44);
    }
    float chalk=smoothstep(0.76,0.996,COLOR.g)*smoothstep(0.2,0.77,pool.r+0.29*facets.r);
    fill=mix(fill,vec3(0.31,0.268,0.238)*(0.42+pool.b),chalk*crystalline);
    vec3 milk=silica(0.15+0.36*skin.r+0.105*grain.b);
    // Distinct near and deep layers, both fixed to the specimen.
    // The sloping side opposite the eye occludes the buried aggregate.
    float clarity=exp(-travel*(0.78+2.7*skin.b+0.93*wear));
    vec4 bed=texture(tide,st*1.41+ray.xy*travel*0.47+offset);
    float inner=clamp(0.54*bed.b+0.28*skin.r+0.39*COLOR.r,0.0,1.0);
    float relief=0.39+0.61*smoothstep(0.0,0.085,d-0.035*ray.x);
    vec3 shell=silica(inner)*vec3(0.71,0.80,0.88);
    vec3 color=mix(mix(milk,shell,0.48),fill*relief,clarity);
    color=mix(color,vec3(0.041,0.077,0.106)+color*vec3(0.38,0.69,0.91),condition.z*crystalline);
    if (liquid.a>0.0) color=mix(color,liquid.rgb,liquid.a)*gain;
    vec3 sheen=vec3(0.0);
    if (mineral==3) {
        vec3 fleck=platelet(facets,skin,clamp(dot(NORMAL,VIEW),0.0,1.0),dot(VIEW,frame[0]),UV2.x,TIME);
        float tile=preserved*smoothstep(0.016,0.21,facets.b);
        color=mix(color*(1.0-0.65*preserved),fleck*(0.49+0.64*clarity),tile);
        sheen=fleck*tile*(0.17+flow_k*(0.33+1.26*pow(max(0.0,cos(TIME*1.3+UV2.x*1.61)),8.0)));
    }
    vec3 wall_color=mix(vec3(0.29,0.163,0.083),vec3(0.943,0.832,0.595),skin.r+0.28*grain.g);
    vec3 line_color=vec3(0.033,0.009,0.004);
    float metal=0.0;
    if (mineral==1) {
        wall_color=mix(vec3(0.269,0.328,0.36),vec3(0.86,0.883,0.76),skin.b+0.23*skin.r);
        line_color=vec3(0.007,0.017,0.033);
    } else if (mineral==4) {
        wall_color=mix(vec3(0.102,0.069,0.076),vec3(0.51,0.398,0.33),skin.r+0.29*grain.g);
        line_color=vec3(0.045,0.007,0.033);
        metal=0.32*wall;
    } else if (mineral==2) {
        wall_color=mix(vec3(0.38,0.14,0.018),vec3(1.0,0.78,0.31),skin.b+0.25*grain.r);
        metal=0.82*max(wall,smoothstep(0.64,0.92,stone)*facets.b);
    }
    float lost=condition.x;
    wall*=1.0-lost;
    seam*=1.0-lost;
    color=mix(color,line_color,seam*0.87);
    float organic=1.0-smoothstep(0.002,0.006+w,abs(d));
    color=mix(color,wall_color*(0.55+0.46*skin.b-0.57*organic),wall);
    // The eroded saw edge retains a darker strip of original shell.
    float outer=(1.0-smoothstep(0.02,0.088,UV.y))*(1.0-smoothstep(5.96,6.31,UV2.x));
    color=mix(color,vec3(0.051,0.03,0.018)*(0.25+1.31*grain.b),outer);
    color*=1.0-0.45*smoothstep(6.6,20.0,UV2.x);
    float flaw=skin.a*(0.15+0.42*wear)+0.23*grain.a;
    color*=1.0-flaw;
    color=mix(color,vec3(0.111,0.061,0.039)*(0.19+grain.g+0.23*sand.b),lost);
    color*=1.0-0.14*condition.y;
    float etch=0.019+wear*0.023+0.094*flaw;
    NORMAL=normalize(NORMAL+frame*vec3(skin.gb-0.5,grain.g-0.5)*etch);
    vec3 r=reflect(-VIEW,NORMAL);
    float pane=1.0-smoothstep(0.12,0.24,abs(r.x+0.49-r.y*0.37)+0.42*abs(r.y-0.22));
    float glint=pow(max(0.0,dot(normalize(vec3(0.36,0.72,0.58)),normalize(vec3(facets.rg-0.5,0.76)+0.55*ray))),24.0);
    vec3 flash=0.153*glint*crystalline*silica(stone+0.22)*clarity;
    float hollow=smoothstep(0.04,0.71,UV2.y);
    float contact=1.0-0.83*COLOR.b;
    vec3 floor_stone=silica(0.23+0.31*facets.g+0.13*sand.r)*(0.087+0.16*grain.b);
    float shelf=smoothstep(0.07,0.42,UV2.y)*(1.0-smoothstep(0.47,0.93,UV2.y));
    floor_stone=mix(floor_stone,vec3(0.17,0.106,0.063)*skin.b,shelf*0.89);
    floor_stone+=condition.w*vec3(0.026,0.019,0.012)*pow(sand.g,3.0);
    ALBEDO=mix(color,floor_stone,hollow)*contact;
    ROUGHNESS=mix(0.287+0.078*grain.g+0.14*flaw+outer*0.34+0.43*lost,0.85,hollow);
    SPECULAR=0.16*(1.0-hollow)*contact;
    METALLIC=metal*(1.0-hollow);
    vec3 water_light=gas*vec3(1.05,1.39,1.62)*exp(-wet_depth*0.13);
    EMISSION=(water_light+sheen+flash+mix(vec3(0.026),wall_color*0.63,metal)*pane*smoothstep(0.1,0.64,r.z))*(1.0-hollow)*contact;
}
