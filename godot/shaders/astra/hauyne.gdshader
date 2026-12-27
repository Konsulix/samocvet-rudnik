shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_ray.gdshaderinc"
#include "hauyne_basalt.gdshaderinc"
#include "hauyne_contact.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"

#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform bool has_iris = false;
uniform sampler2D veil_clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D veil_scratches : repeat_enable, filter_linear_mipmap;
uniform bool has_rock = true;
uniform int zone;
uniform float hue;
uniform float handedness;

varying vec2 film_fan;
varying vec3 place;
varying vec3 outer;
varying vec3 to_camera;
varying flat int stone;
varying flat mat3 basis;

void vertex() {
    film_fan = CUSTOM0.xy;
    place = VERTEX;
    outer = NORMAL;
    stone = int(UV2.x+0.5);
    mat3 mv = mat3(MODELVIEW_MATRIX);
    to_camera = transpose(mv)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

#include "hauyne_lights.gdshaderinc"

vec3 fractures(vec3 p, vec3 d, float length_in, vec3 axis, float level, float wear, float shift, vec3 absorb) {
    float t = (level-dot(p,axis))/(dot(d,axis)+0.00001);
    if (t<=0.0 || t>=length_in) return vec3(0);
    vec3 q = p+t*d;
    vec3 u = normalize(cross(axis,vec3(0.17,0.9,-0.41)));
    vec2 h = vec2(dot(q,u),dot(q,cross(axis,u)));
    vec4 vein = texture(field,h*vec2(0.52,0.93)+shift);
    float crack = vein.a*(0.43+0.76*vein.b)*smoothstep(0.0,0.08,min(t,length_in-t));
    float spec = 1.2-abs(dot(d,axis));
    vec3 transmission = exp(-t*absorb);
    return vec3(0.51,0.70,0.80)*crack*(0.14+wear*0.83)*transmission*(0.38+1.23*spec*spec);
}

// A sparse veil of volcanic particles, clipped by the actual ray. A
// trapped ash flake shields the colour behind it and has a tiny oxide rim.
vec3 cinders(vec3 body_color, vec3 p, vec3 d, float length_in, float roll, float age, vec3 absorb) {
    vec3 axis = normalize(vec3(0.41*cos(roll),0.79,0.64+0.32*sin(roll)));
    float speed = dot(d,axis);
    if (abs(speed)<0.001) return body_color;
    float t = (-0.12+0.28*sin(roll*1.74)-dot(p,axis))/speed;
    if (t<=0.012 || t>=length_in-0.01) return body_color;
    vec3 q = p+t*d;
    vec3 u = normalize(cross(axis,vec3(0,0,1)));
    vec2 h = vec2(dot(q,u),dot(q,cross(axis,u)));
    vec4 grit = texture(ash_field,h*vec2(0.49,0.71)+roll);
    float spot = 1.0-smoothstep(0.17,0.61,grit.a);
    float edge = smoothstep(0.54,0.93,grit.g);
    float dust = spot*smoothstep(0.0,0.08,min(t,length_in-t))*(0.15+age*0.63);
    if (zone==2) dust *= 0.39;
    vec3 flake = vec3(0.12,0.061,0.029)*edge*exp(-absorb*t);
    return mix(body_color,flake,dust);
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
    if (band.y<=band.x) return color;
    vec3 a = point+ray*(band.x+band.y)*0.5;
    vec4 ice = texture(field,vec2(a.x+0.23*a.y,a.z-a.y*0.36)*0.63+roll);
    float tip = (id==0 ? 0.255 : 0.33)+0.49*(ice.b-0.44)+0.092*ice.a+0.095*cos(roll);
    band = slice_layer(h,rate,tip,reach);
    // Clip the interval on BOTH sides to an earlier growth front. Even
    // in the whale-blue cap, a thin rim of clear glass surrounds the milk.
    float phantom = 0.80+0.16*(ice.b-0.43)+0.065*sin(roll);
    float last = phantom*boundary(p/phantom,d,id).w;
    float start = reach-phantom*boundary((p+reach*d)/phantom,-d,id).w;
    float entry = max(start,band.x);
    float span = max(0.0,min(last,band.y)-entry);
    if (span<=0.0) return color;
    vec4 layer = phantom_layer(0.84-h, max(0.0,band.x-start),
        ridge((p+entry*d)/phantom,id),ice.bga,vec3(0.56,0.68,0.83),1.0);
    float cloud = 1.0-exp(-span*(1.9+5.6*ice.b));
    float milk = 0.18+0.32*ice.b+0.17*ice.a+0.09*h;
    vec3 fog = vec3(0.99,1.07,1.13)*milk*exp(-absorb*entry*0.81);
    float depth = id==0 ? 0.78 : 0.59+0.24*sin(roll*1.25);
    fog = mix(fog,layer.rgb*exp(-absorb*entry),0.29*layer.a);
    return mix(color,fog,cloud*depth);
}

void fragment() {
    int i = stone;
    vec4 q = rotation_q[i];
    vec4 inv = vec4(-q.xyz,q.w);
    vec3 p = turn(inv,(place-grain_center[i].xyz)/grain_center[i].w);
    vec3 v = normalize(to_camera);
    vec3 n = normalize(outer);
    float roll = COLOR.a*12.0;
    float wash = smoothstep(0.18,0.41,positive[i].w);
    float age = min(1.0,1.0-COLOR.b+wash*0.17);
    bool scar = damaged && abs(COLOR.g-0.5)<0.18;
    vec4 etch = texture(field,UV*0.76);
    vec4 curls = texture(field,UV*0.28+roll*0.23);
    // Keep an unbroken reflection across a growth plane. Microscopic
    // pits widen the lamp image, large-scale bowing moves it.
    vec2 scratches = (etch.rg-0.5)*(0.006+0.013*age);
    scratches += (curls.gr-0.5)*(0.010+0.019*age);
    vec3 tangent = normalize(cross(n,abs(n.y)<0.89 ? vec3(0,1,0) : vec3(1,0,0)));
    float trim = 1.0-smoothstep(0.0,0.066,UV2.y);
    float nick = smoothstep(0.48,0.77,curls.b*0.72+etch.a*0.31+etch.b*0.28+trim*0.12);
    scratches += (etch.rg-0.5)*nick*age*0.038;
    float pit = (0.28+0.72*etch.b)*(0.23+COLOR.r*0.72+trim*0.46);
    if (scar) {
        scratches += 0.21*(etch.rg-0.5)+0.083*(curls.rg-0.5);
        age = 1.0;
    }
    n = normalize(n + tangent*scratches.x + cross(n,tangent)*scratches.y
        + pit*(0.007+age*0.013)*turn(q,p));
    float nv = max(dot(n,v),0.002);
    float glint = 0.036+0.74*pow(1.0-nv,5.0);
    float haze = 0.032+0.052*age+0.08*wash+0.031*nick*age;
    haze += min(0.17,0.36*length(fwidth(n)));
    vec3 front = light_field(basis*reflect(-v,n),haze);
    // Compress the source, preserving the colour under a grazing light.
    float lamp = greatest(front);
    front *= (1.03-0.29*age)/(1.0+0.14*lamp);
    vec3 sheen = front*glint;
    sheen /= 1.0+greatest(sheen)*2.65;
    // At a curved lip the reflection occupies part of one pixel. Let the
    // adjoining facet receive a short, broken glint along the growth edge.
    float lip = 1.0-smoothstep(0.0,0.008+0.016*age,UV2.y);
    float turn_up = clamp(0.32+0.45*(basis*n).y-0.23*(basis*n).x,0.0,1.0);
    float ledge = (0.22+turn_up*0.78)*(0.18+0.97*etch.b+0.46*etch.a);
    sheen += vec3(0.057,0.093,0.129)*lip*ledge*(1.0-wash*0.91)*(1.0-0.58*COLOR.g);
    vec3 d = turn(inv,refract(-v,n,1.0/INDEX));
    vec4 wall = boundary(p,d,i);
    vec3 rear = p+d*wall.w;
    float edge = ridge(rear,i);
    float seam = 1.0-smoothstep(0.002,0.018+positive[i].w*0.14,edge);
    float path = wall.w;
    vec4 bed = vec4(0);
    float shadow = 1.0;
    float reach = 1.0;
    vec3 a = vec3(0);
    vec3 segment = vec3(0);
    if (has_rock) {
        a = to_bed*place/stone_size;
        segment = (to_bed*turn(q,d))*(wall.w*grain_center[i].w)/stone_size;
        float clearance = max(section(a).x,0.0001);
        bed = touch(a,segment,clearance,reach);
        shadow = smoothstep(0.0,0.56*grain_center[i].w,clearance);
    }
    float cos_a = dot(d,wall.xyz);
    float critical = 1.0-smoothstep(CRITICAL-0.004,CRITICAL+0.004,cos_a);
    vec3 fold = reflect(d,wall.xyz);
    vec3 through = refract(d,-wall.xyz,INDEX);
    if (cos_a<CRITICAL) through = normalize(d-cos_a*wall.xyz);
    vec3 outside = basis*turn(q,through);
    vec3 source = light_field(outside,0.085);
    float far_t;
    if (critical>0.0 && bed.a<1.0) {
        vec4 again = boundary(rear,fold,i);
        float cos_b = dot(fold,again.xyz);
        vec3 route = refract(fold,-again.xyz,INDEX);
        float spill = 1.0;
        if (cos_b<CRITICAL) {
            route = reflect(fold,again.xyz);
            spill = 0.39;
        }
        vec3 echo = light_field(basis*turn(q,route),0.115)*spill;
        if (has_rock) {
            vec3 next = to_bed*turn(q,fold)*grain_center[i].w*again.w/stone_size;
            vec4 lava = touch(a+segment,next,max(0.0001,section(a+segment).x),far_t);
            echo = mix(echo,lava.rgb,lava.a);
            again.w *= mix(1.0,far_t,lava.a);
        }
        source = mix(source,echo,critical);
        path += again.w*critical;
    } else if (has_rock && bed.a<1.0) {
        vec3 escaped = to_bed*turn(q,through)*2.8/stone_size;
        vec4 lava = touch(a+segment,escaped,max(0.0001,section(a+segment).x),far_t);
        source = mix(source,lava.rgb,lava.a);
    }
    source *= 1.06/(1.0+0.52*greatest(source));
    path = mix(path,reach*wall.w,bed.a);
    source = mix(source,bed.rgb,bed.a);
    wall.w *= mix(1.0,reach,bed.a);
    vec3 axis = normalize(vec3(0.39*handedness,0.96,0.12+0.19*sin(roll)));
    vec3 first = turn(q,p);
    vec3 ray = turn(q,d);
    vec2 pair = mates[i].xy;
    vec2 one = overlap(place,ray,wall.w*grain_center[i].w,int(pair.x));
    vec2 two = overlap(place,ray,wall.w*grain_center[i].w,int(pair.y));
    float touching = min(one.x,two.x);
    source *= mix(vec3(1.0),vec3(0.16,0.29,0.69),max(one.y,two.y));
    vec3 mid = first+ray*(0.47*wall.w);
    vec4 cloud = texture(field,mid.xy*0.46+mid.z*vec2(0.17,0.26)+roll);
    // Two depths in the actual transmitted segment. Strands rich in
    // sulphur sit beside pale windows. Short paths retain the warm host.
    vec3 near_p = first+ray*(wall.w*0.22);
    vec3 far_p = first+ray*(wall.w*0.76);
    vec4 rind = texture(field,vec2(near_p.x-0.38*near_p.z,dot(near_p,axis)*1.8)*0.37-roll*0.71);
    vec4 vein = texture(field,vec2(dot(far_p,axis),far_p.z+far_p.x*0.63)*0.46+roll*0.63);
    float smoke = smoothstep(0.29,0.68,0.41*cloud.b+0.34*rind.b+0.25*vein.b);
    float blue = mix(0.48,1.75,smoke)*density*negative[i].w;
    float green = 0.0;
    vec3 banding = vec3(0);
    if (zone==1) {
        float level = 0.082+0.29*(cloud.b-0.49)+0.145*sin(roll*1.42);
        vec2 water = slice_layer(dot(first,-axis),dot(ray,-axis),level,wall.w);
        float layer = growth_zones(0.46+0.51*(dot(mid,axis)+level),rind.b,COLOR.a,
            vec3(0.76,0.28,0.18),vec3(0.21,0.15,0.03),banding);
        green = mix(smoothstep(0.08,0.86,(water.y-water.x)/max(0.001,wall.w)),layer,0.24);
    }
    vec3 main_dye = vec3(3.43+0.31*age-hue,1.52+hue,0.59-hue*0.23);
    vec3 absorb = (mix(main_dye,vec3(3.76,0.84,0.81),green)+banding)*blue;
    vec3 filter_color = exp(-absorb*path);
    float soft = 0.079+age*0.23;
    vec3 caustic = light_field(basis*turn(q,fold),0.19);
    float rim = (1.0-smoothstep(0.0,0.09,edge))*0.063;
    vec3 blue_light = mix(vec3(0.074+0.087*hue,0.32-hue*0.47,0.91),vec3(0.066,0.66,0.63),green);
    vec3 captured = blue_light*(0.016+0.133*cloud.b*cloud.b+0.109*min(1.4,caustic.b)+rim);
    vec3 body_light = (source*0.92+captured)*filter_color;
    body_light += captured*(1.0-filter_color)*soft*(0.36+0.64*cloud.b);
    body_light += vec3(0.23,0.45,0.79)*seam*exp(-absorb*wall.w)*0.29*(1.0-bed.a);
    // Backlit scattering from a tilted, off-centre cloud. Closest approach
    // to the cloud is clipped to the actual ray, including rock occlusion.
    vec3 pool = first-vec3(sin(roll)*0.19,-0.13,cos(1.3*roll)*0.15);
    float inner_t = clamp(-dot(pool,ray),0.0,wall.w);
    vec3 throat = pool+ray*inner_t;
    float f = dot(throat,throat);
    vec4 vapor = texture(field,throat.yz*vec2(0.39,0.63)+throat.x*vec2(0.32,-0.51)-roll);
    float gather = exp(-3.2*f)*(0.047+vapor.b*cloud.b*0.86+0.24*vapor.a);
    gather *= 0.28+0.94*smoothstep(0.31,0.69,vein.b);
    gather *= smoothstep(0.0,0.51,wall.w)*(0.36+0.45*age)*(1.0-0.36*green);
    body_light += blue_light*gather*exp(-absorb*inner_t);
    // Diffuse return from the light-facing part of a buried veil. Its
    // orientation (and hence brightness) differs between neighbouring grains.
    float scatter = smoothstep(0.27,0.71,cloud.b+0.14*cloud.a-0.17*(mid.y-mid.x*handedness));
    vec3 mist = mix(vec3(0.18,0.41,0.82),vec3(0.077,0.6,0.63),green);
    body_light += mist*scatter*exp(-absorb*wall.w*0.32)*(0.031+0.138*turn_up)*smoothstep(0.0,0.32,wall.w);
    float silt = smoothstep(0.54,0.84,rind.b+0.18*rind.a+0.09*vein.a);
    silt *= smoothstep(0.0,0.44,wall.w)*(0.19+0.81*age);
    body_light += vec3(0.065,0.095,0.139)*silt*exp(-absorb*wall.w*0.22);
    vec3 slant = normalize(vec3(0.67+0.31*cos(roll),0.55*sin(roll),0.58));
    body_light += fractures(p,d,wall.w,slant,0.28*sin(roll),age,roll,absorb);
    body_light += fractures(p,d,wall.w,normalize(vec3(-0.84,0.38,0.29+0.18*cos(roll))),-0.23,age,roll*0.33,absorb);
    if (zone==2) body_light = frost(body_light,first,ray,wall.w,axis,absorb,roll,p,d,i);
    if (has_iris && i==0 && wall.w>0.05) {
        // A healed feather sits behind the entry face. The shared
        // interference field is evaluated only along the unobstructed ray.
        vec3 across = normalize(vec3(handedness,0.0,-0.23));
        vec3 start = first*1.41+vec3(0,0.94,0);
        float seed = 0.11+0.78*COLOR.a;
        vec4 veil = iris_veil(veil_clouds,veil_scratches,2.0,vec3(0.37,0.52,0.68),0.66,
            start,ray,wall.w*1.41,across,seed,true,0.86+age);
        float veil_t = clamp(-dot(first,ray),0.0,wall.w);
        vec3 path_in = exp(-absorb*veil_t*0.49);
        float pearl = dot(veil.rgb,vec3(0.28,0.54,0.18));
        veil.rgb = mix(veil.rgb,vec3(pearl),0.19);
        body_light = mix(body_light,veil.rgb*path_in+body_light*0.54,veil.a*0.79);
    }
    if (age>0.17) body_light = cinders(body_light,first,ray,wall.w,roll,age,absorb);
    sheen *= (1.0-wash*0.31)*(1.0+0.67*COLOR.g*smoothstep(0.6,3.8,lamp));
    if (irid_area>0.0) {
        vec3 grain = vec3(curls.b,etch.b,etch.a);
        float gain = mix(0.285,0.113,smoothstep(0.35,0.99,irid_area));
        vec3 film = rainbow(film_fan,UV*3.6,nv,grain,COLOR.r,gain);
        vec3 pearl = vec3(dot(film,vec3(0.26,0.56,0.18)));
        sheen += mix(film,pearl,0.23)*(0.57+0.46*turn_up)*(0.92-0.35*nick);
    }
    body_light += wash*vec3(0.027,0.052,0.097)*(0.14+etch.b*0.43);
    float etched = nick*age*(0.18+0.64*trim);
    body_light += vec3(0.036,0.052,0.064)*etched*(0.54+etch.a);
    if (scar) {
        // Fresh fracture scatters at the opening. A second bruised
        // lamina sits below it, clipped by the end of the refracted chord.
        float grit = smoothstep(0.26,0.82,etch.b+curls.a*0.31+etch.a*0.24);
        float dust = 0.062+0.47*grit+0.19*etch.a+0.17*lip;
        vec3 chips = vec3(0.42,0.55,0.66)*(0.12+turn_up*0.51+0.18*curls.b);
        body_light = mix(body_light,chips,dust);
        body_light += fractures(first,ray,wall.w,n,dot(first,n)-0.073,0.51,roll,absorb);
    }
    body_light *= 1.0/(1.0+0.49*greatest(body_light));
    ALBEDO = (body_light*(1.0-glint)+sheen)*(0.17+0.83*shadow)*(0.36+0.64*touching);
}
