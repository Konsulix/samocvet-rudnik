shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform int mark;
uniform int major;

#include "res://shaders/astra/realgar_ray.gdshaderinc"

varying vec3 site;
varying vec4 local_point;
varying flat vec4 spin;
varying flat vec3 facet;
varying flat mat3 to_view;
varying flat vec4 cell;
varying flat vec4 diagonals;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    local_point = CUSTOM0;
    spin = CUSTOM1;
    facet = to_axes(spin,NORMAL);
    int id = int(UV.x+0.5);
    cell = texelFetch(hulls,ivec2(0,id),0);
    diagonals = texelFetch(hulls,ivec2(1,id),0);
}

// A soft strip has edges, so a specular response can cross an entire
// growth face while the next face remains dark.
float panel(vec3 r, vec3 axis, vec3 along, vec2 size, float blur) {
    vec2 a = abs(vec2(dot(r,along),dot(r,cross(along,axis))));
    float edge = max(a.x-size.x,a.y-size.y);
    return smoothstep(-blur,blur,-edge)*smoothstep(0.25,0.56,dot(r,axis));
}

vec3 reflection(vec3 r, float rough) {
    float softness = 0.042+0.28*rough;
    float key = panel(r,vec3(-0.49,0.61,0.62),vec3(0.79,0,0.61),vec2(0.47,0.157),softness);
    float arch = panel(r,vec3(0.23,0.89,-0.39),vec3(0.86,0,0.51),vec2(0.65,0.16),softness);
    float rim = panel(r,vec3(0.93,0.17,0.33),vec3(-0.33,0,0.94),vec2(0.085,0.64),softness);
    float strip = panel(r,vec3(-0.82,0.15,-0.55),vec3(-0.56,0,0.83),vec2(0.14,0.66),softness);
    vec3 silk = vec3(0.73,0.77,0.87)*(0.004+0.022*smoothstep(-0.41,0.59,r.y));
    return silk+(1.0-rough*0.68)*(vec3(1.0,0.91,0.81)*(key*0.52+arch*0.9)
            +vec3(0.73,0.84,1.0)*rim*0.5+vec3(1.0,0.81,0.64)*strip*0.88);
}

vec3 backlight(vec3 r) {
    float window = smoothstep(0.36,0.97,dot(r,vec3(-0.32,0.61,-0.72)));
    float lamp = smoothstep(0.56,0.96,dot(r,vec3(0.81,0.19,-0.55)));
    float hall = 0.07+0.49*smoothstep(-0.44,0.53,r.y)+1.85*window+1.05*lamp;
    return hall*vec3(1.0,0.86,0.79);
}

// A former, smaller generation terminated inside the present crystal.
// The two sloping roof planes meet before the modern outer truncation.
vec3 phantom(vec3 p, vec3 d, float reach, float h, float tint, vec3 sigma) {
    vec3 n = vec3(cell.x,1.0,cell.y);
    vec3 a = n + vec3(0.61,0,0);
    vec3 b = n - vec3(0.61,0,0);
    float top = 0.72*h;
    float ta = (top-dot(p,a))/(dot(d,a)+0.00001);
    float tb = (top-dot(p,b))/(dot(d,b)+0.00001);
    vec3 ca = p+d*ta;
    vec3 cb = p+d*tb;
    float t = ca.x>=0.0 && ta>0.0 && (ta<tb || cb.x>0.0 || tb<=0.0) ? ta : tb;
    vec3 pos = p+d*t;
    vec2 uv = pos.xz*0.48+tint;
    vec4 flakes = textureLod(fields,uv,1.4);
    float span = max(abs(pos.x),abs(pos.z)*0.82/cell.w);
    float ink = (1.0-smoothstep(0.58,0.76,span))*(0.39+0.73*flakes.b+flakes.a);
    ink *= smoothstep(0.0,0.041,min(t,reach-t));
    return vec3(2.2,0.59,0.075)*exp(-sigma*clamp(t,0.0,reach)*0.66)*ink;
}

