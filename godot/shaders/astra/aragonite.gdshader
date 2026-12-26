shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 dye;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;
uniform int n_cores;
uniform vec4 cores[12];
uniform vec4 poles[12];

varying flat vec4 spin;
varying flat mat3 frame;
varying vec3 site;
varying vec3 cut_n;
varying vec4 cell;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/aragonite_ray.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    cell = CUSTOM0;
    site = VERTEX;
    cut_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
    contact = 1.0;
    for (int j=0; j<min(n_cores,12); j++) {
        if (j==int(round(UV.y))) continue;
        vec4 c = cores[j];
        vec4 b = poles[j];
        vec3 delta = VERTEX-c.xyz;
        float len = clamp(dot(delta,b.xyz),0.38*c.w,b.w-0.18*c.w);
        float gap = length(delta-len*b.xyz)/c.w;
        float shadow = smoothstep(0.73,2.1,gap);
        contact = min(contact,0.27+0.73*shadow);
    }
}

// Long banks give polished faces mobile reflections. They are sampled
// again, dimmer, on passage through the rear facets.
vec3 studio(vec3 r) {
    float ceiling = smoothstep(-0.45,0.87,r.y-0.26*r.x);
    float wall = smoothstep(0.51,0.98,-r.z+0.33*r.x);
    float key = panel(r,vec3(-0.26,0.83,0.49),vec3(0.88,0.0,0.467),vec2(0.45,0.095),0.09);
    float thin = panel(r,vec3(0.515,-0.23,0.824),vec3(0.847,0,-0.53),vec2(0.039,0.54),0.052);
    float low = panel(r,vec3(-0.81,-0.41,0.41),vec3(0.452,0,0.899),vec2(0.12,0.068),0.093);
    return bank_light(r)*0.89 + vec3(0.51,0.69,0.91)*(0.42*ceiling+0.21*wall+thin*5.7)
            + vec3(1,0.88,0.74)*(key*7.8+low*4.9);
}

vec3 cloud_at(vec3 p, float seed, float lod) {
    vec2 sample_uv = p.xy*vec2(0.31,0.22)+p.z*vec2(-0.14,0.29);
    return textureLod(cloud, sample_uv+vec2(seed,phase),lod).rgb;
}

