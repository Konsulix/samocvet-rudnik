// Both the overlapping coverts and the free edges use the same pigment,
// barb angle and shaft. t goes from the buried root to the rounded tip.
uniform int bird;

// Follow a curved barb outwards. Splits widen on their way to the
// margin and alternate sides instead of cutting through the shaft.
float barb_line(float x, float t) {
    return t-(0.30-0.18*t)*abs(x)*(1.12-0.24*abs(x));
}

float separation(float x, float t, float phase) {
    float u = abs(x);
    float v = barb_line(x,t)+sign(x)*0.094+phase*0.52;
    float split = abs(fract(3.8*v+0.12*sin(11.0*v))-0.5);
    float depth = 0.39+0.24*sin(19.0*v);
    float gap = smoothstep(depth,1.0,u)*(1.0-smoothstep(0.004,0.085,split));
    float fluff = (1.0-smoothstep(0.14,0.48,t))*0.22;
    float edge = u+sin(193.0*v+sin(59.0*v)*2.1)*(0.054+fluff)+0.06*sin(71.0*v);
    return max(1.0-smoothstep(0.0,0.15,1.0-edge),min(1.0,gap*2.7));
}

vec3 vane(vec3 n, vec3 eye, float x, float t, float phase, float size_k, float white) {
    float u = abs(x);
    float v = barb_line(x,t);
    float notch = sin(87.0*v+phase*36.0)*sin(38.0*v+sign(x));
    float angle = abs(dot(n,eye));
    float freq = 116.0+122.0*size_k;
    float bars = sin(freq*v+phase*18.0+1.2*notch)*(1.0-smoothstep(2.4,6.0,freq*fwidth(v)));
    float gloss = pow(max(0.0,dot(n,vec3(-0.15,0.42,0.895))),8.0);
    float shine = smoothstep(0.0,1.0,angle+0.28*x-0.26*phase);
    vec3 ink = vec3(0.005,0.007,0.019);
    vec3 cream = vec3(0.95,0.83,0.63);
    vec3 pigment;
    if (bird==0) {
        vec3 petrol = mix(vec3(0.038,0.014,0.13),vec3(0.006,0.14,0.18),shine);
        pigment = mix(ink+petrol*(0.21+gloss),vec3(0.94,0.95,1.0),white);
    } else if (bird==1) {
        vec3 flash = mix(vec3(0.30,0.021,0.29),vec3(0.005,0.34,0.25),smoothstep(0.36,0.94,shine+0.36*x-0.26*phase));
        pigment = ink+flash*(0.24+0.63*gloss);
        pigment = mix(pigment,cream,smoothstep(0.77,0.85,t-0.41*u+phase*0.11));
    } else if (bird==2) {
        float arc = t+0.17*x*x+phase*0.043;
        float scallop = smoothstep(0.41,0.65,cos(14.5*(arc-0.87)));
        pigment = mix(vec3(0.37,0.042,0.008),vec3(0.97,0.36,0.045),phase+0.18*x);
        pigment = mix(pigment,ink,scallop*0.97);
        pigment += 0.26*cream*smoothstep(0.85,1.0,sin(14.5*(arc-0.87)));
    } else if (bird==3) {
        float d = length(vec2(x*1.14,(t-0.70)*3.76));
        float ocellus = smoothstep(0.38,0.72,size_k);
        pigment = mix(vec3(0.008,0.14,0.24),vec3(0.022,0.35,0.15),0.52*ocellus+0.46*shine);
        pigment = mix(pigment,vec3(0.72,0.38,0.031),ocellus*(1.0-smoothstep(0.82,0.90,d)));
        pigment = mix(pigment,vec3(0.003,0.21,0.67),ocellus*(1.0-smoothstep(0.61,0.69,d)));
        pigment = mix(pigment,vec3(0.004,0.016,0.16),ocellus*(1.0-smoothstep(0.36,0.43,d)));
    } else {
        float fleck = cos(15.8*(t-0.083*u+0.012*notch)+phase*1.72);
        float streak = smoothstep(0.54,0.93,fleck+0.84*(1.0-u)-0.25*t);
        pigment = mix(vec3(0.51,0.245,0.068),cream,0.41*t+phase*0.41);
        pigment = mix(pigment,vec3(0.114,0.046,0.017),streak);
    }
    float shaft = (1.0-smoothstep(0.84,1.0,t));
    float quill = 1.0-smoothstep(0.012,0.036+min(0.14,0.61*fwidth(x)),u);
    float diffuse = max(0.0,dot(n,vec3(-0.54,0.68,0.49)));
    vec3 light = vec3(0.31,0.34,0.43)+diffuse*vec3(0.93,0.83,0.67);
    float relief = (0.25+0.75*smoothstep(0.04,0.71,t))*(1.0-0.42*u*u);
    float down = (1.0-smoothstep(0.11,0.42,t+0.056*notch));
    pigment = mix(pigment,cream,down*(0.29+0.13*notch));
    float sheen = gloss*(0.061+0.032*notch+0.018*bars);
    vec3 colour = pigment*light*(1.0+0.17*bars+0.13*notch)+sheen;
    colour *= 1.0-0.42*shaft*(1.0-smoothstep(0.015,0.16,u));
    colour = mix(colour,cream*light,quill*shaft*(0.54-0.23*t));
    return relief*colour*(1.0-0.49*separation(x,t,phase));
}
