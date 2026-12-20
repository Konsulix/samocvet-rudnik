shader_type spatial;
render_mode unshaded, cull_back;

// The same nine slabs clip the CPU mesh and the transmitted ray.
// Use the specimen's local field beyond the exit, with no screen copy.
uniform vec3 cuts[9];
uniform bool red;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;

varying vec3 site;
varying vec4 local;
varying flat vec4 spin;
varying flat mat3 to_view;

void vertex() {
    site = VERTEX;
    local = CUSTOM0;
    spin = CUSTOM1;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = m/length(m[0]);
}

vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

vec3 studio(vec3 d) {
    float panel = smoothstep(0.82,0.96,dot(d,normalize(vec3(-0.74,0.66,0.45))));
    float strip = 1.0-smoothstep(0.038,0.091,abs(d.x+0.29*d.y-0.44*d.z-0.42));
    float low = smoothstep(0.87,0.99,dot(d,normalize(vec3(0.45,-0.51,-0.76))));
    return vec3(0.11,0.13,0.17)*(1.0+d.y)+vec3(3.9,3.8,3.6)*panel
            +vec3(2.2,2.4,2.9)*strip+vec3(1.7,1.08,0.53)*low;
}

void fragment() {
    vec2 uv = vec2(site.x+0.54*site.z,site.y-0.61*site.z);
    vec4 flaw = texture(fields,uv*3.71);
    vec4 tooth = texture(fields,uv*11.3);
    float edge = 1.0-smoothstep(0.0,0.071+0.048*flaw.r,UV.x);
    vec3 chips = vec3(flaw.rg-0.5,tooth.g-0.5);
    vec3 n = normalize(NORMAL+chips*(0.058+0.11*COLOR.g+0.36*edge));
    if (dot(n,VIEW)<0.001) { n = NORMAL; }
    float ior = red ? 1.78 : 1.63;
    vec3 beam = refract(-VIEW,n,1.0/ior);
    vec3 d = rotate_q(vec4(-spin.xyz,spin.w),transpose(to_view)*beam);
    float dist = 5.0;
    vec3 back = vec3(0.0,0.0,1.0);
    for (int i=0;i<9;i++) {
        float speed = dot(cuts[i],d);
        vec3 face = cuts[i]*sign(speed);
        float t = (1.0-dot(face,local.xyz))/max(0.0001,abs(speed));
        if (t<dist) {
            dist = t;
            back = face;
        }
    }
    dist = max(dist,0.0);
    vec3 exit_n = to_view*rotate_q(spin,normalize(back));
    vec3 out_ray = refract(beam,-exit_n,ior);
    bool trapped = dot(out_ray,out_ray)<0.1;
    if (trapped) { out_ray = reflect(beam,exit_n); }
    vec3 hit = site+transpose(to_view)*(beam*(dist*local.w)+out_ray*0.095);
    vec2 probe = texture(surrounds,(hit-volume_origin)*volume_scale+0.5).rg;
    // A fractured veil sampled inside the crystal. The plane cuts the
    // optical path only when the crossing lies between entry and exit.
    vec3 plane = vec3(0.49,1.0,-0.32);
    float rate = dot(d,plane);
    float cross_at = (COLOR.r-0.5-dot(plane,local.xyz))*sign(rate)/max(abs(rate),0.001);
    float inside = smoothstep(0.0,0.07,min(cross_at,dist-cross_at));
    vec3 p = local.xyz+d*clamp(cross_at,0.0,dist);
    vec4 mist = texture(fields,p.xz*0.63+COLOR.r);
    float veil = inside*smoothstep(0.46,0.87,mist.b+0.31*mist.a);
    float path = dist*local.w*(0.72+0.53*COLOR.r);
    vec3 absorb = red ? vec3(5.2,19.7,16.3) : vec3(20.8,10.6,1.9);
    vec3 trans = exp(-absorb*path);
    vec3 env = vec3(0.39+0.32*out_ray.y)+0.26*studio(out_ray);
    env *= 1.0-0.78*probe.g;
    env += vec3(0.29,0.145,0.06)*probe.r;
    vec3 body = trans*env*(trapped ? 0.51 : 0.93);
    vec3 scatter = red ? vec3(0.13,0.009,0.003) : vec3(0.033,0.137,0.47);
    body += scatter*(1.0-trans)*(0.35+0.44*COLOR.b+0.22*flaw.b);
    body += veil*exp(-absorb*local.w*max(0.0,cross_at))*0.26;
    float f = pow((ior-1.0)/(ior+1.0),2.0);
    float reflectance = mix(f,1.0,pow(1.0-clamp(dot(n,VIEW),0.0,1.0),5.0));
    vec3 light = studio(reflect(-VIEW,n));
    float exposed = smoothstep(-0.25,0.75,local.y);
    float shade = (0.32+0.58*exposed)*(0.69+0.53*flaw.b)*(1.0-0.44*tooth.a);
    body *= red ? vec3(0.69,0.56,0.39) : vec3(0.69,0.88,1.25);
    ALBEDO = (mix(body,light,reflectance)+edge*0.046*tooth.b)*shade;
}
