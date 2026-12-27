// Ripples of percussion keep opening and closing *within* the cold
// obsidian. Each is a silvered patch of a shallow conchoidal fracture.
// In impact coordinates the sheets are z = h + tilt.xy + kx² + ly².
vec3 spall(vec3 p,vec3 d,float wall,vec3 tau,vec4 bowl,float height,
        float advance,float offset,float seed) {
    vec2 g=bowl.xy+2.0*bowl.zw*p.xy;
    float a=dot(bowl.zw,d.xy*d.xy);
    float b=dot(g,d.xy)-d.z;
    float c=height+dot(p.xy,bowl.xy+p.xy*bowl.zw)-p.z;
    float h=b*b-4.0*a*c;
    float sign_b=b<0.0 ? -1.0 : 1.0;
    float t=-2.0*c/(b+sign_b*sqrt(max(h,0.0))+sign_b*0.00001);
    float depth=clamp(t,0.0,wall);
    float mask=smoothstep(0.0,0.068,min(t,wall-t))*smoothstep(0.001,0.082,h);
    vec3 at=p+d*depth;
    vec2 normal=bowl.xy+2.0*bowl.zw*at.xy;
    vec2 delta=at.xy-offset*vec2(0.44,-0.23)+vec2(0.17*sin(seed*2.7),0.54);
    delta.x*=0.91+0.12*sin(seed);
    float radius=length(delta);
    float fan=atan(delta.x,delta.y+0.00001)*0.15915494;
    vec2 shift=seed*vec2(0.71,0.17);
    vec4 scar=texture(melt,at.xy*0.36+shift);
    vec4 detail=texture(melt,at.xy*1.35-shift);
    float r=radius+0.083*(scar.r-0.5)+0.008*(detail.g-0.5);
    float spin=fan+seed*0.163+0.038*radius*sin(seed)+0.011*(scar.g-0.5);
    vec2 uv=vec2(spin,0.446*r);
    float mip=clamp(log2(max(1.0,170.0*length(fwidth(delta))/max(radius,0.31))),0.0,4.0);
    vec4 split=textureLod(deposits,uv,mip);
    float phase=0.702*r-advance+offset+0.073*(split.a-0.5);
    float ahead=fract(phase+0.712)-0.712;
    float w=clamp(0.58*fwidth(r),0.006,0.092);
    float front=1.0-smoothstep(0.003,0.012+w,abs(ahead));
    float strain=exp(-6.9*abs(ahead));
    float wake=smoothstep(-0.67,-0.19,ahead)*(1.0-smoothstep(0.008,0.117,ahead));
    float veil=0.28+0.69*wake+0.31*strain;
    float core=split.r;
    float side=split.g;
    float lift=2.0*split.b-1.0;
    vec2 rim=vec2(delta.y,-delta.x)/max(radius,0.01);
    vec3 n=normalize(vec3(-normal+lift*rim*0.91,1.0)+0.28*(scar.rgb-0.5));
    vec3 flash=reflect(d,n);
    float bank=exp(-6.3*abs(flash.x+0.47*flash.y-0.1));
    float power=0.23+0.85*bank+0.6*smoothstep(-0.55,0.81,flash.y);
    float tilt=0.5+0.5*sin(5.3*radius-5.0*ahead+1.49*seed+2.8*flash.x);
    vec3 hue=mix(vec3(0.123,0.164,0.446),vec3(0.038,0.51,0.568),tilt);
    vec3 silver=vec3(0.78,0.887,1.0);
    vec3 copper=vec3(0.87,0.46,0.14);
    float grit=0.32+0.88*detail.b+0.56*split.a;
    float sharp=smoothstep(0.17,0.84,core);
    vec3 film=hue*side*veil*(0.6+1.4*power)*grit;
    film+=mix(hue,silver,sharp)*core*veil*power*(1.22+1.66*strain);
    film+=mix(silver,copper,tilt)*front*(0.076+2.06*side)*grit;
    film+=hue*strain*power*smoothstep(0.25,0.74,scar.g)*(0.12+0.42*side);
    film*=smoothstep(0.008,0.123,radius)*(1.0-smoothstep(1.74,2.13,r));
    return film*mask*exp(-tau*depth*0.37);
}

vec3 aftershock(int id,vec3 p,vec3 d,float wall,vec3 tau) {
    float seed=cores[0].w;
    vec3 axes=spans[id].xyz;
    // A broad plate was struck on a short edge. In two blades the
    // same stroke propagates out of their common heel.
    float a=axes.x>1.17*axes.y ? 1.57*sign(sin(1.47*seed)) : 0.0;
    a+=0.71*min(1.0,axes.x/axes.y)*sin(2.18*seed);
    mat2 plane=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
    p.xy=plane*p.xy;
    d.xy=plane*d.xy;
    float phase=0.174*TIME+seed;
    vec3 first=spall(p,d,wall,tau,vec4(0.23,-0.27,-0.47,-0.29),0.31,phase,0.0,seed);
    vec3 back=spall(p,d,wall,tau,vec4(-0.31,0.19,0.42,0.32),-0.34,phase,0.137,seed+0.67);
    return first+0.54*back;
}
