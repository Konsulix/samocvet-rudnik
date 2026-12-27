shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;

#define REALGAR_LEAF
#include "res://shaders/astra/realgar_ray.gdshaderinc"
#include "res://shaders/astra/realgar_light.gdshaderinc"

varying vec3 site;
varying vec4 span;
varying vec4 thickness;
varying flat mat3 to_view;

void vertex() {
    site = VERTEX;
    span = CUSTOM0;
    thickness = CUSTOM1;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

// Bound each chord by the two long faces and the thin, chipped sides
// in the local tangent frame. Long grazing paths lose coherence at
// the next fold. The dark heel remains within the parent crystal.
vec4 slip(vec3 p, vec3 ray, vec3 x, vec3 z, vec2 extent) {
    vec4 hit = vec4(ray,0.46);
    pair_hit(hit,p,ray,x,extent.x,extent.x);
    pair_hit(hit,p,ray,z,extent.y,extent.y);
    hit.w = max(hit.w,0.0001);
    return hit;
}

void fragment() {
    // UV is measured before bending. The two sides share the same
    // fractures, but more of the fresh red layer survives beneath.
    vec2 uv = UV*vec2(0.82,0.63);
    vec4 flakes = texture(fields,uv);
    vec4 grit = texture(fields,uv*3.47);
    vec4 grain = texture(fields,uv*vec2(6.31,1.81)+0.018*flakes.rg);
    float exposed = COLOR.r;
    float wear = COLOR.g;
    float fault = COLOR.b;
    float heat = COLOR.a;
    float ash = 0.62*flakes.b+0.22*grit.b+0.24*grain.b+0.13*flakes.a;
    float powder = smoothstep(0.79,0.95,ash+0.236*exposed+0.063*wear+0.15*fault);
    float pale = smoothstep(0.59,0.91,ash+0.089*exposed+0.032*grit.r);
    vec3 orange = mix(vec3(0.38,0.057,0.002),vec3(0.82,0.336,0.008),pale);
    orange *= (0.31+0.39*grit.r+0.39*grain.b);
    float contact = mix(0.5,1.0,smoothstep(0.0,0.27,min(wear,1.0-wear)));
    vec2 slope = 0.57*grit.rg+0.43*grain.rg-0.5;
    vec3 z = normalize(thickness.xyz);
    vec3 y = normalize(cross(z,span.xyz));
    vec3 x = cross(y,z);
    vec2 extent = 0.5*vec2(length(span.xyz),length(thickness.xyz));
    vec3 p = x*(extent.x*span.w)+z*(extent.y*thickness.w);
    vec3 grain_slope = to_view*(x*slope.x+y*slope.y);
    vec3 n = normalize(NORMAL+grain_slope*(0.085+powder*0.56));
    vec3 ray = transpose(to_view)*refract(-VIEW,n,0.545);
    vec4 rear = slip(p,ray,x,z,extent);
    vec3 out_dir = exit_ray(ray,rear.xyz);
    float tir = 1.0-smoothstep(0.79,0.87,dot(ray,rear.xyz));
    vec3 back = site+ray*rear.w;
    float path = rear.w;
    if (tir>0.0) {
        vec3 bounce = reflect(ray,rear.xyz);
        vec4 second = slip(p+ray*rear.w-0.0001*rear.xyz,bounce,x,z,extent);
        out_dir = normalize(mix(out_dir,exit_ray(bounce,second.xyz),tir));
        path += tir*second.w;
        back += bounce*(tir*second.w);
    }
    vec3 sky = backlight(to_view*out_dir);
    vec3 env = scene_light(-1,site,back,out_dir,sky,contact);
    vec3 sigma = mix(vec3(5.61,38.2,32.8),vec3(2.84,19.1,39.6),heat*heat);
    vec3 trans = exp(-path*sigma*(0.53+0.79*flakes.b));
    vec3 resin = mix(vec3(0.14,0.001,0.005),vec3(0.51,0.018,0.001),heat*heat);
    vec3 body = trans*env+resin*(1.0-exp(-path*12.0))*(0.31+flakes.b+0.26*grit.a);
    float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.5);
    vec3 spec = reflection(reflect(-VIEW,n),powder)*(0.17+1.09*fresnel);
    float shade = contact*(1.0-0.41*fault);
    ALBEDO = mix(0.093*resin,orange,powder)*shade;
    EMISSION = (body*(1.0-0.59*fresnel)+spec)*shade*(1.0-powder);
    NORMAL = n;
    ROUGHNESS = 0.21+0.52*powder+0.13*grit.a;
    SPECULAR = 0.25-0.13*powder;
}
