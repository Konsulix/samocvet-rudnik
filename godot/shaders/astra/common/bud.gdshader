shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform vec3 tint;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    if (grow_on>0.5 && (grow_h < -999.0 || site.y>grow_h)) discard;
    float cosine = clamp(dot(NORMAL,VIEW),0.0,1.0);
    float edge = pow(1.0-cosine,2.0);
    vec3 r = reflect(-VIEW,NORMAL);
    float lamp = max(0.0,dot(r,normalize(vec3(-0.5,0.9,0.45))));
    vec3 glint = vec3(0.78,0.89,1.0)*(0.29*edge+pow(lamp,12.0)+0.13*COLOR.b);
    if (irid_area>=0.9999) glint += rainbow(vec2(0),site.xy*19.0,cosine,COLOR.rgb,COLOR.r,0.5);
    ALBEDO = tint*(0.39+0.29*NORMAL.y+0.23*r.y)+glint+sprout_light(site,edge,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
}
