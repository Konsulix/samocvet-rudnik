shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

#include "res://shaders/astra/obsidian_contact.gdshaderinc"
uniform sampler2D crust : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief : filter_linear_mipmap,repeat_enable;
uniform vec3 phase;
varying vec3 pos;
varying vec3 axis;
varying float contact;
varying flat mat3 to_view;

void vertex() {
    pos=to_frame(bed_spin,VERTEX-bed_origin);
    axis=to_frame(bed_spin,NORMAL);
    mat3 m=mat3(MODELVIEW_MATRIX);
    to_view=mat3(normalize(m*rotate_q(bed_spin,vec3(1,0,0))),
                 normalize(m*rotate_q(bed_spin,vec3(0,1,0))),
                 normalize(m*rotate_q(bed_spin,vec3(0,0,1))));
    contact=close_to_glass(VERTEX,-1);
}

vec3 planar(sampler2D tex,vec3 p,vec3 w) {
    return texture(tex,p.zy).rgb*w.x+texture(tex,p.xz).rgb*w.y+texture(tex,p.xy).rgb*w.z;
}

void fragment() {
    vec3 n=normalize(axis);
    vec3 weights=n*n;
    weights*=weights;
    weights/=dot(weights,vec3(1.0));
    vec3 point=pos+phase;
    vec3 dark=planar(ash,point*0.68,weights);
    vec3 pale=planar(crust,point*vec3(0.54,0.82,0.54),weights);
    float value=dot(dark,vec3(0.34,0.51,0.15));
    float grey=dot(pale,vec3(0.34,0.51,0.15));
    float split=fract(sin(68.127*floor(UV.y+0.5)+phase.y)*12.371);
    float weather=smoothstep(-0.49,0.54,pos.y/bed_axes.y+0.33*n.y+value-0.31*split);
    float line=pos.y*19.0+pos.x*2.7+pos.z*6.31+phase.x+0.87*grey+value;
    float lamina=0.93+0.045*sin(line)+0.04*sin(2.26*line+value);
    float light=0.49+grey*0.42+value*0.88;
    vec3 albedo=bed_tint.rgb*mix(vec3(0.85,0.94,1.05),vec3(1.12,0.94,0.78),weather);
    albedo*=light*lamina*mix(0.82,1.12,split);
    vec3 dx=dFdx(VERTEX);
    vec3 dy=dFdy(VERTEX);
    vec3 plane=normalize(cross(dx,dy));
    plane*=sign(dot(plane,NORMAL));
    vec3 tex=point*1.04;
    vec2 h=(texture(relief,tex.zy).rg-0.5)*weights.x;
    vec2 v=(texture(relief,tex.xz).rg-0.5)*weights.y;
    vec2 j=(texture(relief,tex.xy).rg-0.5)*weights.z;
    vec3 grain=vec3(v.x+j.x,h.y+j.y,h.x+v.y);
    NORMAL=normalize(mix(NORMAL,plane,0.63)+to_view*grain*1.1);
    float seam=1.0-smoothstep(0.0,0.068,UV2.x);
    ALBEDO=max(vec3(0.0),albedo*contact*(1.0-0.16*seam));
    ROUGHNESS=0.97;
}
