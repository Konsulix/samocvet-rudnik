shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/hauyne_ray.gdshaderinc"
#include "res://shaders/astra/hauyne_lights.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"

varying vec3 site;
varying vec3 eye;
varying vec3 outward;
varying flat int stone;
varying flat mat3 basis;

void vertex() {
    site = VERTEX;
    outward = NORMAL;
    stone = int(UV2.x+0.5);
    eye = transpose(mat3(MODELVIEW_MATRIX))*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

void fragment() {
    if (grow_on>0.5 && (grow_h < -999.0 || site.y>grow_h)) discard;
    vec3 n = normalize(outward);
    vec3 v = normalize(eye);
    vec4 core = grain_center[stone];
    vec4 q = rotation_q[stone];
    vec4 inv = vec4(-q.xyz,q.w);
    vec3 ray = refract(-v,n,1.0/INDEX);
    vec3 p = turn(inv,(site-core.xyz)/core.w);
    vec3 d = turn(inv,ray);
    vec4 hit = boundary(p,d,stone);
    vec3 exit_dir = dot(d,hit.xyz)<CRITICAL ? reflect(d,hit.xyz) : refract(d,-hit.xyz,INDEX);
    vec3 through = light_field(basis*turn(q,exit_dir),0.11);
    through /= 1.0+greatest(through)*0.63;
    vec3 mid = p+d*hit.w*0.49;
    vec4 silt = texture(field,mid.xy*0.35+mid.z*0.21+COLOR.a);
    float path = hit.w*density*(0.62+0.83*silt.b);
    vec3 trans = exp(-vec3(3.43,1.49,0.57)*path);
    vec3 color = (through+vec3(0.03,0.29,0.72)*(0.18+0.29*silt.a))*trans;
    float nv = clamp(dot(n,v),0.0,1.0);
    float edge = (1.0-nv)*(1.0-nv);
    vec3 spec = light_field(basis*reflect(-v,n),0.055);
    color += spec*(0.041+0.23*edge)/(1.0+greatest(spec)*0.51);
    if (irid_area>0.9999) color += rainbow(vec2(0),UV,nv,silt.bgr,COLOR.a,0.12);
    ALBEDO = color+sprout_light(site,edge,-ray);
}
