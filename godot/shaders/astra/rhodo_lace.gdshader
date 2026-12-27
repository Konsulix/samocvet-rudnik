shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D map_bed : repeat_disable, filter_linear;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform vec4 buds[4];
uniform vec2 lean;
uniform vec2 shift;
uniform float grade;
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

// Clip against the far envelope of the four slightly inclined columns.
float tube(vec2 rel, vec2 d, float r, float k) {
    float x = dot(rel,d);
    float det = x*x-k*(dot(rel,rel)-r*r);
    return det<0.0 ? 0.0 : (sqrt(det)-x)/k;
}

float chord(vec3 p, vec3 d) {
    float wall = d.z>0.0 ? 0.29 : 0.29-cell.w;
    float slab = (wall-p.z)*sign(d.z)/max(0.0001,abs(d.z));
    vec2 xy = p.xy-lean*(0.29-p.z);
    vec2 dir = d.xy+lean*d.z;
    float k = max(0.00001,dot(dir,dir));
    float a = tube(xy-buds[0].xy,dir,buds[0].z+0.038,k);
    float b = tube(xy-buds[1].xy,dir,buds[1].z+0.038,k);
    float c = tube(xy-buds[2].xy,dir,buds[2].z+0.038,k);
    float e = tube(xy-buds[3].xy,dir,buds[3].z+0.038,k);
    return max(0.028,min(slab,max(max(a,b),max(c,e))));
}

float union_level(float a,float b,float width) {
    float h = max(0.0,width-abs(a-b));
    return min(a,b)-h*h*0.25/width;
}

float lobe(vec2 xy,vec4 axis) {
    vec2 v = xy-axis.xy;
    float r = length(v);
    float a = atan(v.y,v.x+0.000001);
    float t = a*7.0+axis.w;
    return r*(1.0+0.032*sin(t)+0.029*sin(3.0*a-1.6*axis.w)+0.011*sin(16.0*a+axis.w))-axis.z;
}

// Eras of Mn-rich solution and nearly colourless carbonate. The same
// stratum can start as four eyes and become one scalloped front.
vec4 deposit(vec3 p, float lod, float fine) {
    vec2 section = p.xy-lean*(0.29-p.z);
    vec3 silk = textureLod(mist,section*0.31+shift+vec2(0.079,-0.051)*p.z,lod+1.6).rgb;
    vec3 fleck = textureLod(mist,section.yx*0.77-shift+vec2(0.1,0.07)*p.z,lod).rgb;
    vec2 xy = section+0.047*(silk.rg-0.5)+0.009*(fleck.rg-0.5);
    float a = union_level(lobe(xy,buds[0]),lobe(xy,buds[1]),0.049);
    float b = union_level(lobe(xy,buds[2]),lobe(xy,buds[3]),0.036);
    float distance = -union_level(a,b,0.081)+0.033*(silk.r-0.49)+0.008*(fleck.g-0.42);
    float time = distance*(4.44+1.28*shift.y)+0.064*sin(distance*36.0+shift.x*TAU);
    float tone = 0.5+0.5*cos(6.283185*(time+0.29));
    float wide = abs(fract(time+0.50)-0.50);
    float thin = abs(fract(time+0.24)-0.50);
    float hair = abs(fract(time+0.12)-0.50);
    float trace = 0.035*silk.g+0.027*fleck.g;
    float alabaster = 1.0-smoothstep(0.027+trace,0.087+trace+fine,wide);
    alabaster += (1.0-smoothstep(0.008,0.037+fine,thin))*(0.43+0.54*silk.g);
    alabaster += (1.0-smoothstep(0.0,0.021+fine,hair))*0.46;
    float filament = 0.5+0.5*sin(6.283185*(time*6.6+0.13*fleck.g));
    float salt = clamp(alabaster+0.092*filament*silk.g+0.071*fleck.b,0.0,1.0);
    float pigment = smoothstep(0.0,1.18,0.39*(1.0-tone)+0.31*silk.r+0.24*fleck.g+distance*0.61);
    vec3 rose = mix(vec3(0.74,0.052,0.109),vec3(0.51,0.009,0.043),grade);
    vec3 manganese = mix(rose,vec3(1.0,0.32,0.335),pigment);
    manganese *= 0.61+0.48*tone+0.21*fleck.r;
    vec3 calcium = vec3(1.0,0.814,0.734)*(0.81+0.29*silk.g);
    vec3 albedo = mix(manganese,calcium,salt);
    return vec4(albedo,3.8+3.1*pigment+28.0*salt);
}

void fragment() {
    vec3 p = cell.xyz;
    vec3 v = normalize(VIEW*frame);
    vec3 n = normalize(NORMAL*frame);
    float wear = COLOR.r;
    vec2 uv = p.xy*0.49+shift;
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    float lod = clamp(log2(209.0*pixel),0.0,3.0);
    vec3 dust = texture(skin,uv+p.z*vec2(0.25,0.19)).rgb;
    vec3 veil = texture(mist,uv*1.14-vec2(0.15,0.21)*p.z).rgb;
    n = normalize(n+(vec3(dust.xy-0.502,0.0)+vec3(veil.gb,veil.r)*0.18)*(0.014+0.46*wear));
    vec3 d = refract(-v,n,0.613);
    float length_v = chord(p,d);
    float gain = 1.0;
    vec3 body = vec3(0);
    // Quadratic steps resolve the thin translucent polish. Later samples
    // are further apart as the cloudy stone approaches optical density.
    for (int i=0; i<5; i++) {
        float a = float(i)*0.2;
        float b = a+0.2;
        float dx = (b*b-a*a)*length_v;
        float reach = a*a*length_v+dx*0.33;
        vec4 coat = deposit(p+d*reach,lod+0.32*float(i),min(0.06,2.1*pixel));
        float transmission = exp2(-dx*coat.w);
        body += (gain*(1.0-transmission))*coat.rgb;
        gain *= transmission;
    }
    vec3 face = frame*n;
    vec3 r = frame*reflect(-v,n);
    float sky = clamp(0.53+0.41*face.y-0.21*face.x+0.19*face.z,0.0,1.0);
    float scatter = clamp(0.58+0.18*(frame*p).y-0.21*(frame*p).x,0.18,1.0);
    vec3 ruby = mix(vec3(0.93,0.084,0.17),vec3(0.44,0.027,0.046),grade);
    body += gain*mix(ruby,body,0.31)*scatter;
    body *= mix(0.14+0.44*sky+0.11*scatter,0.26+0.76*sky,wear);
    vec3 raw = mix(vec3(0.24,0.052,0.046),vec3(0.75,0.291,0.21),veil.r);
    body = mix(body,raw*(0.21+0.51*sky+0.25*veil.g),wear*0.72);
    vec3 bank = bank_light(normalize(r+0.68*frame*p));
    float rim = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 shine = bank*(0.034+0.095*rim)*(1.0-0.86*wear);
    shine += vec3(0.77,0.84,0.93)*(rim*0.13+0.031*veil.b)*(1.0-0.43*wear);
    float height = site.y-texture(map_bed,site.xz*0.3125+0.5).y;
    ALBEDO = (body+shine)*(0.32+0.68*smoothstep(-0.02,0.23,height));
}
