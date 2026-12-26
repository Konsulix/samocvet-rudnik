// All deposits live in the coordinates of the melt. Sample positions are
// distances from the entry along the refracted chord, before the next wall.
uniform int variety;
uniform sampler2D deposits : filter_linear_mipmap,repeat_enable;

mat2 turn(float a) {
    float c=cos(a), s=sin(a);
    return mat2(vec2(c,s),vec2(-s,c));
}

vec3 iron(vec3 body,vec3 p,vec3 d,float len,vec3 tau,vec3 axes,float seed) {
    vec2 shift=vec2(0.13,0.27)*seed;
    mat2 plane=turn(seed*0.49);
    float t=min(0.44*len,1.34/tau.y);
    vec3 a=(p+d*t)*axes;
    vec3 b=(p+d*(0.39*t))*axes;
    vec2 ua=plane*(a.xy+a.z*vec2(0.42,0.77));
    vec2 ub=plane*(b.xy+b.z*vec2(0.42,0.77));
    vec4 deep=texture(deposits,ua*vec2(0.29,0.43)+shift);
    vec4 red=texture(deposits,ub*vec2(0.29,0.43)+shift);
    vec4 streak=texture(melt,ub*vec2(0.52,1.09)-shift);
    float dross=streak.b-0.5;
    float amount=0.16+0.051*sin(seed);
    float ore=red.b+0.168*dross;
    float mask=smoothstep(0.45+amount,0.486+amount,ore);
    float buried=smoothstep(0.415+amount,0.51+amount,deep.b);
    vec3 oxide=mix(vec3(0.104,0.012,0.004),vec3(0.456,0.106,0.032),
            smoothstep(0.56,0.98,ore+0.37*dross));
    float flakes=0.53+0.48*streak.g+0.34*red.a;
    vec3 bottom=vec3(0.178,0.021,0.008)*buried*exp(-tau*t);
    vec3 top=oxide*mask*exp(-tau*t*0.25);
    return body+(bottom*(1.0-mask)+top)*flakes*(1.0-exp(-tau*len*0.68));
}

// The radial aggregates occur in three tilted, finite bands. A cap of
// height data gives their individual depths. A ray clipped by a lip can
// miss the aggregate altogether even when its entry is directly above it.
vec3 spherules(vec3 p,vec3 d,float len,vec3 tau,vec3 axes,float seed,vec3 n,float level) {
    float v=dot(n,d);
    float t=(level-dot(p,n))/(v+(v<0.0 ? -0.0001 : 0.0001));
    vec3 hit=(p+clamp(t,0.0,len)*d)*axes;
    vec2 uv=turn(seed*0.31)*(hit.xy+0.42*hit.z*vec2(1.0,-0.46));
    vec4 tuft=texture(deposits,uv*(0.449+0.063*sin(seed))+vec2(0.32,0.16)*seed);
    float half_width=0.081*max(0.0,tuft.r-0.155)/max(0.35,abs(v));
    float enter=max(0.0,t-half_width);
    float leave=min(len,t+half_width);
    float opacity=smoothstep(0.0,0.041,leave-enter);
    opacity*=smoothstep(0.08,0.47,abs(v));
    vec3 frost=mix(vec3(0.043,0.062,0.101),vec3(0.78,0.787,0.77),tuft.g*tuft.g);
    vec3 absorb=mix(tau,vec3(tau.y),0.53);
    return frost*exp(-absorb*enter*0.8)*opacity;
}

vec3 spectral(float h) {
    vec3 plum=vec3(0.236,0.055,0.158);
    vec3 teal=vec3(0.063,0.338,0.251);
    vec3 blue=vec3(0.035,0.078,0.239);
    vec3 bronze=vec3(0.495,0.247,0.08);
    vec3 c=mix(plum,blue,smoothstep(0.0,0.23,h));
    c=mix(c,teal,smoothstep(0.23,0.53,h));
    c=mix(c,bronze,smoothstep(0.53,0.82,h));
    return mix(c,plum,smoothstep(0.82,1.0,h));
}

