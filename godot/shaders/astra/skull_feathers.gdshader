shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int bird;

float vane(float x, float t) {
    return t-0.18*abs(x)*(1.12-0.60*t);
}

void fragment() {
    float x = UV.x;
    float t = UV.y;
    float u = abs(x);
    float v = vane(x,t);
    float phase = COLOR.r;
    float band = v+phase*0.036;
    float notch = sin(102.0*band+3.0*sign(x))*sin(43.0*band);
    // Separated barb groups, opaque so layers can occlude each other.
    if (u>0.71 && notch>0.94-0.72*(u-0.71)) discard;
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    float angle = abs(dot(n,VIEW));
    float bars = sin(302.0*v+phase*18.0+1.6*notch);
    float gloss = pow(max(0.0,dot(n,vec3(-0.15,0.42,0.895))),8.0);
    float shine = smoothstep(0.0,1.0,angle+0.28*x-0.26*phase);
    vec3 ink = vec3(0.005,0.007,0.019);
    vec3 cream = vec3(0.95,0.83,0.63);
    vec3 pigment;
    if (bird==0) {
        vec3 petrol = mix(vec3(0.038,0.014,0.13),vec3(0.006,0.14,0.18),shine);
        float white = smoothstep(0.61,0.64,phase)*(1.0-smoothstep(0.68,0.71,v));
        pigment = mix(ink+petrol*(0.28+gloss),vec3(0.94,0.95,1.0),white);
    } else if (bird==1) {
        vec3 flash = mix(vec3(0.26,0.023,0.29),vec3(0.009,0.33,0.19),smoothstep(0.32,0.89,shine+0.28*x));
        pigment = ink+flash*(0.20+0.57*gloss);
        pigment = mix(pigment,cream,smoothstep(0.76,0.82,t-0.29*u+phase*0.066));
    } else if (bird==2) {
        float arc = t+0.092*x*x+phase*0.035;
        float scallop = smoothstep(0.37,0.60,cos(19.0*arc));
        pigment = mix(vec3(0.37,0.042,0.008),vec3(0.97,0.36,0.045),phase+0.18*x);
        pigment = mix(pigment,ink,scallop*0.94);
        pigment += 0.26*cream*smoothstep(0.85,1.0,sin(19.0*arc));
    } else if (bird==3) {
        float d = length(vec2(x*1.14,(t-0.69)*3.76));
        pigment = mix(vec3(0.012,0.15,0.064),vec3(0.022,0.29,0.17),shine);
        pigment = mix(pigment,vec3(0.51,0.25,0.031),1.0-smoothstep(0.82,0.90,d));
        pigment = mix(pigment,vec3(0.003,0.21,0.67),1.0-smoothstep(0.61,0.69,d));
        pigment = mix(pigment,vec3(0.004,0.016,0.16),1.0-smoothstep(0.36,0.43,d));
    } else {
        float fleck = cos(22.0*(t-0.119*u+0.015*notch)+phase*3.0);
        float streak = smoothstep(0.62,0.89,fleck+0.84*(1.0-u)-0.25*t);
        pigment = mix(vec3(0.43,0.23,0.10),cream,0.48*t+phase*0.39);
        pigment = mix(pigment,vec3(0.084,0.037,0.013),streak);
    }
    float quill = 1.0-smoothstep(0.012,0.045+0.48*fwidth(x),u);
    float diffuse = max(0.0,dot(n,vec3(-0.54,0.68,0.49)));
    vec3 light = vec3(0.28,0.32,0.41)+diffuse*vec3(0.93,0.83,0.67);
    float relief = (0.17+0.82*smoothstep(0.10,0.88,t))*(1.0-0.42*u);
    vec3 colour = pigment*light*(1.0+0.23*bars+0.09*notch)+0.072*gloss;
    ALBEDO = relief*mix(colour,cream*light,quill*0.53*(1.0-t));
}
