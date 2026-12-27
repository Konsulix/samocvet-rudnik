shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform vec3 pole;
uniform float phase;
uniform float wear;
uniform float dark;
uniform float births[20];
uniform int n_cores;
uniform vec4 cores[20];
uniform vec4 poles[20];

varying vec3 site;
varying vec3 pole_view;
varying float contact;

void vertex() {
    float advance = 0.411-0.284*sin(TIME*0.62+phase*6.283);
    // As the fan retracts, the loosened lips seat back under the skin.
    // The closed pearl behind them never changes shape.
    if (COLOR.r<0.5) {
        vec3 u = normalize(VERTEX);
        float latitude = dot(u,pole);
        float s = clamp((0.34+0.94*latitude-advance+0.42)/0.60,0.0,1.0);
        float scale_v = 0.907+0.093*(3.0-2.0*s)*s*s;
        float slope_v = (0.093*0.94*6.0/0.60)*s*(1.0-s);
        NORMAL = normalize(NORMAL-(pole-u*latitude)*(dot(NORMAL,u)*slope_v/scale_v));
        VERTEX *= scale_v;
    }
    site = VERTEX;
    pole_view = normalize(mat3(MODELVIEW_MATRIX)*pole);
    contact = 1.0;
    for (int i=0;i<min(n_cores,20);i++) {
        vec4 c = cores[i];
        vec4 stem = poles[i];
        stem.w *= 0.055+0.945*smoothstep(advance-0.15,advance+0.235,births[i]);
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
    float level = 13.1*shift+phase;
    float layer = fract(level+0.5)-0.5;
    float vis = 1.0-smoothstep(0.14,0.89,fwidth(level));
    float ledge = exp2(-72.0*layer*layer)*vis;
    float worn = clamp(0.14+0.48*wear+0.48*stain.a,0.0,1.0);
    float micro = 0.011+0.018*worn;
    vec2 slope = 0.032*(veil.gb-0.5)+micro*(grain.rg-0.5)+0.032*(etch.rg-0.5);
    slope.y += ledge*(0.018+0.046*stain.r);
    vec3 m = normalize(n+e*slope.x+f*slope.y);
    vec3 key = normalize(vec3(-0.74,0.63,0.64));
    vec3 r = reflect(-VIEW,m);
    float cosine = clamp(dot(VIEW,m),0.0,1.0);
    float light = clamp(0.49+0.54*dot(key,m),0.005,1.0);
    float rim = pow(1.0-cosine,2.8);
    float optical = sqrt(1.0-(1.0-cosine*cosine)/2.59);
    float thickness = 0.584+0.13*veil.r+0.143*shift+0.034*stain.r+0.009*ledge;
    vec3 iridescence = orient(thickness,optical);
    float lamp = bank(r,vec3(-0.49,0.64,0.59),vec3(0.77,0,0.64),vec2(0.32,0.19),0.13);
    float strip = bank(r,vec3(0.82,0.19,0.54),vec3(0.54,0,-0.84),vec2(0.096,0.62),0.115);
    float foot = bank(r,vec3(-0.67,-0.65,0.36),vec3(0.47,0,0.88),vec2(0.26,0.051),0.11);
    float wash = smoothstep(-0.22,0.86,0.84*r.y-0.26*r.x);
    float indirect = smoothstep(0.25,0.93,-r.y+0.63*r.x);
    vec3 rose = mix(vec3(0.83,0.68,0.53),vec3(0.32,0.49,0.68),0.62-0.47*m.y);
    vec3 mineral = mix(pearl*pearl,core_tint,0.094+0.37*smoothstep(-0.61,0.48,shift));
    mineral *= mix(vec3(0.96,0.90,0.88),vec3(0.048,0.081,0.14),dark);
    vec3 scattered = mineral*(0.032+0.42*light*light+0.042*rim)*(0.71+0.29*veil.b+0.11*grain.b);
    vec3 silk = mix(rose,iridescence,0.43)*(0.012+0.25*wash+0.031*light+0.094*rim+0.078*indirect);
    silk *= 0.88+0.31*stain.g;
    vec3 body = scattered+silk+mineral*0.022*etch.b;
    body = body*(1.0-0.108*ledge)+ledge*iridescence*0.03;
    float halo = pow(max(0.0,dot(r,normalize(vec3(-0.49,0.64,0.59)))),5.3);
    vec3 banks = vec3(1.0,0.92,0.79)*(lamp*1.46+halo*0.51+foot*0.38)+vec3(0.79,0.9,1)*strip*0.68;
    float front_v = 0.411-0.284*sin(TIME*0.62+phase*6.283);
    float shadow = smoothstep(front_v-0.37,front_v+0.31,0.34+0.94*shift);
    float edge = exp2(-9.0*abs(0.31+shift-front_v));
    vec3 aged = mix(body,body*(0.31+0.82*core_tint),edge*stain.g);
    if (COLOR.r<0.5) {
        float ridge = COLOR.b;
        vec3 tablet = mix(core_tint,pearl,0.33*COLOR.g+0.51*ridge);
        float dust = 0.51+0.62*etch.b+0.2*grain.r;
        aged = mix(aged,tablet*(0.076+0.52*light),0.54*ridge)*dust*(0.46+0.71*ridge);
        banks *= 0.58;
    }
    ALBEDO = contact*(aged+banks*(0.67+0.46*iridescence))*(1.0-0.79*shadow);
}
