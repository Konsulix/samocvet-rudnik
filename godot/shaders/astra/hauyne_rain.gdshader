shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_lights.gdshaderinc"
#include "hauyne_basalt.gdshaderinc"
#include "hauyne_contact.gdshaderinc"

uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform vec4 wells[5];
uniform vec4 curve[5];
uniform vec4 profiles[5];
uniform float tone;

varying vec3 place;
varying vec3 outer;
varying vec3 to_camera;
varying flat int stream;
varying flat mat3 basis;
varying flat vec3 shape;
varying flat vec2 pulse;

void vertex() {
    place = VERTEX;
    outer = NORMAL;
    stream = int(UV2.x+0.5);
    shape = profiles[stream].xyz;
    pulse = vec2(0.29+4.3*shape.y,0.114*smoothstep(0.006,0.0105,shape.y));
    mat3 mv = mat3(MODELVIEW_MATRIX);
    to_camera = transpose(mv)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

// Section and derivative of the same asymmetric profile used by the mesh.
// Its thin neck can be non-convex, so bracket the FIRST crossing.
vec2 spine(float h, vec4 path) {
    float t = 1.0-h;
    return h*((2.0-h)*path.xy+1.65*t*t*path.zw);
}

float surface(vec3 p, vec4 path, float w) {
    float h = p.y;
    float t = 1.0-h;
    float t3 = t*t*t;
    float h4 = h*h*h*h;
    vec2 shift = p.xz-spine(h,path);
    float r2 = (mix(12.2*h4,23.09*h4*h4,shape.x)+shape.y)*t+6.0*h*t3*t3*t3*t3*t3;
    float s = (h-pulse.x)*9.4;
    float bump = max(0.0,1.0-s*s);
    r2 += pulse.y*bump*bump*bump;
    return dot(shift,shift)-w*w*r2;
}

vec4 other_side(vec3 p, vec3 d, vec4 path, float w) {
    float vertical = (d.y>0.0 ? 1.0-p.y : p.y)/max(0.00001,abs(d.y));
    float side = (2.12*w+0.26*(length(path.zw)+length(path.xy)))/max(0.0001,length(d.xz-d.y*path.xy));
    float step_t = min(vertical,side)/7.0;
    float a = 0.0;
    float b = 0.0;
    float fa = -0.000001;
    float fb = 0.0;
    for (int k=0; k<7; ++k) {
        b += step_t;
        fb = surface(p+b*d,path,w);
        if (fb>=0.0 || k==6) break;
        a = b;
        fa = fb;
    }
    for (int k=0; k<6; ++k) {
        float mid = (a+b)*0.5;
        float value = surface(p+mid*d,path,w);
        if (value>0.0) {
            b = mid;
            fb = value;
        } else {
            a = mid;
            fa = value;
        }
    }
    float hit = mix(a,b,clamp(-fa/max(0.000001,fb-fa),0.0,1.0));
    vec3 q = p+hit*d;
    float h = q.y;
    float r = 1.0-h;
    float h3 = h*h*h;
    float grad = mix(12.2*h3*(4.0-5.0*h),23.09*h3*h3*h*(8.0-9.0*h),shape.x);
    grad += 6.0*(1.0-16.0*h)*pow(max(r,0.0),14.0)-shape.y;
    float s = (h-pulse.x)*9.4;
    float bump = max(0.0,1.0-s*s);
    grad -= 56.4*pulse.y*s*bump*bump;
    vec2 m = q.xz-spine(h,path);
    vec2 tangent = r*(2.0*path.xy+1.65*path.zw*(1.0-3.0*h));
    vec3 n = vec3(m.x,-dot(m,tangent)-0.5*w*w*grad,m.y);
    if (h<0.0001) n = vec3(0,-1,0);
    return vec4(normalize(n),hit);
}

// A few gas vesicles are caught inside the rising glass. Their silhouettes
// and silver rims belong to the refracted chord, never the projected face.
vec3 vesicle(vec3 light, vec3 p, vec3 d, float reach, vec3 center, float size, vec3 sigma) {
    float at = dot(center-p,d);
    if (at<=0.0 || at>=reach) return light;
    vec3 rel = p+d*at-center;
    float r2 = dot(rel,rel)/(size*size);
    if (r2>1.0) return light;
    vec3 wall = rel/size-d*sqrt(max(0.0,1.0-r2));
    vec3 mirror = light_field(basis*reflect(d,wall),0.13)*exp(-sigma*at);
    return mix(light,mirror,0.34+0.64*r2);
}

void fragment() {
    vec4 root = wells[stream];
    vec4 path = curve[stream];
    float width = UV2.y;
    vec3 p = (place-root.xyz)/root.w;
    vec3 view = normalize(to_camera);
    vec4 skin = texture(field,UV*vec2(1.63,0.95)+float(stream)*0.24);
    vec4 silk = texture(field,UV*vec2(4.21,0.46)+shape.z);
    vec3 n = normalize(outer+(skin.rgb-0.5)*vec3(0.064,0.029,0.073)+vec3(0.081,0.013,0.062)*(silk.rgb-0.5));
    vec3 spec = light_field(basis*reflect(-view,n),0.014);
    float reflectance = 0.046+0.89*pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 d = refract(-view,n,1.0/1.495);
    vec4 hit = other_side(p,d,path,width);
    float t = hit.w;
    vec3 q = p+d*t;
    vec3 fold = reflect(d,hit.xyz);
    float incidence = dot(d,hit.xyz);
    vec3 out_dir = refract(d,-hit.xyz,1.495);
    float strength = 1.0;
    if (incidence<0.7434) {
        vec4 again = other_side(q,fold,path,width);
        q += fold*again.w;
        t += again.w;
        if (dot(fold,again.xyz)<0.7434) {
            out_dir = reflect(fold,again.xyz);
            strength = 0.49;
        } else {
            out_dir = refract(fold,-again.xyz,1.495);
        }
    }
    vec3 seen = strength*light_field(basis*out_dir,0.061);
    vec3 a = to_bed*(q*root.w+root.xyz)/stone_size;
    float f;
    vec4 lava = touch(a,to_bed*out_dir*3.2/stone_size,max(0.0001,section(a).x),f);
    seen = mix(seen,lava.rgb,lava.w);
    vec3 sigma = vec3(3.71,1.73,0.58)*tone/width;
    vec3 c = exp(-sigma*t);
    float focus = exp(-15.0*abs(incidence-0.78));
    vec3 mid = p+d*hit.w*0.58;
    vec4 flow = texture(field,mid.xz*1.63+vec2(mid.y*0.42,shape.z));
    float light = 0.008+0.049*flow.b+0.16*focus+0.092*flow.a;
    light += 0.069*light_field(basis*fold,0.084).b;
    vec3 liquid = seen*c+vec3(0.011,0.15,0.78)*light*(0.82+0.18*c);
    vec2 curl = mid.xz-spine(mid.y,path);
    vec4 threads = texture(field,curl*vec2(3.3,1.7)+shape.z+mid.y*0.49);
    liquid += vec3(0.039,0.17,0.6)*(0.07*threads.b+0.21*threads.a)*exp(-sigma*hit.w*0.45);
    float h = 0.79+0.081*sin(shape.z);
    vec2 center = spine(h,path)+width*0.34*vec2(sin(1.83*shape.z),cos(shape.z));
    vec3 inner = vec3(center.x,h,center.y);
    liquid = vesicle(liquid,p,d,hit.w,inner,width*(0.084+0.063*cos(shape.z*2.7)),sigma);
    liquid = vesicle(liquid,p,d,hit.w,inner+width*vec3(0.26*sin(shape.z),0.28,0.19),width*0.063,sigma);
    liquid = vesicle(liquid,p,d,hit.w,inner+width*vec3(-0.32,0.085,0.12),width*0.034,sigma);
    liquid *= 0.37+0.63*smoothstep(0.09,0.64,p.y);
    ALBEDO = mix(liquid,spec,reflectance);
}
