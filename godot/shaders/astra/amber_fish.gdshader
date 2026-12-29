shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/amber_optics.gdshaderinc"
#include "res://shaders/astra/amber_volume.gdshaderinc"

// The scales preserve an oblique, silvered parting in the resin. Their
// dip changes along the spine. On turning the piece the return from that
// layer sweeps across the older, fully articulated mineral cast behind it.
uniform float dip;

vec3 fish_coord(vec3 p) {
    return p + vec3(0.0,flex)*(p.x*p.x-0.18);
}

vec3 fish_normal(vec3 tex, vec3 dx, float x, vec2 channel) {
    vec3 eps = 0.64 / vec3(textureSize(amber_fossil,0));
    vec3 h = vec3(eps.x,0,0);
    vec3 v = vec3(0,eps.y,0);
    vec3 w = vec3(0,0,eps.z);
    vec3 n = vec3(
        dot(channel,textureLod(amber_fossil,tex+h,0.0).rg - textureLod(amber_fossil,tex-h,0.0).rg),
        dot(channel,textureLod(amber_fossil,tex+v,0.0).rg - textureLod(amber_fossil,tex-v,0.0).rg),
        dot(channel,textureLod(amber_fossil,tex+w,0.0).rg - textureLod(amber_fossil,tex-w,0.0).rg));
    n = n*dx/eps;
    n.x += 2.0*x*dot(flex,n.yz);
    return normalize(n+vec3(0,0,0.0001));
}

// RG are two independent signed distances. Once the outer surface is
// reached only the inner distance limits subsequent steps, and vice versa.
vec2 cast_fish(vec3 o, vec3 d, vec3 dx, float limit, out vec2 times) {
    vec3 box = extent+vec3(0.0,abs(flex))*1.13;
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),d)) / max(abs(d),vec3(0.00001));
    vec3 a = (-box-o)*inv;
    vec3 b = (box-o)*inv;
    vec3 low = min(a,b);
    vec3 high = max(a,b);
    float t = max(0.0,max(low.x,max(low.y,low.z)));
    float finish = min(limit,min(high.x,min(high.y,high.z)));
    vec2 nearest = vec2(1.0);
    times = vec2(limit);
    for (int i=0; i<21; i++) {
        if (t>finish) { break; }
        vec3 q = fish_coord(o+d*t);
        vec2 dist = textureLod(amber_fossil,0.5+q*dx,0.0).rg*(255.0/1024.0)-0.0625;
        if (nearest.x>0.0004 && dist.x<nearest.x) {
            nearest.x=dist.x;
            times.x=t;
        }
        if (nearest.y>0.0004 && dist.y<nearest.y) {
            nearest.y=dist.y;
            times.y=t;
        }
        vec2 stride = mix(vec2(9.0),dist,step(vec2(0.0004),nearest));
        float step_size = min(stride.x,stride.y);
        if (step_size>1.0) { break; }
        t += max(0.0071,0.918*step_size);
    }
    return nearest;
}

vec3 fossil_bone(vec3 q, vec3 d, vec3 n, float value, float depth) {
    vec3 normal = frame*attitude*n;
    vec3 ray = frame*attitude*d;
    vec3 key = normalize(vec3(-0.49,0.74,0.47));
    float light = max(0.0,dot(key,normal));
    float glint = pow(max(0.0,dot(key,reflect(ray,normal))),17.0);
    float facing = clamp(-dot(n,d),0.0,1.0);
    vec3 fields_at = textureLod(fields,q.xy*1.6+q.z+offset,1.35).gba;
    float mineral = smoothstep(0.28,0.91,0.54*value+0.41*fields_at.x+0.27*fields_at.z);
    vec3 bone = mix(vec3(0.064,0.029,0.011),vec3(0.91,0.74,0.51),mineral*mineral);
    bone *= 0.068+1.12*light*light+0.145*facing;
    bone += vec3(0.77,0.67,0.41)*glint*mineral;
    return bone*exp(-dye*depth*0.56);
}

