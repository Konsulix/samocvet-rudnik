shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_ray.gdshaderinc"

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
    vec3 env = mix(vec3(0.023,0.022,0.037),vec3(0.51,0.63,0.88),altitude*altitude);
    env += vec3(0.20,0.25,0.41)*exp(-abs(d.y-0.09)*6.0);
    float key = pane(d,normalize(vec3(-0.74,0.72,0.44)),vec2(0.48,0.19),blur);
    float strip = pane(d,normalize(vec3(0.97,0.11,0.32)),vec2(0.074,0.58),blur);
    float skylight = pane(d,normalize(vec3(0.03,1,-0.35)),vec2(0.61,0.072),blur);
    float fill = pane(d,normalize(vec3(-0.58,0.26,-0.81)),vec2(0.25,0.58),blur+0.062);
    env += vec3(1.0,0.97,0.89)*(9.8*key+5.9*skylight);
    env += vec3(0.72,0.89,1.0)*(7.8*strip+4.4*fill);
    return env;
}

vec3 fractures(vec3 p, vec3 d, float length_in, vec3 axis, float level, float wear, float shift, vec3 absorb) {
    float t = (level-dot(p,axis))/(dot(d,axis)+0.00001);
    if (t<=0.0 || t>=length_in) return vec3(0);
    vec3 q = p+t*d;
    vec2 h = vec2(q.x+q.z*0.43,q.y+q.z*0.82);
    vec4 vein = texture(field,h*0.57+shift);
    float crack = vein.a*(0.43+0.76*vein.b)*smoothstep(0.0,0.08,min(t,length_in-t));
    float spec = 1.2-abs(dot(d,axis));
    vec3 transmission = exp(-t*absorb);
    return vec3(0.48,0.81,1.0)*crack*wear*transmission*(0.41+1.15*spec*spec);
}

void fragment() {
    int i = stone;
    vec4 q = rotation_q[i];
    vec4 inv = vec4(-q.xyz,q.w);
    vec3 p = turn(inv,(place-origin[i].xyz)/origin[i].w);
    vec3 v = normalize(to_camera);
    vec3 n = normalize(outer);
    float age = 1.0-COLOR.b;
    vec4 etch = texture(field,UV*0.76);
    vec2 slope = (etch.rg-0.5)*(0.058+0.24*age);
    vec3 tangent = normalize(cross(n,abs(n.y)<0.89 ? vec3(0,1,0) : vec3(1,0,0)));
    float trim = 1.0-smoothstep(0.0,0.066,UV2.y);
    float pit = (0.28+0.72*etch.b)*(0.23+COLOR.r*0.72+trim*0.46);
    n = normalize(n + tangent*slope.x + cross(n,tangent)*slope.y
        + pit*(0.018+age*0.048)*turn(q,p));
    float nv = max(dot(n,v),0.002);
    float glint = 0.041+0.87*pow(1.0-nv,5.0);
    float haze = 0.013 + 0.087*age*pit;
    vec3 front = light_field(basis*reflect(-v,n),haze);
    vec3 d = turn(inv,refract(-v,n,1.0/INDEX));
    vec4 wall = boundary(p,d,i);
    vec3 rear = p+d*wall.w;
    float edge = ridge(rear,i);
    float seam = 1.0-smoothstep(0.002,0.018+positive[i].w*0.14,edge);
    float path = wall.w;
    float cos_a = dot(d,wall.xyz);
    float critical = 1.0-smoothstep(CRITICAL-0.004,CRITICAL+0.004,cos_a);
    vec3 fold = reflect(d,wall.xyz);
    vec3 through = refract(d,-wall.xyz,INDEX);
    vec3 outside = basis*turn(q,through);
    vec3 source = light_field(outside,0.085);
    if (critical>0.0) {
        vec4 again = boundary(rear,fold,i);
        float cos_b = dot(fold,again.xyz);
        vec3 route = refract(fold,-again.xyz,INDEX);
        float spill = 1.0;
        if (cos_b<CRITICAL) {
            route = reflect(fold,again.xyz);
            spill = 0.39;
        }
        vec3 echo = light_field(basis*turn(q,route),0.135)*spill;
        source = mix(source,echo,critical);
        path += again.w*critical;
    }
    vec3 mid = p + d*(0.47*wall.w);
    vec4 cloud = texture(field,mid.xy*0.46+mid.z*vec2(0.17,0.26)+float(i)*0.614);
    float blue = (1.0+0.64*(cloud.b-0.48)*age)*density*negative[i].w;
    vec3 absorb = vec3(4.5,1.87,0.21)*blue;
    vec3 filter_color = exp(-absorb*path);
    float soft = 0.17+age*0.49;
    vec3 caustic = light_field(basis*turn(q,fold),0.19);
    float rim = (1.0-smoothstep(0.0,0.09,edge))*0.14;
    vec3 captured = vec3(0.056,0.39,1.0)*(0.11+0.29*cloud.b+0.062*caustic.b+rim);
    vec3 body_light = (source*0.91+captured)*filter_color;
    body_light += captured*(1.0-filter_color)*soft*(0.36+0.64*cloud.b);
    body_light += vec3(0.14,0.44,0.95)*seam*exp(-absorb*wall.w)*0.43;
    body_light += fractures(p,d,wall.w,normalize(vec3(0.38,0.73,0.66)),0.24,age,0.5,absorb);
    body_light += fractures(p,d,wall.w,normalize(vec3(-0.91,0.38,0.29)),-0.19,age,0.13,absorb);
    ALBEDO = mix(body_light,front,glint);
}
