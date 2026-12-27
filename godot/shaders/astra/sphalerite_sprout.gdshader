shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/sphalerite_hull.gdshaderinc"
uniform vec4 positive;
uniform vec4 negative;
uniform vec3 dye;
uniform sampler2D flux : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;

void vertex() {
    site=VERTEX;
    cell=CUSTOM0;
    spin=CUSTOM1;
}

void fragment() {
    if (grow_on>.5 && (grow_h < -999. || site.y>grow_h)) discard;
    mat3 m=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    vec3 ray=normalize(transpose(m)*refract(-VIEW,NORMAL,.422));
    vec3 p=unwarp(cell.xyz,cell.w);
    vec3 d=unwarp(into(spin,ray),cell.w);
    vec4 v=tetra(d);
    vec4 wall=mix(negative,positive,step(vec4(0.),v));
    vec4 polar=(wall-tetra(p)*sign(v))/max(abs(v),vec4(.00001));
    vec3 cube=(vec3(1.)-p*sign(d))/max(abs(d),vec3(.00001));
    float reach=max(0.,min(lo(cube),min4(polar)));
    vec3 k=p+d*reach*.52;
    vec3 field=texture(flux,k.xy*.52+.39*k.z+UV.y).rgb;
    float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 r=reflect(-VIEW,NORMAL);
    float bank=smoothstep(.03,.89,.73*r.y-.49*r.x+.32*r.z);
    vec3 over=exp2(-dye*(.18+reach*(.32+.34*field.r)));
    vec3 body=over*(.16+1.23*field.r+field.g)*(.71+.61*bank);
    vec3 light=sprout_light(site,edge,-ray);
    ALBEDO=body+vec3(.96,.81,.65)*bank*(.069+.18*edge)+light*(.19+over*.67);
}
