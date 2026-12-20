shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform vec3 bed;
uniform vec4 bases[12];
uniform vec4 axes[12];
uniform int count;
uniform int zone;
uniform float grape;
uniform sampler2D rock_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying flat vec3 east;
varying flat vec3 up;
varying flat vec3 north;

void vertex() {
    float phase = TIME*(0.66+0.38*COLOR.g)+6.283185*COLOR.r;
    VERTEX.x += 0.011*cos(phase)*COLOR.b;
    VERTEX.y += 0.027*sin(phase)*COLOR.b;
    site = VERTEX;
    east = normalize(MODELVIEW_MATRIX[0].xyz);
    up = normalize(MODELVIEW_MATRIX[1].xyz);
    north = normalize(MODELVIEW_MATRIX[2].xyz);
}

// A ray leaving the sphere sees the specimen itself. Reuse the quartz
// axes and the inclined agate plane, avoiding a copy of the framebuffer.
vec4 sample_stone(vec3 p, vec3 ray) {
    float nearest = 5.0;
    vec4 result = vec4(0.0);
    float grade = ray.y+0.22*ray.z-bed.x*ray.x;
    float t = (bed.x*p.x-0.22*p.z-p.y)/min(grade,-0.0001);
    vec3 ground = p+ray*clamp(t,0.0,5.0);
    if (grade < -0.003 && t>0.0 && length(ground.xz/bed.yz)<1.02) {
        nearest = t;
        vec3 layer = textureLod(rock_map,ground.xz*0.48,3.0).rgb;
        float value = textureLod(veils,ground.xz*0.88,2.0).g;
        result = vec4(layer*vec3(0.83,0.58,1.09)*(0.47+value),0.68);
    }
    for (int i=0; i<12; ++i) {
        if (i>=count) break;
        vec4 a = axes[i];
        vec4 b = bases[i];
        vec3 w = p-b.xyz;
        float da = dot(ray,a.xyz);
        float s = (da*dot(w,ray)-dot(w,a.xyz))*a.w/max(0.009,1.0-da*da*a.w);
        vec3 delta = a.xyz*clamp(s,0.0,1.06)-w;
        float travel = dot(delta,ray);
        vec3 v = delta-travel*ray;
        float r = b.w*(0.93-0.77*smoothstep(0.91,1.19,s));
        float r2 = dot(v,v)/(r*r);
        if (s<1.17 && r2<1.0 && travel>0.0 && travel<nearest) {
            nearest = travel;
            vec3 cut = normalize(v+ray*r*sqrt(max(0.00001,1.0-r2)));
            float facet = floor(3.0*dot(cut,vec3(-0.74,0.51,0.44))+0.5)/3.0;
            vec3 dye = mix(vec3(0.16,0.044,0.54),vec3(0.47,0.03,0.49),grape);
            if (zone==1) dye = mix(vec3(0.86,0.39,0.095),dye,smoothstep(0.18,0.46,s));
            if (zone==2) dye = mix(dye,vec3(0.09,0.52,0.85),smoothstep(0.71,0.96,s));
            vec3 quartz = dye*(0.44+0.29*facet)+vec3(0.36,0.37,0.47)*smoothstep(0.75,0.97,r2);
            result = vec4(quartz,0.83);
        }
    }
    return result;
}

void fragment() {
    mat3 local = transpose(mat3(east,up,north));
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    float f = clamp(dot(eye,n),0.0,1.0);
    // Exact chord and exit normal of the glass ball. The back surface
    // produces the inversion of the scene inside the lens.
    vec3 inner = refract(-eye,n,0.68493);
    vec3 chord = inner*(-2.0*dot(inner,n));
    vec3 rear = normalize(n+chord);
    vec3 outgoing = refract(inner,-rear,1.46);
    vec4 seen = sample_stone(site+local*chord*UV.x,local*outgoing);
    vec3 sky = vec3(0.06,0.069,0.079)*(0.94+0.74*outgoing.y);
    vec3 body = mix(sky,seen.rgb,seen.a);
    float fresnel = 1.0-smoothstep(0.12,0.62,f);
    float ring = 1.0-smoothstep(0.24,0.49,f);
    float ridge = 1.0-smoothstep(0.04,0.19,f);
    body *= 1.0-0.91*fresnel;
    vec3 mirror = reflect(-eye,n);
    // A finite studio softbox shifts slightly from one bead to the next.
    vec3 center = transpose(local)*site-n*UV.x;
    vec3 lamp = normalize(vec3(-2.8,3.2,1.35)-center*0.68);
    float key = dot(mirror,lamp);
    float window = smoothstep(0.862,0.981,key);
    float strip = smoothstep(0.953,0.992,dot(mirror,normalize(vec3(0.78,0.38,-0.43))));
    float rim = smoothstep(0.61,0.98,mirror.y)*(1.0-smoothstep(0.72,0.94,f));
    float pool = smoothstep(0.65,0.93,dot(rear,normalize(vec3(0.41,-0.69,-0.59))));
    float caustic = smoothstep(0.64,0.96,dot(n,normalize(vec3(0.46,-0.76,0.45))))
                     * (1.0-smoothstep(0.02,0.18,abs(f-0.51)));
    vec3 spec = vec3(1.05,1.04,1.0)*(1.55*window+0.52*caustic)
              + vec3(0.79,0.91,1.06)*(0.37*rim+0.92*strip+0.21*ridge);
    body += vec3(0.19,0.21,0.23)*pool*(1.0-fresnel);
    float foot = UV.y*smoothstep(0.52,0.96,-n.y);
    float glint = min(1.0,window+strip+0.70*caustic+0.48*rim);
    ALPHA = clamp(0.24+0.48*seen.a+0.67*ring+glint+0.21*foot,0.0,0.99);
    ALBEDO = body*(1.0-0.41*foot)+spec;
}
