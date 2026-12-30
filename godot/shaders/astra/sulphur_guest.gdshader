shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform bool blue;
uniform float phase;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/sulphur_wall.gdshaderinc"
#include "res://shaders/astra/sulphur_ray.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

// Exact chord of a celestine blade, down to the little roof bevels.
// Milky striations are anchored at the middle of the transmitted chord.
vec3 celestine(vec3 n, vec3 eye, vec3 spec, vec2 key, float b, float radius, float wear) {
    vec3 p = cell.xyz*0.99;
    vec3 d = refract(-eye,n,0.621);
    vec3 x = vec3(1,0,0);
    vec3 y = vec3(0,1.0/cell.w,0);
    vec3 z = vec3(0,0,1.0/b);
    vec4 hit = vec4(d,12.0);
    limits(p,d,mat3(x,y,z),hit);
    limits(p,d,mat3((x+0.44*z)/1.21,(x-0.44*z)/1.21,(y+0.29*x)/1.12),hit);
    limits(p,d,mat3((y-0.29*x)/1.12,(y+0.21*z)/1.105,(y-0.21*z)/1.105),hit);
    float t = max(0.0,hit.w);
    vec3 normal = normalize(hit.xyz);
    vec3 inside = p+d*(0.46*t);
    vec2 sample_uv = vec2(inside.x+0.38*inside.z,inside.y*0.4);
    vec4 fibers = texture(fields,sample_uv*vec2(0.32,0.21)+key);
    float top = smoothstep(-0.88,0.85,inside.y/cell.w);
    vec3 dir = refract(d,-normal,1.61);
    float pass = step(0.1,dot(dir,dir));
    if (pass<0.5) dir = reflect(d,normal);
    vec3 step_root = rotate_by(spin,dir);
    vec3 q = site+radius*t*rotate_by(spin,d);
    float fall = dot(tilt,step_root.xz)-step_root.y;
    float dist = clamp((q.y-dot(tilt,q.xz))/max(fall,0.001),0.0,2.1);
    vec2 at = q.xz+step_root.xz*dist;
    vec3 ray = frame*dir;
    vec3 sky = vec3(0.41,0.51,0.74)*(0.6+0.49*ray.y)+0.29*bank_light(ray);
    if (fall>0.01 && column(at).r> -1.6) {
        sky = fresh*(0.23+textureLod(rock,at*0.51-offset_uv,2.4).g);
    }
    vec3 dye = exp(-vec3(1.89,0.79,0.31)*t*(1.17-0.45*top));
    float glow = (0.32+0.69*fibers.b)*(0.55+0.39*(frame*n).y);
    vec3 powder = vec3(0.077,0.182,0.32)*glow+fibers.a*vec3(0.34,0.46,0.54);
    vec3 depth = (sky*dye*(0.28+0.37*pass)+powder+0.33*dye*glow)*(0.15+0.81*top);
    return depth + spec*(0.052-0.024*wear);
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = normalize(reflect(-VIEW,n)+0.51*studio_normal(site-vec3(0,0.39,0)));
    vec3 spec = bank_light(r);
    float height = site.y-column(site.xz).r;
    float contact = 0.26+0.74*smoothstep(-0.016,0.111,height);
    if (blue) {
        vec3 colour = celestine(transpose(frame)*n,transpose(frame)*VIEW,
                spec,COLOR.ar,UV.x*0.001,UV.y,COLOR.g);
        colour += vec3(0.48,0.67,0.74)*0.13*COLOR.b;
        ALBEDO = contact*colour;
    } else {
        float reach = clamp(cell.y/max(cell.w,0.01),0.0,1.0);
        float diffuse = 0.63+0.37*dot(n,vec3(-0.42,0.68,0.59));
        vec3 pearl = mix(vec3(0.49,0.35,0.21),vec3(0.93,0.92,0.87),smoothstep(0.18,0.89,reach));
        pearl *= (0.47+0.28*COLOR.g+0.19*phase)*diffuse;
        ALBEDO = contact*(0.21+0.81*reach)*(pearl+spec*(0.012+0.016*COLOR.b));
    }
}
