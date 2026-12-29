shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/amber_optics.gdshaderinc"
#include "res://shaders/astra/amber_volume.gdshaderinc"
#include "res://shaders/astra/amber_trace.gdshaderinc"

vec3 stag(vec3 q, vec3 d, vec3 n, vec3 mat, float pixel) {
    vec3 light = normalize(vec3(-0.49,0.72,0.48));
    vec3 edge = normalize(vec3(0.61,0.46,-0.57));
    float lod = clamp(log2(900.0*pixel),0.0,5.0);
    vec3 texture_at = textureLod(fields,q.xy*0.68+q.z*0.29+offset,lod).gba-0.5;
    float plate = smoothstep(0.12,0.32,mat.b);
    float twig = smoothstep(0.42,0.66,mat.b);
    float leaf = smoothstep(0.72,0.99,mat.b);
    float cuticle = plate*(1.0-twig);
    vec3 normal = frame * attitude * normalize(n+texture_at*vec3(0.21,0.19,0.14));
    vec3 ray = frame * attitude * d;
    vec3 r = reflect(ray,normal);
    float key = max(0.0,dot(normal,light));
    float rim = pow(1.0-clamp(-dot(d,n),0.0,1.0),2.1);
    float back = max(0.0,dot(normal,edge));
    float glint = pow(max(0.0,dot(r,light)),23.0);
    float flash = pow(max(0.0,dot(r,normalize(vec3(0.58,0.41,0.71)))),12.0);
    // Warm lacquer at the lip of each plate, a cool structural colour
    // inside it. Grooves and punctures follow the curvature of the case.
    float row = (abs(q.x)-0.119)/(1.0+0.28*(q.y+0.562));
    vec2 groove = vec2(row*32.1,q.y*34.0);
    float ridge = cos(groove.x*6.283-1.6);
    float pit = length(fract(groove+vec2(0.24,texture_at.y*0.32))-0.5);
    float detail = (1.0-smoothstep(0.007,0.022,pixel))*smoothstep(0.23,0.35,-q.y)*smoothstep(0.04,0.12,q.z);
    float hole = (1.0-smoothstep(0.068,0.219,pit))*detail;
    float stripe = 0.21*ridge*detail-0.62*hole;
    float change = smoothstep(0.32,0.82,tint+0.39*rim+0.23*texture_at.x);
    vec3 bronze = vec3(0.35,0.178,0.036);
    vec3 shell = mix(vec3(0.013,0.179,0.226),bronze,change);
    shell *= (1.0+stripe+0.43*texture_at.y);
    vec3 base = mix(vec3(0.059,0.041,0.023),shell,cuticle);
    base = mix(base,vec3(0.23,0.092,0.021),twig);
    // Rust first marks the leaf margins. Different sap flows capture a
    // different amount of autumn colour in the two sprays.
    float russet = smoothstep(0.74,1.16,tint+texture_at.x*0.67+q.x*0.24);
    vec3 canopy = mix(vec3(0.113,0.254,0.036),vec3(0.46,0.156,0.024),russet);
    base = mix(base,canopy,leaf);
    float wash = (0.32+0.88*mat.r)*(0.81+0.41*mat.r+texture_at.z);
    vec3 body = base*wash*(0.16+key+0.39*back);
    body += mix(vec3(0.52,0.29,0.065),vec3(0.061,0.41,0.47),1.0-change)
            *(0.33*key*key+0.23*rim)*cuticle;
    body += vec3(0.351,0.201,0.044)*leaf*(0.26+back)*mat.r;
    body += vec3(0.53,0.31,0.072)*leaf*max(0.0,mat.r-0.62)*(0.42+key);
    body += vec3(0.97,0.81,0.57)*mat.g*(0.49*glint+0.29*flash+0.14*rim+0.15*back*back);
    body += studio(r,0.095)*mat.g*(0.063+0.11*rim)*(1.0-hole);
    return body;
}

vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    vec3 o = transpose(attitude)*(p-anchor)/size;
    vec3 d = transpose(attitude)*ray;
    vec3 dx = 0.5/extent;
    float pixel = footprint(o,d);
    float t;
    float dist = intercept(o,d,bounds(o,d,path/size),dx,t);
    float coverage = 1.0-smoothstep(0.0004,0.81*pixel+0.0013,dist);
    vec3 under = color*(1.0-0.139*(1.0-smoothstep(0.0,0.088,dist)));
    visible = path;
    if (coverage>0.0) {
        vec3 q = warped(o+d*t);
        vec3 uvw = 0.5+q*dx;
        vec3 n = to_normal(gradient(uvw,dx),q);
        vec3 mat = textureLod(amber_fossil,uvw,0.0).gba;
        vec3 body = stag(q,d,n,mat,pixel);
        visible = t*size;
        body *= exp(-dye*visible*0.62);
        under = mix(under,body,coverage);
    }
    return mix(under,color,0.014+0.018*min(visible,1.0)+0.29*mist);
}

#include "res://shaders/astra/amber_resin.gdshaderinc"
