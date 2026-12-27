shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 axis;
uniform float span;
uniform vec4 vanes[3];
uniform vec4 joints[27];
uniform vec3 dye;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;

varying vec3 fibre;
varying vec3 site;
varying float pressure;
varying float contact;

void vertex() {
    int bundle = int(round(UV2.y));
    vec4 vane = vanes[bundle];
    float clock = TIME*0.81+phase*6.283-vane.w;
    float wave = 0.145*sin(clock);
    float bow = sin(PI*UV.y);
    float tilt = (PI/span)*wave*cos(PI*UV.y);
    // A transverse shear which vanishes at both welded ends. Its inverse
    // transpose gives the new surface normal even on a narrow edge.
    site = VERTEX;
    contact = 1.0;
    for (int j=0;j<9;j++) {
        vec4 anchor = joints[bundle*9+j];
        if (anchor.w<=0.0) break;
        vec3 delta = anchor.xyz-site;
        float dist = max(length(delta),0.0001);
        float cover = smoothstep(-0.42,0.81,dot(NORMAL,delta)/dist);
        contact = min(contact,1.0-0.84*cover*(1.0-smoothstep(0.51,2.17,dist/anchor.w)));
    }
    VERTEX += vane.xyz*(wave*bow);
    NORMAL = normalize(NORMAL-axis*(tilt*dot(vane.xyz,NORMAL)));
    fibre = normalize(mat3(MODELVIEW_MATRIX)*(axis+vane.xyz*(UV2.x+tilt)));
    pressure = 0.5+0.5*sin(clock+2.7*UV.y);
}

float bank(vec3 r,vec3 n,vec3 t,vec2 span_v) {
    vec2 gap = abs(vec2(dot(r,t),dot(r,cross(n,t))))-span_v;
    return (1.0-smoothstep(0.0,0.12,max(gap.x,gap.y)))*smoothstep(0.23,0.83,dot(r,n));
}

void fragment() {
    float t = UV.y;
    vec2 coords = UV*vec2(0.53,0.57)+vec2(COLOR.r,phase);
    vec4 grain = texture(striae,coords);
    vec4 dust = texture(cloud,vec2(site.x-0.44*site.z,site.y+0.41*site.z)*1.31+phase);
    vec4 silk = texture(striae,coords*vec2(2.16,0.63)+0.26);
    vec3 along = normalize(fibre);
    vec3 cross_v = normalize(cross(along,NORMAL)+vec3(0.0001));
    float rough = 0.17+0.35*wear+0.28*grain.a;
    vec3 n = normalize(NORMAL+rough*(cross_v*(grain.r-0.5)*0.46+along*(grain.g-0.5)*0.13));
    vec3 key = normalize(vec3(-0.65,0.76,0.57));
    float light = clamp(0.47+0.61*dot(key,n),0.0,1.0);
    float grazing = 1.0-clamp(dot(n,VIEW),0.0,1.0);
    float facing = dot(along,normalize(VIEW+key));
    float streak = exp2(-37.0*facing*facing);
    float neck = smoothstep(0.0,0.29,min(t,1.0-t));
    // Inside a bundle, follow a short refracted chord across the local
    // fibre. Its radius and inclination both affect the colour density.
    vec3 ray = refract(-VIEW,n,0.6165);
    vec2 delta = vec2(dot(ray,cross_v),dot(ray,n));
    vec2 entry = vec2(fract(UV.x*6.0)-0.5,0.8660254);
    float speed = max(0.001,dot(delta,delta));
    float proj = dot(delta,entry);
    float chord = min(3.4,(sqrt(max(0.0,proj*proj+speed*(1.0-dot(entry,entry))))-proj)/speed);
    vec2 sample_v = vec2(delta.x,dot(ray,along))*chord*(0.059+0.031*COLOR.g);
    vec3 wisps = texture(cloud,coords*vec2(0.52,1.68)+sample_v).rgb;
    float relief = 0.39*grain.b+0.24*silk.b+0.16*dust.r+0.21*wisps.b;
    float band = abs(t-0.51-0.41*sin(TIME*0.81+phase*6.283-0.86)-0.07*(dust.r-0.5));
    float flash = exp2(-96.0*band*band)*(0.22+0.78*relief);
    float clear = 0.21*COLOR.r+0.22*COLOR.b+0.14*pressure+0.37*dust.g+0.27*flash;
    vec3 mineral = mix(core_tint,pearl,smoothstep(0.21,0.94,clear));
    float density = (0.25+0.27*chord)*(0.59+0.34*COLOR.g+0.46*wisps.r);
    vec3 tint = exp2(-dye*(1.14-clear)*density);
    vec3 body = mineral*tint*(0.042+0.49*light+0.14*relief+0.119*wisps.g);
    body += mix(core_tint,pearl,relief)*(0.023+0.29*streak+0.084*pressure)*(0.11+0.97*relief);
    body += pearl*(0.071*grazing*grazing+0.12*dust.a+0.21*flash*relief*wisps.r);
    body += sqrt(tint)*pearl*streak*0.26*wisps.b*wisps.g;
    vec3 r = reflect(-VIEW,n);
    float side = bank(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.078,0.42));
    float top = bank(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.042,0.57));
    vec3 gloss = (vec3(1,0.94,0.83)*side+vec3(0.76,0.90,1)*top)*(0.19+0.49*relief);
    float occlusion = (0.22+0.78*neck)*(0.34+0.66*COLOR.b)*(0.41+0.71*COLOR.r);
    ALBEDO = (body+gloss)*occlusion*contact;
}
