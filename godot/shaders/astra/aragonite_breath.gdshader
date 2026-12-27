shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 axis;
uniform float span;
uniform vec4 vanes[3];
uniform vec3 dye;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;

varying vec3 fibre;
varying vec3 site;
varying float pressure;

void vertex() {
    vec4 vane = vanes[int(round(UV2.y))];
    float clock = TIME*0.81+phase*6.283-vane.w;
    float wave = 0.145*sin(clock);
    float bow = sin(PI*UV.y);
    float tilt = (PI/span)*wave*cos(PI*UV.y);
    // A transverse shear which vanishes at both welded ends. Its inverse
    // transpose gives the new surface normal even on a narrow edge.
    site = VERTEX;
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
    vec2 coords = UV*vec2(0.78,0.38)+vec2(COLOR.r,phase);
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
    float relief = 0.53*grain.b+0.31*silk.b+0.16*dust.r;
    float clear = 0.27*COLOR.r+0.27*COLOR.b+0.14*pressure+0.25*dust.g;
    vec3 mineral = mix(core_tint,pearl,smoothstep(0.21,0.94,clear));
    vec3 tint = exp2(-dye*(1.16-clear)*(0.68+0.33*COLOR.g));
    vec3 body = mineral*tint*(0.089+0.62*light+0.18*relief);
    body += mix(core_tint,pearl,relief)*(0.023+0.29*streak+0.084*pressure)*(0.11+0.97*relief);
    body += pearl*(0.082*grazing*grazing+0.065*dust.a);
    vec3 r = reflect(-VIEW,n);
    float side = bank(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.078,0.42));
    float top = bank(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.042,0.57));
    vec3 gloss = (vec3(1,0.94,0.83)*side+vec3(0.76,0.90,1)*top)*(0.24+0.56*relief);
    float occlusion = (0.19+0.81*neck)*(0.34+0.66*COLOR.b)*(0.46+0.68*COLOR.r);
    ALBEDO = (body+gloss)*occlusion;
}
