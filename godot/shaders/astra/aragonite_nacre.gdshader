shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform vec3 pole;
uniform float phase;
uniform float wear;
uniform int n_cores;
uniform vec4 cores[20];
uniform vec4 poles[20];

varying vec3 site;
varying vec3 pole_view;
varying float contact;

void vertex() {
    site = VERTEX;
    pole_view = normalize(mat3(MODELVIEW_MATRIX)*pole);
    contact = 1.0;
    for (int i=0;i<min(n_cores,20);i++) {
        vec4 c = cores[i];
        vec4 stem = poles[i];
        vec3 delta = VERTEX-c.xyz;
        float reach = clamp(dot(stem.xyz,delta),0.0,stem.w);
        float gap = length(delta-stem.xyz*reach)/c.w;
        contact = min(contact,0.12+0.88*smoothstep(0.86,2.1,gap));
    }
}

// Optical thickness through pairs of reflecting mineral tablets. Average
// two orders, one from just below the skin and one from a deeper lamina.
vec3 orient(float thickness, float angle) {
    vec3 wavelengths = vec3(0.645,0.535,0.453);
    vec3 delay = 6.283185*3.22*thickness*angle/wavelengths;
    return 0.53+0.34*cos(delay)+0.13*cos(delay*1.93+0.36);
}

float bank(vec3 r,vec3 n,vec3 tangent,vec2 size,float blur) {
    vec2 p = abs(vec2(dot(r,tangent),dot(r,cross(n,tangent))))-size;
    return (1.0-smoothstep(-blur,blur,max(p.x,p.y)))*smoothstep(0.14,0.87,dot(n,r));
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 e = normalize(cross(pole_view,n)+vec3(0.0001));
    vec3 f = cross(n,e);
    vec2 uv = vec2(site.x-0.64*site.z,site.y+0.56*site.z);
    vec4 veil = texture(cloud,0.39*uv+phase);
    vec4 stain = texture(cloud,1.79*uv+vec2(site.z,phase));
    vec4 etch = texture(striae,vec2(dot(site,pole),site.z-site.x)*1.6+phase);
    vec4 grain = texture(cloud,uv*5.36+phase);
    float latitude = dot(site,pole)/length(site);
    float shift = latitude+0.10*(veil.r-0.5)+0.026*(stain.r-0.46);
    float level = 27.1*shift+phase;
    float layer = fract(level);
    float vis = 1.0-smoothstep(0.14,0.89,fwidth(level));
    float ledge = exp2(-37.0*layer)*vis;
    float worn = clamp(0.14+0.48*wear+0.48*stain.a,0.0,1.0);
    float micro = 0.028+0.039*worn;
    vec2 slope = 0.037*(veil.gb-0.5)+micro*(grain.rg-0.5)+0.055*(etch.rg-0.5);
    slope.y += ledge*(0.059+0.10*stain.r);
    vec3 m = normalize(n+e*slope.x+f*slope.y);
    vec3 key = normalize(vec3(-0.74,0.63,0.64));
    vec3 r = reflect(-VIEW,m);
    float cosine = clamp(dot(VIEW,m),0.0,1.0);
    float light = clamp(0.49+0.54*dot(key,m),0.005,1.0);
    float rim = pow(1.0-cosine,2.8);
    float optical = sqrt(1.0-(1.0-cosine*cosine)/2.59);
    float thickness = 0.432+0.14*veil.r+0.084*shift+0.031*stain.r+0.011*layer*vis;
    vec3 iridescence = orient(thickness,optical);
    float lamp = bank(r,vec3(-0.49,0.64,0.59),vec3(0.77,0,0.64),vec2(0.24,0.12),0.12);
    float strip = bank(r,vec3(0.82,0.19,0.54),vec3(0.54,0,-0.84),vec2(0.083,0.48),0.15);
    float foot = bank(r,vec3(-0.67,-0.65,0.36),vec3(0.47,0,0.88),vec2(0.26,0.051),0.11);
    float wash = smoothstep(-0.54,0.96,0.84*r.y-0.26*r.x);
    vec3 rose = mix(vec3(0.95,0.71,0.61),vec3(0.42,0.61,0.78),0.64-0.42*m.y);
    vec3 mineral = mix(pearl,core_tint,0.18+0.35*smoothstep(-0.53,0.41,shift));
    vec3 scattered = mineral*(0.082+0.34*light+0.093*rim)*(0.65+0.32*veil.b+0.16*grain.b);
    vec3 silk = mix(rose,iridescence,0.76)*(0.052+0.49*wash+0.13*light+0.12*rim);
    vec3 body = scattered+silk+mineral*0.036*etch.b-ledge*0.024;
    vec3 banks = vec3(1.0,0.92,0.79)*(lamp*1.54+foot*0.63)+vec3(0.79,0.9,1)*strip*0.83;
    float advance = 0.411-0.284*sin(TIME*0.62+phase*6.283);
    float shadow = smoothstep(advance-0.28,advance+0.26,0.34+0.94*shift);
    float edge = exp2(-12.0*abs(0.31+shift-advance));
    vec3 aged = mix(body,body*(0.46+0.79*core_tint),0.87*edge*stain.g);
    ALBEDO = contact*(aged+banks*(0.47+0.59*iridescence))*(1.0-0.63*shadow);
}