vec3 interior(vec3 p, vec3 ray, vec3 view, vec3 n, float pixel, vec4 relief, vec4 tint_v, vec4 sizes) {
    float radius = sizes.x;
    float h = cell.w;
    float seed = tint_v.g;
    float fine = 1.0-smoothstep(0.029,0.14,radius);
    float lod = clamp(log2(max(pixel,0.002)*201.0),0.22,5.6);
    vec3 axis = frame[1];
    float light = clamp(0.51+0.42*n.y-0.37*n.x+0.13*n.z,0.08,1.0);
    float comb = dot(axis,normalize(view+vec3(-0.71,0.37,0.60)));
    float gleam = exp2(-34.0*comb*comb);
    vec4 far_wall = vec4(-cut_n,1.29);
    if (radius>0.042) far_wall = boundary(p,ray,h,sizes.z,sizes.w);
    vec3 back = p+ray*far_wall.w;
    vec3 reflected = reflect(ray,far_wall.xyz);
    float turn = 1.0-smoothstep(0.731,0.829,dot(ray,far_wall.xyz));
    float path = far_wall.w;
    vec3 out_ray = ray;
    vec3 exit_n = far_wall.xyz;
    vec3 exit_p = back;
    if (turn>0.0 && radius>=0.094) {
        vec4 second = boundary(back-0.004*far_wall.xyz,reflected,h,sizes.z,sizes.w);
        path += second.w*turn;
        out_ray = normalize(mix(ray,reflected,turn));
        exit_n = normalize(mix(exit_n,second.xyz,turn)+out_ray*0.0001);
        exit_p += reflected*second.w*turn;
    }
    vec3 outside = refract(out_ray,-exit_n,IOR);
    bool trapped = dot(outside,outside)<0.0001;
    if (trapped) outside = reflect(out_ray,exit_n);
    vec3 wall = frame*far_wall.xyz;
    float b = clamp(0.5+0.42*wall.y-0.34*wall.x+0.22*(frame*reflected).y,0.0,1.0);
    float backlight = 0.036+0.54*b*b;
    vec3 distant = frame*outside;
    vec3 env = studio(distant);
    vec3 incoming_light = pearl*(backlight+0.12*smoothstep(-0.46,0.81,distant.y));
    incoming_light += env*(trapped ? 0.10 : 0.17);
    if (radius>=0.094 && !trapped) {
        vec3 exit_site = site+rotate_by(spin,exit_p-p)*radius;
        vec4 subject = beyond(exit_site,rotate_by(spin,outside),int(round(sizes.y)));
        incoming_light = mix(incoming_light,subject.rgb,subject.a*0.93);
    }
    // Sample at three fractions of the actual refracted chord. Cloud
    // scatter broadens the coloured heel and leaves clear lateral windows.
    vec3 mid = mix(p,back,0.47);
    vec3 veil = cloud_at(mid,seed,lod);
    vec4 chips = textureLod(cloud,mid.zy*vec2(0.37,0.18)+mid.x*0.16+seed,lod);
    float silk_v = veil.b;
    if (radius>=0.072) {
        vec3 early = cloud_at(mix(p,back,0.22),seed,lod);
        vec3 late = cloud_at(mix(p,back,0.81),seed,lod);
        veil = 0.47*veil+0.29*early+0.24*late;
        silk_v = 0.56*silk_v+0.27*early.b+0.17*late.b;
    }
    float level = clamp(mid.y/h,0.0,1.0);
    float cloudy = smoothstep(0.33,0.83,veil.r*0.72+chips.r*0.28);
    float haze = tint_v.r;
    float root = 1.0-smoothstep(0.08,0.52,level);
    float strata = level+0.12*(veil.r-0.5)+0.035*(silk_v-0.5)+0.10*(seed-0.5);
    float band = 1.0-smoothstep(0.46,0.83,strata);
    float tint = (0.18+0.78*band+0.44*root+0.32*cloudy)*(1.12-0.36*tint_v.b);
    float thickness = path*(0.39+0.5*min(radius,0.39))*(1.15-0.34*seed);
    vec3 filter_v = exp2(-dye*tint*thickness);
    float milk = clamp(0.066+0.42*haze+0.49*cloudy+0.35*fine+0.13*silk_v,0.0,0.93);
    float scatter = 1.0-exp2(-milk*path*1.28);
    vec3 mineral = mix(pearl,core_tint,0.75*band+0.19*root);
    float fibres = smoothstep(0.18,0.81,0.72*silk_v+0.28*relief.b);
    float luminous = 0.22+0.39*light+0.28*b+0.11*gleam+0.18*cloudy;
    vec3 body = mix(filter_v*incoming_light,sqrt(filter_v)*mineral*luminous,scatter);
    body += mineral*(0.14+0.41*gleam)*fibres*(0.19+0.49*milk);
    body += pearl*chips.a*chips.g*(0.08+0.56*b+0.14*gleam);
    float inside = 1.0-smoothstep(0.013,0.083+pixel,abs(h-back.y));
    body += filter_v*pearl*inside*0.098;
    body *= mix(0.30,1.0,smoothstep(0.00,0.77,level));
    body *= mix(0.34,1.0,contact);
    return body;
}

void fragment() {
    vec3 p = cell.xyz;
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    vec3 normal = normalize(cut_n);
    vec3 tangent = normalize(cross(abs(normal.y)<0.88 ? AXIS : vec3(0,0,1),normal));
    vec3 up = cross(normal,tangent);
    vec2 coord = vec2(dot(p,tangent),dot(p,up))*vec2(0.46,0.19)+vec2(COLOR.g,phase);
    vec4 grain = texture(striae,coord);
    vec2 ripple = texture(striae,coord*0.37+0.28).rg;
    float rough = clamp(0.13+0.54*wear+0.27*COLOR.r+0.65*(0.54-grain.a),0.02,1.0);
    vec2 slope = (grain.rg-0.5)*vec2(0.19,0.26)+(ripple-0.5)*vec2(0.068,0.094);
    slope += (fract(coord*0.31)-0.5)*0.027;
    vec3 local = normalize(normal+rough*(tangent*slope.x+up*slope.y));
    vec3 n = frame*local;
    vec3 v = normalize(VIEW);
    vec3 d = refract(-v*frame,local,1.0/IOR);
    vec3 body = interior(p,d,v,n,pixel,grain,COLOR,vec4(UV,UV2));
    vec3 mirror = normalize(reflect(-v,n)-vec3(0.10*VERTEX.xy,0.0));
    vec3 reflection = studio(mirror);
    float facing = clamp(dot(n,v),0.0,1.0);
    float fresnel = 0.062+0.48*pow(1.0-facing,4.7);
    float scratches = smoothstep(0.32,0.61,grain.a);
    float bright = (0.65+0.35*contact)*(0.84+0.29*scratches-0.22*rough);
    vec3 gloss = reflection*(bright*fresnel);
    ALBEDO = body*(1.0-0.73*fresnel)+gloss;
}