void fragment() {
    int id = int(UV.x+0.5);
    float radius = UV.y;
    vec3 p = local_point.xyz;
    float h = local_point.w;
    float roll = COLOR.r;
    float wear = COLOR.g;
    float heat = COLOR.b;
    float chip = COLOR.a;
    vec3 axis_y = normalize(vec3(cell.x,1.0,cell.y));
    float level = (p.y+dot(p.xz,cell.xy)) / h;
    vec3 grain = abs(facet.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0);
    vec3 u = normalize(cross(grain,facet));
    vec3 v = cross(facet,u);
    vec2 face = vec2(dot(p,u),dot(p,v))*vec2(0.31,0.27)+vec2(roll,3.8*roll);
    vec4 growth = texture(fields,face);
    vec2 slopes = 2.0*growth.rg-1.0;
    float aspect = smoothstep(0.21,0.82,growth.b);
    float scuff = wear*(0.28+0.72*aspect)+chip*0.19;
    vec2 bow = (vec2(p.x+p.z,p.y-h*0.5))*0.008*wear;
    vec2 slope = slopes*(0.014+0.125*scuff)+bow;
    vec3 n = normalize(facet+u*slope.x+v*slope.y);
    vec3 nview = to_view*rotate_q(spin,n);
    float nv = clamp(dot(nview,VIEW),0.0,1.0);
    vec3 in_dir = to_axes(spin,transpose(to_view)*(-VIEW));
    vec3 ray = refract(in_dir,n,0.545);
    vec4 rear = escape(p,ray,id,h,cell,diagonals);
    float dist = rear.w;
    vec3 hit = p+ray*dist;
    float incidence = dot(ray,rear.xyz);
    float tir = 1.0-smoothstep(0.8,0.87,incidence);
    vec3 bounced = reflect(ray,rear.xyz);
    vec4 second = escape(hit-0.0002*rear.xyz,bounced,id,h,cell,diagonals);
    vec3 end = hit+bounced*second.w;
    vec3 leave = refract(ray,-rear.xyz,1.83);
    vec3 leave2 = refract(bounced,-second.xyz,1.83);
    vec3 out1 = dot(leave,leave)>0.01 ? leave : ray;
    vec3 out2 = dot(leave2,leave2)>0.01 ? leave2 : reflect(bounced,second.xyz);
    vec3 out_dir = rotate_q(spin, tir>0.5 ? out2 : out1);
    vec3 back = site+rotate_q(spin,(tir>0.5 ? end : hit)-p)*radius;

    vec3 mid = p+ray*(0.51*dist);
    vec2 cloud_uv = vec2(mid.x+0.39*mid.z, mid.y-mid.z*0.62)*0.33+roll;
    vec4 cloudy = textureLod(fields,cloud_uv,1.9);
    vec4 mottled = textureLod(fields,cloud_uv*2.83+0.82*mid.z,1.35);
    float fog = mix(cloudy.b,mottled.b,0.32);
    float hot = clamp(heat+(fog-0.5)*0.38,0.0,1.0);
    float scale = (0.55+1.21*radius)*(0.80+0.4*wear);
    vec3 dye = mix(vec3(0.76,5.14,4.76),vec3(0.15,1.48,4.25),hot);
    vec3 sigma = scale*dye*(0.69+0.72*fog);
    float top = textureLod(bed_map,0.5+site.xz/cover,0.0).r;
    float contact = mix(0.29,1.0,smoothstep(-0.025,0.05+radius*0.49,site.y-top));
    vec3 env = scene_light(id,site,back,out_dir,backlight(to_view*out_dir),contact);
    vec3 light = env*mix(vec3(1),0.73*exp(-sigma*second.w),tir);
    vec3 t = exp(-sigma*dist);
    vec3 body = t*light;
    // Reddish return from the absorbing, cloudy body and flecks
    // caught on a slanted cleavage sheet inside this path.
    float lit = smoothstep(-0.81,0.94,dot(to_view*rotate_q(spin,rear.xyz),vec3(-0.33,0.68,-0.65)));
    vec3 resin = mix(vec3(0.132,0.002,0.006),vec3(0.61,0.048,0.001),hot);
    float density = 1.0-exp(-2.2*dist*scale);
    float scattering = (0.21+lit*0.76)*(0.57+fog+0.36*cloudy.a)*density;
    body += resin*scattering*(0.78+0.22*t.r);
    vec3 sheet = vec3(0.39,-0.14,1.0);
    float mid_t = (0.13+0.31*(roll-0.5)-dot(p,sheet))/(dot(ray,sheet)+0.00001);
    vec3 vein = p + ray*clamp(mid_t,0.0,dist);
    vec4 flakes = textureLod(fields,vein.xy*vec2(0.45,0.31)+roll*3.0,1.2);
    float split = smoothstep(0.0,0.12,min(mid_t,dist-mid_t));
    float veil = split*flakes.a*(0.18+0.82*wear);
    body += veil*exp(-sigma*clamp(mid_t,0.0,dist))*vec3(0.89,0.38,0.12);
    if (mark==2 && id<major) body += phantom(p,ray,dist,h,roll,sigma);
    float dust = 0.0;
    if (mark==1 && id<major) {
        float deposit = level + 0.38*(growth.b-0.5)+0.24*(growth.a-0.18);
        dust = smoothstep(0.68,0.90,deposit)*(0.68+0.32*growth.r);
    }
    float fresnel = pow(1.0-nv,3.5);
    vec3 refl = reflection(reflect(-VIEW,nview),scuff);
    vec3 spec = refl*(0.22+1.41*fresnel+chip*0.44)*(1.0-0.92*dust);
    float shade = contact*(0.71+0.29*smoothstep(-0.17,0.29,bed_y(site)));
    NORMAL = nview;
    ALBEDO = mix(resin*(0.073+0.09*wear),vec3(0.95,0.35,0.017)*(0.62+growth.r),dust)*shade;
    EMISSION = (body*(1.0-0.63*fresnel)*(1.0-dust)+spec)*shade;
    ROUGHNESS = 0.155+0.22*scuff+0.46*dust;
    SPECULAR = (0.32-0.19*dust)*shade;
}
