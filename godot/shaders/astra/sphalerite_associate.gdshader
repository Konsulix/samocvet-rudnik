shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform bool galena;
uniform vec3 pocket;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
#include "res://shaders/astra/sphalerite_bed.gdshaderinc"

varying vec3 site;
void vertex() { site=VERTEX; }

void fragment() {
    float chip=COLOR.g;
    float salt=UV2.y;
    float edge=1.-smoothstep(.0,.082,UV2.x);
    vec4 raw=texture(skin,.58*UV+vec2(salt,COLOR.r));
    vec4 layer=texture(skin,.264*UV+vec2(phase,salt));
    float haze=smoothstep(.22,.91,.47*raw.b+.57*layer.b+.27*raw.a);
    float rim=smoothstep(.018,.089,site.y-floor_data(site.xz).x);
    float light=mix(.19,1.,rim)*mix(.43,1.,contacts(site,-1));
    float height=smoothstep(-.046,.29,site.y-pocket.y);
    light*=.38+.51*height+.14*COLOR.a;
    vec3 n=normalize(NORMAL+.068*vec3(raw.rg-.5,0.));
    NORMAL=n;
    if (galena) {
        float square=max(abs(UV.x),abs(UV.y))+.041*(layer.b-.5);
        float mark=fract(square*7.7+salt);
        float steps=(1.-smoothstep(.017,.115,abs(mark-.61)))*(1.-smoothstep(.16,.42,fwidth(square)*7.7));
        vec3 r=reflect(-VIEW,n);
        float white=smoothstep(.397,.79,r.y-.32*r.x+.32*site.x);
        float strip=1.-smoothstep(.037,.129,abs(r.x+.25*r.y+.31*site.z+.396));
        float block=.036+.46*white+.34*strip+.24*edge+.06*chip;
        float metal=block*(.47+.26*layer.b+.21*COLOR.r+.29*steps);
        vec3 lead=mix(vec3(.054,.061,.071),vec3(.16,.178,.204),haze);
        ALBEDO=lead*.57*light;
        ROUGHNESS=.29+.21*haze;
        METALLIC=.78;
        SPECULAR=.27;
        EMISSION=(lead*.148+vec3(.321,.351,.398)*metal)*light;
    } else {
        float fold=.22*sin(32.*(UV2.x+.027*raw.b))+.095*sin(96.*UV2.x+.41*layer.r);
        float milk=clamp(.17+.49*haze+.29*COLOR.r+fold*.36,.0,1.);
        vec3 base=rock_type==1 ? vec3(.209,.118,.074) : vec3(.268,.201,.132);
        vec3 pearl=mix(base,vec3(.594,.526,.427),milk);
        float lustre=1.-smoothstep(.0,.32,abs(reflect(-VIEW,n).y-.42));
        ALBEDO=pearl*light*(.47+.16*raw.b+.12*edge);
        ROUGHNESS=.384+.19*raw.a;
        SPECULAR=.19;
        EMISSION=light*pearl*(.059+.089*lustre+.054*edge);
    }
}