// Thin, aligned trains of bubbles. The bright silk moves across the
// growth bands as their half-vector approaches the broad studio window.
vec3 sheen(vec3 p,vec3 d,float len,vec3 tau,vec3 axes,float seed,vec3 eye,bool iris) {
    float t=min(0.4*len,0.83/tau.g);
    vec3 q=(p+d*t)*axes;
    mat2 tilt=turn(0.87*sin(seed*1.41));
    vec2 band=tilt*q.xy;
    vec2 view=tilt*eye.xy;
    vec2 offset=vec2(0.04,0.28)*seed;
    vec4 f=texture(melt,band*vec2(0.36,0.45)+offset);
    float bow_y=0.89+0.46*cos(2.48*seed);
    float h=length(vec2(band.x+0.32*sin(1.2*seed),band.y+bow_y)*vec2(iris?0.72:0.47,1.0))-bow_y;
    h+=0.13*q.z+0.046*(f.r-0.5)+0.009*(f.g-0.5);
    vec4 grains=texture(deposits,vec2(band.x,h)*vec2(0.27,0.357)+offset);
    vec4 streak=texture(melt,vec2(band.x,h)*vec2(0.079,1.56)-offset);
    float silk=h+0.52*view.y+0.19*view.x-0.11;
    float lobe=exp(-8.1*silk*silk);
    float glitter=0.72*grains.a+0.07*f.b+0.21*streak.g;
    float fiber=clamp(0.53+2.9*(glitter-0.41),0.13,1.46);
    float filament=0.86+0.14*sin(h*102.0+1.04*sin(23.0*h+seed)+f.r);
    float filled=(1.0-exp(-tau.y*len*0.76))*exp(-tau.y*t*0.66);
    float ribbon=sin(17.7*h+1.66*sin(5.18*h+seed)+seed);
    if (iris) {
        float hue=fract(1.13*h+0.46*view.y+0.092*sin(4.21*h+seed*0.47)+seed*0.81);
        float light=0.22+0.78*smoothstep(-0.75,0.78,ribbon+0.28*(f.b-0.5));
        float secondary=0.73+0.27*smoothstep(-0.65,0.56,sin(53.0*h+seed));
        float ribbon_edge=exp(-64.0*(silk+0.54)*(silk+0.54));
        return spectral(hue)*light*secondary*fiber*filament*filled*(0.031+1.29*lobe+0.46*ribbon_edge);
    }
    float veil=0.55+0.14*ribbon+0.63*(streak.r-0.5);
    float flash=0.26*lobe+0.63*exp(-53.0*silk*silk)+0.012;
    vec3 gold=mix(vec3(0.38,0.153,0.024),vec3(1.24,0.765,0.286),clamp(veil*0.8,0.0,1.0));
    float dust=0.85*fiber+0.94*smoothstep(0.61,0.87,grains.a);
    return gold*filled*flash*dust*filament*max(0.0,veil+0.27*streak.r-0.08);
}

vec3 included(vec3 body,vec3 p,vec3 d,float len,vec3 tau,vec3 size,float seed,vec3 eye) {
    vec3 axes=size/max(size.x,max(size.y,size.z));
    if (variety==1) return iron(body,p,d,len,tau,axes,seed);
    if (variety==2) {
        vec3 ice=spherules(p,d,len,tau,axes,seed,vec3(-0.14,0.08,1.0),0.51);
        ice+=spherules(p,d,len,tau,axes,seed+7.13,vec3(0.36,-0.47,1.0),0.083);
        ice+=spherules(p,d,len,tau,axes,seed+0.97,vec3(0.08,0.21,1.0),-0.49);
        return body+ice;
    }
    if (variety==3 || variety==4) return body+sheen(p,d,len,tau,axes,seed,eye,variety==4);
    return body;
}
