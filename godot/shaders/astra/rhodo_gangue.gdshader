shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D map_bed : repeat_disable, filter_linear;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

void bound(vec3 p, vec3 d, vec3 n, float h, inout vec4 hit) {
    float gap = h-dot(p,n);
    float rate = dot(d,n);
    if (rate>0.00001 && gap<hit.w*rate) hit = vec4(n,gap/rate);
}

vec4 prism(vec3 p,vec3 d,float height,vec2 eccentric) {
    // All six side planes and the six planes of the off-centre cap.
    vec4 hit = vec4(0.0,-1.0,0.0,16.0);
    if (d.y<0.0) hit.w = (-1.56-p.y)/d.y;
    vec2 side = vec2(0.8660254,0.5);
    for (int i=0; i<6; i++) {
        float skew = dot(side,eccentric);
        float rate = (0.8660254-skew)/1.31;
        bound(p,d,vec3(side.x,0.0,side.y),0.8660254,hit);
        bound(p,d,vec3(side.x,rate,side.y),height*rate+skew,hit);
        side = 0.5*side+0.8660254*vec2(-side.y,side.x);
    }
    return vec4(normalize(hit.xyz),max(0.001,hit.w));
}

vec4 spar(vec3 p,vec3 d) {
    mat3 g = transpose(inverse(mat3(vec3(1.0,0.406,0.0),vec3(0.0,1.16,0.35),vec3(0.35,0.0,1.0))));
    vec3 rate = d*g;
    vec3 levels = (1.0-sign(rate)*(p*g))/max(abs(rate),vec3(0.00001));
    float t = lo(levels);
    vec3 n = levels.x<=t ? g[0]*sign(rate.x) : (levels.y<=t ? g[1]*sign(rate.y) : g[2]*sign(rate.z));
    return vec4(normalize(n),max(0.001,t));
}

void fragment() {
    vec4 bed = texture(map_bed,site.xz*0.3125+0.5);
    bool red = COLOR.b>0.5;
    float height = clamp(cell.y/cell.w,0.0,1.0);
    float contact = 0.34+0.66*smoothstep(-0.027,0.047,site.y-bed.x);
    contact *= 0.47+0.53*smoothstep(-0.02,0.17,bed.w-site.y);
    vec3 n = normalize(NORMAL*frame);
    vec3 v = normalize(VIEW*frame);
    float ior = red ? 1.68 : 1.54;
    vec3 d = refract(-v,n,1.0/ior);
    vec3 p = cell.xyz*0.99994;
    vec4 hit = red ? spar(p,d) : prism(p,d,cell.w,UV);
    vec3 far = p+d*hit.w;
    vec3 inside = frame*reflect(d,hit.xyz);
    float key = clamp(0.48+dot(NORMAL,vec3(-0.36,0.38,0.13)),0.0,1.0);
    float sky = clamp(0.44+dot(inside,vec3(-0.22,0.37,0.13)),0.0,1.0);
    vec3 silk = texture(mist,(0.5*(p+far)).xy*0.211+far.z*vec2(-0.14,0.17)+COLOR.g).rgb;
    float depth = hit.w*(0.43+0.48*silk.r);
    float fog = (1.0-exp2(-depth))*(0.49+0.51*silk.g);
    vec3 absorption = red ? vec3(0.43,2.26,1.41) : vec3(0.42,0.33,0.29);
    vec3 filter_v = exp2(-absorption*depth);
    vec3 shade = mix(vec3(0.39,0.47,0.61),vec3(0.86,0.79,0.73),COLOR.r);
    if (red) shade = mix(vec3(0.81,0.047,0.11),vec3(0.89,0.23,0.28),COLOR.r);
    float tip = smoothstep(0.04,0.94,height);
    vec3 bank = bank_light(normalize(frame*reflect(-v,n)+studio_normal(site)*0.63));
    float fresnel = pow(1.0-clamp(dot(n,v),0.0,1.0),4.0);
    vec3 body = (0.024+0.27*sky*sky)*filter_v*(0.31+0.69*tip);
    body += shade*fog*(0.041+0.36*key+0.33*sky);
    if (!red) {
        float root = (1.0-tip)*(0.43+0.57*fog);
        body += vec3(0.71,0.79,0.92)*((0.063+0.16*key)*tip*silk.r+0.076*root);
        body += vec3(0.79,0.9,1.0)*0.086*filter_v*smoothstep(0.48,0.81,sky)*tip;
    }
    vec3 silver = bank*(0.013+0.024*fresnel)+vec3(0.89,0.94,1.0)*(0.081*fresnel+silk.b*0.05);
    ALBEDO = contact*(body+silver);
}
