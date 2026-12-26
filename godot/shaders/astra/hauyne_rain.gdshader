shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_lights.gdshaderinc"
#include "hauyne_basalt.gdshaderinc"
#include "hauyne_contact.gdshaderinc"

uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform vec4 wells[5];
uniform vec4 curve[5];
uniform float tone;

varying vec3 place;
varying vec3 outer;
varying vec3 to_camera;
varying flat int stream;
varying flat mat3 basis;

void vertex() {
    place = VERTEX;
    outer = NORMAL;
    stream = int(UV2.x+0.5);
    mat3 mv = mat3(MODELVIEW_MATRIX);
    to_camera = transpose(mv)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

// Section and derivative of the same asymmetric profile used by the mesh.
// Its thin neck can be non-convex, so bracket the FIRST crossing.
float surface(vec3 p, vec4 path, float w) {
    float h = p.y;
    float t = 1.0-h;
    float t4 = t*t*t*t;
    vec2 shift = p.xz-h*(path.xy+t*path.zw);
    float r2 = 12.2*h*h*h*h*t+0.56*t4*t4*t4*t4+0.011*t;
    return dot(shift,shift)-w*w*r2;
}

vec4 other_side(vec3 p, vec3 d, vec4 path, float w) {
    float vertical = (d.y>0.0 ? 1.0-p.y : p.y)/max(0.00001,abs(d.y));
    float side = (2.12*w+0.26*length(path.zw))/max(0.0001,length(d.xz-d.y*path.xy));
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
    float grad = 12.2*h*h*h*(4.0-5.0*h)-8.96*pow(max(r,0.0),15.0)-0.011;
    vec2 m = q.xz-h*(path.xy+r*path.zw);
    vec3 n = vec3(m.x,-dot(m,path.xy+(1.0-2.0*h)*path.zw)-0.5*w*w*grad,m.y);
    if (h<0.0001) n = vec3(0,-1,0);
    return vec4(normalize(n),hit);
}

void fragment() {
    vec4 root = wells[stream];
    vec4 path = curve[stream];
    float width = UV2.y;
    vec3 p = (place-root.xyz)/root.w;
    vec3 view = normalize(to_camera);
    vec4 skin = texture(field,UV*vec2(1.63,0.95)+float(stream)*0.24);
    vec3 n = normalize(outer+(skin.rgb-0.5)*vec3(0.061,0.027,0.047));
    vec3 spec = light_field(basis*reflect(-view,n),0.019);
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
    vec3 c = exp(-vec3(3.92,1.18,0.165)*tone*t/width);
    float focus = exp(-15.0*abs(incidence-0.78));
    float light = 0.08+0.21*skin.b+0.34*focus;
    light += 0.093*light_field(basis*fold,0.16).b;
    vec3 liquid = seen*c+vec3(0.012,0.41,1.0)*light*(0.84+0.16*c);
    liquid *= 0.39+0.61*smoothstep(0.09,0.64,p.y);
    ALBEDO = mix(liquid,spec,reflectance);
}
