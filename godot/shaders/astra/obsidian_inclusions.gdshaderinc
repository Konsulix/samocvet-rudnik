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
    float amount=0.087+0.066*sin(seed);
    float ore=red.b+0.168*dross;
    float mask=smoothstep(0.45+amount,0.5+amount,ore);
    float buried=smoothstep(0.4+amount,0.52+amount,deep.b);
    vec3 oxide=mix(vec3(0.114,0.013,0.005),vec3(0.62,0.152,0.044),
            smoothstep(0.45,0.97,ore+0.31*dross));
    float flakes=0.53+0.48*streak.g+0.34*red.a;
    vec3 bottom=vec3(0.37,0.048,0.009)*buried*exp(-tau*t);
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
    vec4 tuft=texture(deposits,uv*(0.38+0.088*sin(seed))+vec2(0.32,0.16)*seed);
    float half_width=0.084*tuft.r/max(0.35,abs(v));
    float enter=max(0.0,t-half_width);
    float leave=min(len,t+half_width);
    float opacity=smoothstep(0.0,0.041,leave-enter);
    opacity*=smoothstep(0.08,0.47,abs(v));
    vec3 frost=mix(vec3(0.11,0.126,0.144),vec3(0.93,0.884,0.726),tuft.g*tuft.g);
    return frost*exp(-tau*enter*0.58)*opacity;
}

vec3 spectral(float h) {
    vec3 plum=vec3(0.28,0.056,0.181);
    vec3 teal=vec3(0.045,0.403,0.304);
    vec3 blue=vec3(0.042,0.098,0.318);
    vec3 bronze=vec3(0.58,0.239,0.062);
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
    float h=length(vec2(band.x+0.32*sin(1.2*seed),band.y+bow_y)*vec2(0.72,1.0))-bow_y;
    h+=0.19*q.z+0.063*(f.r-0.5)+0.014*(f.g-0.5);
    vec4 grains=texture(deposits,vec2(band.x,h)*vec2(0.66,1.16)+offset);
    vec4 streak=texture(melt,vec2(band.x,h)*vec2(0.147,3.8)-offset);
    float silk=h+0.85*view.y+0.26*view.x-0.1;
    float lobe=exp(-5.4*silk*silk);
    float glitter=0.48*grains.a+0.24*f.b+0.28*streak.g;
    float fiber=clamp(0.61+3.1*(glitter-0.41),0.14,1.36);
    float filled=(1.0-exp(-tau.y*len*0.76))*exp(-tau.y*t*0.66);
    float ribbon=sin(17.7*h+1.66*sin(5.18*h+seed)+seed);
    if (iris) {
        float hue=fract(1.44*h+0.38*view.y+0.15*sin(3.21*h+seed*0.47)+seed*0.81);
        float light=0.16+0.84*smoothstep(-0.88,0.87,ribbon+0.28*(f.b-0.5));
        float secondary=0.68+0.32*smoothstep(-0.65,0.56,sin(39.0*h+seed));
        return spectral(hue)*light*secondary*fiber*filled*(0.51+1.12*lobe);
    }
    float veil=(0.61+0.35*ribbon+0.41*(f.g-0.5));
    float flash=0.46*lobe+0.38*exp(-38.0*silk*silk)+0.12;
    vec3 gold=mix(vec3(0.38,0.153,0.024),vec3(1.24,0.765,0.286),clamp(veil*0.8,0.0,1.0));
    return gold*filled*flash*fiber*max(0.0,veil+0.27*streak.r-0.08);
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
