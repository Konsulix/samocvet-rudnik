shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_ray.gdshaderinc"
#include "hauyne_basalt.gdshaderinc"
#include "hauyne_contact.gdshaderinc"
#include "hauyne_flame.gdshaderinc"

uniform int zone;
uniform float hue;
uniform float slope;

varying vec3 place;
varying vec3 outer;
varying vec3 to_camera;
varying flat int stone;
varying flat mat3 basis;

void vertex() {
    place = VERTEX;
    outer = NORMAL;
    stone = int(UV2.x+0.5);
    mat3 mv = mat3(MODELVIEW_MATRIX);
    to_camera = transpose(mv)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

float pane(vec3 d, vec3 axis, vec2 extent, float blur) {
    vec3 u = normalize(cross(vec3(0,1,0),axis));
    vec2 h = abs(vec2(dot(u,d),dot(cross(axis,u),d))) - extent*dot(axis,d);
    return 1.0-smoothstep(-blur,blur,max(h.x,h.y));
}

// Narrow studio strips break into coloured shards at the internal faces.
vec3 light_field(vec3 d, float blur) {
    float altitude = clamp(0.52+d.y*0.69,0.0,1.0);
    vec3 env = mix(vec3(0.006,0.009,0.016),vec3(0.37,0.44,0.58),altitude*altitude);
    env += vec3(0.09,0.12,0.24)*exp(-abs(d.y-0.09)*7.0);
    float key = pane(d,normalize(vec3(-0.74,0.72,0.44)),vec2(0.35,0.118),blur);
    float strip = pane(d,normalize(vec3(0.97,0.11,0.32)),vec2(0.058,0.48),blur);
    float skylight = pane(d,normalize(vec3(0.03,1,-0.35)),vec2(0.47,0.051),blur);
    float fill = pane(d,normalize(vec3(-0.58,0.26,-0.81)),vec2(0.19,0.43),blur+0.068);
    env += vec3(1.0,0.97,0.89)*(6.6*key+4.3*skylight);
    env += vec3(0.72,0.89,1.0)*(5.7*strip+2.9*fill);
    return env;
}

vec3 fractures(vec3 p, vec3 d, float length_in, vec3 axis, float level, float wear, float shift, vec3 absorb) {
    float t = (level-dot(p,axis))/(dot(d,axis)+0.00001);
    if (t<=0.0 || t>=length_in) return vec3(0);
    vec3 q = p+t*d;
    vec3 u = normalize(cross(axis,vec3(0.17,0.9,-0.41)));
    vec2 h = vec2(dot(q,u),dot(q,cross(axis,u)));
    vec4 vein = texture(field,h*0.61+shift);
    float crack = vein.a*(0.43+0.76*vein.b)*smoothstep(0.0,0.08,min(t,length_in-t));
    float spec = 1.2-abs(dot(d,axis));
    vec3 transmission = exp(-t*absorb);
    return vec3(0.49,0.74,0.89)*crack*wear*transmission*(0.35+0.93*spec*spec);
}

// Portion of the ray above a sloping boundary, within the given interval.
// The cap consists of an enclosed, opalescent milky growth and a slip of
// clear blue around it. Neither the cap nor a feather projects onto the skin.
vec2 slice_layer(float h, float rise, float line, float depth) {
    float t = clamp((line-h)/(abs(rise)<0.0001 ? 0.0001 : rise),0.0,depth);
    return rise>=0.0 ? vec2(t,depth) : vec2(0.0,t);
}

vec3 frost(vec3 color, vec3 point, vec3 ray, float reach, vec3 normal, vec3 absorb,
        float roll, vec3 p, vec3 d, int id) {
    float h = dot(point,normal);
    float rate = dot(ray,normal);
    vec2 band = slice_layer(h,rate,0.19,reach);
    vec3 a = point+ray*(band.x+band.y)*0.5;
    vec4 ice = texture(field,vec2(a.x+0.23*a.y,a.z-a.y*0.36)*0.63+roll);
    float tip = 0.12+0.37*(ice.b-0.44)+0.058*ice.a+0.14*cos(roll);
    band = slice_layer(h,rate,tip,reach);
    // Clip the interval on BOTH sides to an earlier growth front. Even
    // in the whale-blue cap, a thin rim of clear glass surrounds the milk.
    float phantom = 0.83+0.13*(ice.b-0.43)+0.047*sin(roll);
    float last = phantom*boundary(p/phantom,d,id).w;
    float start = reach-phantom*boundary((p+reach*d)/phantom,-d,id).w;
    float entry = max(start,band.x);
    float span = max(0.0,min(last,band.y)-entry);
    float cloud = 1.0-exp(-span*(1.9+5.6*ice.b));
    float milk = 0.18+0.32*ice.b+0.17*ice.a+0.09*h;
    vec3 fog = vec3(0.99,1.07,1.13)*milk*exp(-absorb*entry*0.81);
    return mix(color,fog,cloud*(0.78+0.15*sin(roll*1.25)));
}

void fragment() {
    int i = stone;
    vec4 q = rotation_q[i];
    vec4 inv = vec4(-q.xyz,q.w);
    vec3 p = turn(inv,(place-origin[i].xyz)/origin[i].w);
    vec3 v = normalize(to_camera);
    vec3 n = normalize(outer);
    float roll = COLOR.a*12.0;
    float wash = smoothstep(0.18,0.41,positive[i].w);
    float age = min(1.0,1.0-COLOR.b+wash*0.17);
    vec4 etch = texture(field,UV*0.76);
    vec2 scratches = (etch.rg-0.5)*(0.058+0.24*age);
    if (zone==3 && i==0) scratches *= 0.32;
    vec3 tangent = normalize(cross(n,abs(n.y)<0.89 ? vec3(0,1,0) : vec3(1,0,0)));
    float trim = 1.0-smoothstep(0.0,0.066,UV2.y);
    float pit = (0.28+0.72*etch.b)*(0.23+COLOR.r*0.72+trim*0.46);
    n = normalize(n + tangent*scratches.x + cross(n,tangent)*scratches.y
        + pit*(0.018+age*0.048)*turn(q,p));
    float nv = max(dot(n,v),0.002);
    float glint = 0.041+0.87*pow(1.0-nv,5.0);
    float haze = 0.013 + 0.087*age*pit + 0.079*wash;
    vec3 front = light_field(basis*reflect(-v,n),haze);
    vec3 d = turn(inv,refract(-v,n,1.0/INDEX));
    vec4 wall = boundary(p,d,i);
    vec3 rear = p+d*wall.w;
    float edge = ridge(rear,i);
    float seam = 1.0-smoothstep(0.002,0.018+positive[i].w*0.14,edge);
    float path = wall.w;
    vec3 a = to_bed*place/stone_size;
    vec3 segment = (to_bed*turn(q,d))*(wall.w*origin[i].w)/stone_size;
    float clearance = max(section(a).x,0.0001);
    float reach;
    vec4 bed = touch(a,segment,clearance,reach);
    float shadow = smoothstep(0.0,0.56*origin[i].w,clearance);
    float cos_a = dot(d,wall.xyz);
    float critical = 1.0-smoothstep(CRITICAL-0.004,CRITICAL+0.004,cos_a);
    vec3 fold = reflect(d,wall.xyz);
    vec3 through = refract(d,-wall.xyz,INDEX);
    if (cos_a<CRITICAL) through = normalize(d-cos_a*wall.xyz);
    vec3 outside = basis*turn(q,through);
    vec3 source = light_field(outside,0.085);
    float far_t;
    if (critical>0.0) {
        vec4 again = boundary(rear,fold,i);
        float cos_b = dot(fold,again.xyz);
        vec3 route = refract(fold,-again.xyz,INDEX);
        float spill = 1.0;
        if (cos_b<CRITICAL) {
            route = reflect(fold,again.xyz);
            spill = 0.39;
        }
        vec3 echo = light_field(basis*turn(q,route),0.115)*spill;
        if (bed.a<1.0) {
            vec3 next = to_bed*turn(q,fold)*origin[i].w*again.w/stone_size;
            vec4 lava = touch(a+segment,next,max(0.0001,section(a+segment).x),far_t);
            echo = mix(echo,lava.rgb,lava.a);
            again.w *= mix(1.0,far_t,lava.a);
        }
        source = mix(source,echo,critical);
        path += again.w*critical;
    } else if (bed.a<1.0) {
        vec3 escaped = to_bed*turn(q,through)*2.8/stone_size;
        vec4 lava = touch(a+segment,escaped,max(0.0001,section(a+segment).x),far_t);
        source = mix(source,lava.rgb,lava.a);
    }
    path = mix(path,reach*wall.w,bed.a);
    source = mix(source,bed.rgb,bed.a);
    wall.w *= mix(1.0,reach,bed.a);
    vec3 axis = normalize(vec3(0.39*slope,0.96,0.12+0.19*sin(roll)));
    vec3 first = turn(q,p);
    vec3 ray = turn(q,d);
    vec3 mid = first+ray*(0.47*wall.w);
    vec4 cloud = texture(field,mid.xy*0.46+mid.z*vec2(0.17,0.26)+roll);
    float blue = (1.0+0.93*(cloud.b-0.48)*age)*density*negative[i].w;
    float green = 0.0;
    if (zone==1) {
        float level = 0.093 + 0.29*(cloud.b-0.49)+0.145*sin(roll*1.42);
        vec2 water = slice_layer(dot(first,-axis),dot(ray,-axis),level,wall.w);
        green = smoothstep(0.08,0.86,(water.y-water.x)/max(0.001,wall.w));
    }
    vec3 absorb = mix(vec3(5.1,1.52+hue,0.31-hue*0.21),vec3(4.9,0.58,0.64),green)*blue;
    vec3 filter_color = exp(-absorb*path);
    float soft = 0.11+age*0.39;
    vec3 caustic = light_field(basis*turn(q,fold),0.19);
    float rim = (1.0-smoothstep(0.0,0.09,edge))*0.14;
    vec3 blue_light = mix(vec3(0.018,0.31-hue*0.44,1),vec3(0.012,0.68,0.72),green);
    vec3 captured = blue_light*(0.020+0.19*cloud.b*cloud.b+0.088*caustic.b+rim);
    vec3 body_light = (source*0.91+captured)*filter_color;
    body_light += captured*(1.0-filter_color)*soft*(0.36+0.64*cloud.b);
    body_light += vec3(0.14,0.47,0.92)*seam*exp(-absorb*wall.w)*0.24*(1.0-bed.a);
    // Backlit scattering from a tilted, off-centre cloud. Closest approach
    // to the cloud is clipped to the actual ray, including rock occlusion.
    vec3 pool = first-vec3(sin(roll)*0.19,-0.13,cos(1.3*roll)*0.15);
    float inner_t = clamp(-dot(pool,ray),0.0,wall.w);
    vec3 throat = pool+ray*inner_t;
    float f = dot(throat,throat);
    vec4 vapor = texture(field,throat.yz*vec2(0.39,0.63)+throat.x*vec2(0.32,-0.51)-roll);
    float gather = exp(-3.9*f)*(0.12+vapor.b*cloud.b*1.52+0.35*vapor.a);
    gather *= smoothstep(0.0,0.51,wall.w)*(0.47+0.38*age)*(1.0-0.36*green);
    body_light += blue_light*gather*exp(-absorb*inner_t);
    vec3 slant = normalize(vec3(0.67+0.31*cos(roll),0.55*sin(roll),0.58));
    body_light += fractures(p,d,wall.w,slant,0.28*sin(roll),age,roll,absorb);
    body_light += fractures(p,d,wall.w,normalize(vec3(-0.84,0.38,0.29+0.18*cos(roll))),-0.23,age,roll*0.33,absorb);
    if (zone==2) body_light = frost(body_light,first,ray,wall.w,axis,absorb,roll,p,d,i);
    if (zone==3 && i==0) {
        body_light *= vec3(0.71,0.41,0.39);
        body_light += burn(first,ray,wall.w,absorb,roll,slope);
    }
    front *= 1.0-wash*0.36;
    body_light += wash*vec3(0.026,0.068,0.16)*(0.14+etch.b*0.47);
    ALBEDO = mix(body_light,front,glint)*(0.17+0.83*shadow);
}
