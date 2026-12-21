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

vec3 vane(vec3 n, vec3 eye, float x, float t, float phase, float size_k, float marking) {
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
    float shaft = 1.0-smoothstep(0.84,1.0,t);
    if (bird==0) {
        vec3 petrol = mix(vec3(0.035,0.023,0.15),vec3(0.006,0.14,0.17),shine);
        pigment = mix(ink+petrol*(0.14+gloss),vec3(0.94,0.95,1.0),marking);
    } else if (bird==1) {
        vec3 flash = mix(vec3(0.19,0.029,0.21),vec3(0.006,0.23,0.19),
                         smoothstep(0.37,0.89,shine+0.16*x-0.31*phase));
        pigment = ink+flash*(0.19+0.56*gloss+0.14*phase);
        float spot = length(vec2(x*1.12,(t-0.886)*4.7));
        pigment = mix(pigment,cream,1.0-smoothstep(0.33,0.48,spot-0.12*phase));
    } else if (bird==2) {
        float arc = t+0.16*x*x+0.08*(phase-0.5)+0.012*notch;
        float crescent = 1.0-smoothstep(0.017,0.071,abs(arc-0.866)+0.035*u);
        pigment = mix(vec3(0.34,0.051,0.017),vec3(0.84,0.285,0.076),0.18+0.64*phase+0.16*x);
        pigment *= 0.74+0.44*t;
        pigment = mix(pigment,vec3(0.022,0.008,0.012),crescent);
        pigment += vec3(0.19,0.11,0.055)*smoothstep(0.89,0.95,arc);
    } else if (bird==3) {
        // Only a few actual train feathers carry an eye near the tip.
        pigment = mix(vec3(0.006,0.061,0.19),vec3(0.013,0.29,0.145),
                      0.33*size_k+0.46*shine+0.19*phase);
        if (marking>0.5) {
            float d = length(vec2(x*(1.09+0.42*(t-0.72)),(t-0.719)*3.47));
            d += 0.033*notch+0.018*bars+0.032*x;
            float centre = length(vec2(x*1.21,(t-0.75)*3.62));
            centre += 0.23*(1.0-smoothstep(0.0,0.21,u))*smoothstep(0.74,0.86,t);
            pigment = mix(pigment,vec3(0.62,0.31,0.047),1.0-smoothstep(0.76,0.94,d));
            pigment = mix(pigment,vec3(0.006,0.25,0.70),1.0-smoothstep(0.56,0.70,d));
            pigment = mix(pigment,vec3(0.004,0.009,0.084),1.0-smoothstep(0.36,0.47,centre+0.023*notch));
            shaft *= 1.0-smoothstep(0.38,0.53,t);
        }
    } else {
        float fleck = cos(16.6*(t-0.071*u+0.014*notch)+phase*3.4);
        float streak = smoothstep(0.44,1.08,fleck+0.69*(1.0-u)-0.25*t);
        pigment = mix(vec3(0.55,0.261,0.077),cream,0.39*t+phase*0.41);
        pigment = mix(pigment,vec3(0.134,0.046,0.013),streak*(0.92-0.34*u));
    }
    float quill = 1.0-smoothstep(0.012,0.036+min(0.14,0.61*fwidth(x)),u);
    float diffuse = max(0.0,dot(n,vec3(-0.54,0.68,0.49)));
    vec3 light = vec3(0.31,0.34,0.43)+diffuse*vec3(0.93,0.83,0.67);
    float relief = (0.25+0.75*smoothstep(0.04,0.71,t))*(1.0-0.42*u*u);
    float down = 1.0-smoothstep(0.10,0.55-0.14*size_k,t+0.092*notch);
    pigment = mix(pigment,cream,down*(0.35+0.17*notch));
    float sheen = gloss*(0.038+0.021*notch+0.014*bars);
    vec3 colour = pigment*light*(1.0+0.17*bars+0.13*notch)+sheen;
    colour *= 1.0-0.42*shaft*(1.0-smoothstep(0.015,0.16,u));
    colour = mix(colour,cream*light,quill*shaft*(0.54-0.23*t));
    return relief*colour;
}