vec4 silvered_skin(vec3 q, vec3 d, vec3 n, float pigment, float depth, float pixel, out float sweep) {
    float lod = clamp(log2(660.0*pixel),0.0,5.0);
    vec3 speckle = textureLod(fields,q.xy*0.69+q.z*0.23+offset,lod).rgb-0.5;
    vec3 fleck = textureLod(fields,q.xy*2.013+q.z*0.35+offset.yx,lod+0.61).gba-0.5;
    float fin = smoothstep(0.365,0.462,pigment)*(1.0-smoothstep(0.66,0.79,pigment));
    float membrane = fin*smoothstep(0.478,0.615,pigment);
    float face = smoothstep(0.407,0.525,q.x-0.28*q.y);
    float belly = q.y-0.043-0.072*q.x*q.x+0.022*sin(q.x*6.0);
    float fine = 1.0-smoothstep(0.011,0.031,pixel);
    // Offset rows of overlapping scales. Their curved trailing edges
    // scatter the moving band of light over several neighbouring rows.
    float row = belly*32.0+0.19*speckle.y+0.085*fleck.z;
    float v = fract(row)-0.5;
    float u = q.x*25.8+0.5*floor(row)-1.54*v*v+0.132*speckle.x+0.081*fleck.y;
    float plate = fract(u);
    float lip = smoothstep(0.78,1.0,plate);
    float pearl = shine(plate-0.73,0.036,0.123);
    float scaled = (1.0-fin)*(1.0-face)*fine*(1.0-0.66*smoothstep(0.09,0.29,-belly));
    float silver = (plate-0.5)*scaled;
    vec3 axis = frame*attitude*vec3(1,0,0);
    float approach = mix(axis.z,-d.x,0.31)-dip;
    float orientation = tint<0.5 ? 1.0 : -1.0;
    float angle = (q.x+0.57*q.y+0.046*sin(17.0*q.y+q.x*5.0))*orientation;
    angle += 2.65*approach+0.165*silver+0.26*speckle.x+0.15*speckle.z+0.124*fleck.x;
    sweep = smoothstep(-0.183,0.121,angle);
    float flash = shine(angle-0.034,0.009,0.076);
    vec3 normal = frame*attitude*normalize(n+vec3(0.19*silver,-v*0.22*scaled,0)+0.14*speckle+0.067*fleck);
    vec3 ray = frame*attitude*d;
    vec3 r = reflect(ray,normal);
    vec3 key = normalize(vec3(-0.49,0.71,0.54));
    float light = max(0.0,dot(normal,key));
    float under = max(0.0,dot(normal,normalize(vec3(0.29,-0.83,0.47))));
    float glint = pow(max(0.0,dot(r,key)),26.0);
    float rim = pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
    vec3 tone = mix(vec3(0.017,0.146,0.205),vec3(0.17,0.125,0.059),fract(tint*2.0));
    vec3 flank = mix(tone,vec3(0.71,0.67,0.54),smoothstep(-0.022,0.27,-belly+speckle.x*0.09));
    float bars = sin(q.x*36.0-abs(belly)*8.0+speckle.r*3.1+fleck.y);
    float dorsal = smoothstep(-0.092,0.212,belly-speckle.x*0.076);
    flank *= 1.0-(0.39+0.28*bars)*dorsal;
    flank *= 1.0-0.58*shine(belly+speckle.x*0.011,0.009,0.014)*(1.0-face);
    flank *= (1.0-0.37*lip*scaled)*(0.95+0.23*speckle.b+0.27*speckle.g+0.31*fleck.r);
    float flank_line = shine(belly-0.013*sin(q.x*4.5),0.002,0.006);
    flank += vec3(0.71,0.81,0.84)*(0.092*pearl*scaled+0.17*flank_line)*(0.48+light);
    vec3 gill = mix(tone*0.26,vec3(0.47,0.417,0.289),smoothstep(-0.035,0.171,-belly+speckle.x*0.061));
    gill *= 0.74+0.56*speckle.r+0.69*fleck.b;
    gill *= 1.0-0.74*smoothstep(0.255,0.333,pigment);
    vec3 base = mix(flank,gill,face);
    base = mix(base,mix(vec3(0.093,0.042,0.013),vec3(0.553,0.237,0.073),membrane),fin);
    // Fine rays fan from a common joint on the nearer flank. Even where
    // two rays merge in the volume, the bronze striae remain distinct.
    float paired = fin*smoothstep(0.15,0.192,abs(q.z))*smoothstep(-0.219,-0.165,q.y);
    float fin_radial = atan(q.y+0.047,0.468-q.x);
    if (q.x< -0.622) fin_radial = atan(q.y-0.053,-q.x-0.588)*0.63;
    else if (q.y>0.14) fin_radial = q.x+q.y*0.56;
    else if (q.y< -0.19) fin_radial = q.x-q.y*0.54;
    float striae = 0.5+0.5*sin(107.0*fin_radial+fleck.g*0.44);
    base *= 1.0-0.59*striae*fin*fine;
    base += vec3(0.21,0.11,0.044)*fin*(1.0-striae)*fine;
    base += paired*vec3(0.25,0.15,0.071)*(0.32+0.67*striae*fine);
    vec3 body = base*(0.17+light+0.42*under);
    body += mix(vec3(0.51,0.74,0.77),vec3(0.99,0.64,0.21),fract(2.0*tint))
            *(glint*0.87+0.13*rim+0.17*max(0.0,silver))*(1.0-0.69*fin);
    vec2 iris_at = (q.xy-vec2(0.747,0.085))*vec2(1.0,1.11);
    float eye = length(iris_at);
    if (eye<0.058) {
        float pupil = 1.0-smoothstep(0.028,0.034,length(iris_at-vec2(0.006,0.003)));
        float iris = smoothstep(0.0,0.014,0.058-eye);
        float fiber = sin(atan(iris_at.x,iris_at.y+0.0001)*37.0+eye*95.0);
        float wash = (0.32+0.33*light+0.14*fiber+0.47*fleck.r-iris_at.y*4.8);
        vec3 pupil_color = mix(vec3(0.56,0.332,0.094)*wash,vec3(0.005,0.012,0.014),pupil);
        float fleck_eye = 1.0-smoothstep(0.002,0.008,length(iris_at-vec2(-0.006,0.016)));
        body = mix(body,pupil_color+vec3(1.12)*(glint+fleck_eye*0.54),iris);
    }
    body += vec3(1.02,0.86,0.52)*flash*(0.13+0.47*light+silver*0.49);
    return vec4(body*exp(-dye*depth*0.59),0.99-0.45*membrane-0.09*paired);
}

vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    vec3 o = transpose(attitude)*(p-anchor)/size;
    vec3 d = transpose(attitude)*ray;
    vec3 dx = 0.5/extent;
    float pixel = clamp(length(fwidth(o-d*dot(o,d)))*0.61,0.0006,0.035);
    vec2 t;
    vec2 dist = cast_fish(o,d,dx,path/size,t);
    vec2 alpha = 1.0-smoothstep(vec2(0.0003),vec2(0.0015+0.83*pixel),dist);
    vec3 under = color*(1.0-0.32*(1.0-smoothstep(0.0,0.047,dist.x)));
    visible = path;
    if (alpha.x>0.0) {
        vec3 q = fish_coord(o+d*t.x);
        vec3 uvw = 0.5+q*dx;
        vec3 n = fish_normal(uvw,dx,q.x,vec2(1.0,0.0));
        float value = textureLod(amber_fossil,uvw,0.0).a;
        under = mix(under,fossil_bone(q,d,n,value,t.x*size),alpha.x);
        visible = t.x*size;
    }
    if (alpha.y>0.0) {
        vec3 q = fish_coord(o+d*t.y);
        vec3 uvw = 0.5+q*dx;
        vec3 n = fish_normal(uvw,dx,q.x,vec2(0.0,1.0));
        float pigment = textureLod(amber_fossil,uvw,0.0).b;
        float sweep;
        vec4 young = silvered_skin(q,d,n,pigment,t.y*size,pixel,sweep);
        float ghost = 0.041+0.081*pow(1.0-clamp(-dot(d,n),0.0,1.0),2.0);
        float amount = young.a*alpha.y*mix(ghost,1.0,sweep);
        under = mix(under,young.rgb,amount);
        if (amount>0.5) { visible = min(visible,t.y*size); }
    }
    return mix(under,color,0.019+0.018*min(visible,1.0)+0.26*mist);
}

#include "res://shaders/astra/amber_resin.gdshaderinc"
