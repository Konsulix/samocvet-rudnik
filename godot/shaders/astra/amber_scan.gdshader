shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/amber_optics.gdshaderinc"
#include "res://shaders/astra/amber_volume.gdshaderinc"

uniform float pitch;

// Unsigned distance to the actual OBJ surface, in voxels. Open wings and
// petals have two sides. The colour at a hit follows the nearest UV sample.
vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    visible = path;
    vec3 o = transpose(attitude)*(p-anchor)/size;
    vec3 d = transpose(attitude)*ray;
    vec3 dx = 0.5/extent;
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),d))/max(vec3(0.00001),abs(d));
    vec3 a = (-extent-o)*inv;
    vec3 b = (extent-o)*inv;
    vec3 low = min(a,b);
    vec3 high = max(a,b);
    float t = max(0.0,max(low.x,max(low.y,low.z)));
    float limit = min(path/size,min(high.x,min(high.y,high.z)));
    float pixel = clamp(length(fwidth(o-d*dot(o,d)))*0.43/pitch,0.06,1.1);
    float nearest = 50.0;
    float picked = limit;
    for (int i=0; i<26; ++i) {
        if (t>limit) break;
        float dist = textureLod(amber_fossil,0.5+(o+d*t)*dx,0.0).r*(255.0/12.0);
        if (dist<nearest) {
            nearest=dist;
            picked=t;
        }
        if (dist<0.585) break;
        t += pitch*max(0.39,dist-0.41);
    }
    float alpha = 1.0-smoothstep(0.51,0.742+0.46*pixel,nearest);
    if (alpha<=0.0) return color;
    float depth = picked*size;
    vec3 uvw = 0.5+(o+d*picked)*dx;
    // Take the distance derivative just outside an unsigned shell. At
    // the midplane of a membrane the two gradients would cancel.
    vec3 n = gradient(uvw-d*dx*pitch*0.68,dx);
    n = normalize(n-0.15*d);
    vec3 normal = frame*attitude*n;
    vec3 sight = frame*attitude*d;
    vec3 key = normalize(vec3(-0.49,0.74,0.51));
    vec3 fill = normalize(vec3(0.57,-0.43,0.71));
    float light = max(0.0,dot(key,normal));
    float bounce = max(0.0,dot(fill,normal));
    float edge = 1.0-clamp(-dot(d,n),0.0,1.0);
    float glint = pow(max(0.0,dot(reflect(sight,normal),key)),24.0);
    vec3 stain = textureLod(amber_fossil,uvw,0.0).gba;
    vec3 pigment = pow(max(stain,vec3(0.001)),vec3(2.07));
    vec3 body = pigment*(0.47+1.23*light+0.43*bounce);
    body += (0.092*glint+0.046*edge*edge)*vec3(1.0,0.85,0.53);
    vec3 attenuation = exp(-dye*depth*0.49);
    body *= mix(attenuation,sqrt(attenuation),0.32);
    body += vec3(0.016,0.005,0.001)*(1.0-attenuation);
    if (alpha>0.42) visible=depth;
    return mix(color,body,alpha*(0.988-0.12*mist));
}

#include "res://shaders/astra/amber_resin.gdshaderinc"
