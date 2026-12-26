shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

#include "res://shaders/astra/obsidian_contact.gdshaderinc"
uniform sampler2D crust : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief : filter_linear_mipmap,repeat_enable;
uniform sampler2D pore : filter_linear_mipmap,repeat_enable;
uniform vec3 phase;
uniform bool embers;
varying vec3 pos;
varying vec3 axis;
varying float contact;
varying float warm;
varying flat mat3 to_view;

void vertex() {
    pos=to_frame(bed_spin,VERTEX-bed_origin);
    axis=to_frame(bed_spin,NORMAL);
    mat3 m=mat3(MODELVIEW_MATRIX);
    to_view=mat3(normalize(m*rotate_q(bed_spin,vec3(1,0,0))),
                 normalize(m*rotate_q(bed_spin,vec3(0,1,0))),
                 normalize(m*rotate_q(bed_spin,vec3(0,0,1))));
    vec3 shaft=vec3(-0.49,0.79,0.35)*m;
    float reach=close_to_glass(VERTEX,-1);
    warm=(1.0-reach)*max(0.0,axis.y);
    contact=reach*(0.32+0.68*close_to_glass(VERTEX+normalize(shaft)*0.26,-1));
    float gap;
    contact*=close_to_bed(VERTEX,int(UV.x+0.5),gap);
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
    vec3 dark=planar(ash,point*0.39,weights);
    vec3 pale=planar(crust,point*vec3(0.3,0.55,0.37),weights);
    vec3 fleck=planar(pore,point*0.95,weights);
    float value=dot(dark,vec3(0.34,0.51,0.15));
    float grey=dot(pale,vec3(0.34,0.51,0.15));
    float split=fract(sin(68.127*floor(UV.y+0.5)+phase.y+2.18*floor(UV.x+0.5))*12.371);
    float weather=smoothstep(-0.07,0.36,pos.y/bed_axes.y+0.26*n.y+1.35*value+fleck.r*0.53-0.52*split-0.67);
    float line=(pos.y+0.121*pos.x+0.091*pos.z)*25.0+phase.x+0.87*grey+value+fleck.r*0.89;
    float lamina=0.95+0.046*sin(line)+0.036*sin(2.26*line+value);
    float light=mix(0.12+grey*1.69+value*1.02,0.10+grey*0.42+value*2.4,weather);
    vec3 albedo=bed_tint.rgb*mix(vec3(0.86,0.94,1.07),vec3(0.98,0.82,0.66),weather);
    albedo=mix(albedo,vec3(0.42,0.4,0.367),0.115*(1.0-weather));
    albedo*=light*lamina*mix(0.54,1.15,split)*(0.29+0.71*fleck.g+0.68*fleck.b);
    vec3 dx=dFdx(VERTEX);
    vec3 dy=dFdy(VERTEX);
    vec3 plane=normalize(cross(dx,dy));
    plane*=sign(dot(plane,NORMAL));
    vec3 tex=point*0.47;
    vec2 h=(texture(relief,tex.zy).rg-0.5)*weights.x;
    vec2 v=(texture(relief,tex.xz).rg-0.5)*weights.y;
    vec2 j=(texture(relief,tex.xy).rg-0.5)*weights.z;
    vec3 grain=vec3(v.x+j.x,h.y+j.y,h.x+v.y);
    NORMAL=normalize(mix(NORMAL,plane,0.45)+to_view*grain*1.58);
    float seam=1.0-smoothstep(0.0,0.04,UV2.x);
    ALBEDO=max(vec3(0.0),albedo*contact*(1.0-0.096*seam)*0.43);
    if (embers) EMISSION=vec3(0.134,0.029,0.003)*warm*light;
    ROUGHNESS=0.97;
}
