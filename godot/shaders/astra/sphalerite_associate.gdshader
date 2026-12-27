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
        float block=.022+.49*white+.38*strip+.273*edge+.07*chip;
        float metal=block*(.382+.36*layer.b+.241*COLOR.r+.43*steps);
        vec3 lead=mix(vec3(.054,.061,.071),vec3(.16,.178,.204),haze);
        ALBEDO=lead*.57*light;
        ROUGHNESS=.29+.21*haze;
        METALLIC=.78;
        SPECULAR=.27;
        EMISSION=(lead*.148+vec3(.321,.351,.398)*metal)*light;
    } else {
        // A buff core with younger, milkier growth at the bent margin.
        // Let the rhombic fronts disappear as they become subpixel.
        vec2 st=abs(vec2(UV.x+.16*UV.y,UV.y-.13*UV.x));
        float zone=max(st.x,st.y)+.071*layer.b+.021*raw.b;
        float fold=sin(zone*32.+salt*13.)*.63+.36*sin(zone*63.+salt*25.);
        float lace=(1.-smoothstep(.14,.42,fwidth(zone)*6.))*fold;
        float milk=clamp(.084+.47*haze+.24*COLOR.r+.184*lace+.18*edge,.0,1.);
        vec3 base=rock_type==1 ? vec3(.215,.118,.067) : vec3(.241,.166,.101);
        vec3 pearl=mix(base,vec3(.61,.564,.488),milk);
        float lustre=1.-smoothstep(.025,.25,abs(reflect(-VIEW,n).y-.42));
        ALBEDO=pearl*light*(.416+.207*raw.b+.09*edge);
        ROUGHNESS=.337+.2*raw.a;
        SPECULAR=.206;
        EMISSION=light*(pearl*(.045+.069*edge)+vec3(.064,.061,.054)*lustre);
    }
}
