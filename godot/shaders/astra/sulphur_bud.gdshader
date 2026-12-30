shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"

uniform vec3 tint;
uniform vec4 slopes;
varying vec3 site;
varying vec3 cell;
varying flat mat3 axes;

void vertex() {
    site = VERTEX;
    cell = CUSTOM0.xyz;
    mat3 m = mat3(MODELVIEW_MATRIX);
    axes = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

void fragment() {
    if (grow_on>0.5 && (grow_h < -999.0 || site.y>grow_h)) discard;
    vec3 n = normalize(NORMAL);
    vec3 d = transpose(axes)*refract(-VIEW,n,0.548);
    vec3 p = cell*slopes.xyz;
    vec3 v = d*slopes.xyz;
    vec4 x = vec4(1,1,-1,-1);
    vec4 z = vec4(1,-1,1,-1);
    vec4 a = p.x*x+vec4(p.y)+p.z*z;
    vec4 b = v.x*x+vec4(v.y)+v.z*z;
    vec4 exit_t = (1.0-a*sign(b))/max(abs(b),vec4(0.0001));
    float chord = max(0.001,min(min(exit_t.x,exit_t.y),min(exit_t.z,exit_t.w)));
    vec3 mid = cell+0.5*d*chord;
    vec3 drop = exp(-vec3(0.21,0.98-tint.g,4.76)*chord);
    float edge = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.0);
    vec3 r = reflect(-VIEW,n);
    float sky = clamp(0.64+0.58*r.y,0.04,1.0);
    float lamp = max(0.0,dot(r,normalize(vec3(-0.49,0.84,0.23))));
    vec3 gloss = vec3(0.89,0.95,1.0)*(pow(lamp,19.0)+0.25*edge+0.061*COLOR.b);
    if (irid_area>=0.9999) gloss += rainbow(vec2(0),cell.xy,dot(n,VIEW),COLOR.rgb,COLOR.r,0.39);
    vec3 light = mix(drop*(0.11+0.82*sky),tint*sqrt(drop),0.26+0.19*n.y);
    light *= smoothstep(-1.34,0.17,mid.y*slopes.y);
    ALBEDO = light+gloss+sprout_light(site,edge,-d);
}
