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
    vec2 delta=at.xy-offset*vec2(0.49,-0.23)+vec2(0.14*sin(seed*2.7),0.72);
    delta.x*=1.08+0.13*sin(seed);
    float radius=length(delta);
    float fan=atan(delta.x,delta.y+0.00001)*0.15915494;
    vec2 shift=seed*vec2(0.71,0.17);
    vec4 scar=texture(melt,at.xy*0.27+shift);
    vec4 flaw=texture(deposits,vec2(0.19*radius,fan*2.0)-shift);
    vec4 rib=texture(melt,vec2(3.0*fan,0.08*radius)+shift);
    float r=radius+0.134*(scar.r-0.5)+0.029*(scar.g-0.5)+0.052*(rib.r-0.5);
    float phase=1.55*r+0.068*sin(r*6.6+seed)-advance+offset;
    float w=clamp(0.64*fwidth(phase),0.007,0.122);
    float tail=fract(0.42-phase)-0.42;
    float slit=1.0-smoothstep(0.006,0.019+w,abs(tail));
    float lip=1.0-smoothstep(0.004,0.014+w,abs(tail-0.105-0.08*(rib.g-0.5)));
    float wake=smoothstep(-w,w+0.012,tail)*(1.0-smoothstep(0.048,0.48,tail));
    float hackle=clamp(0.8+1.23*(flaw.a-0.5)+0.61*(rib.b-0.5),0.09,1.52);
    float open=smoothstep(0.26,0.65,0.48*flaw.b+0.52*scar.g);
    vec3 n=normalize(vec3(-normal,1.0)+0.36*(scar.rgb-0.5)+0.31*(rib.rbg-0.5));
    vec3 flash=reflect(d,n);
    float light=exp(-6.3*abs(flash.x+0.47*flash.y-0.1));
    float tremor=0.46+0.54*sin(51.0*tail+3.1*scar.r);
    float tilt=0.5+0.5*sin(5.3*radius-9.0*tail+1.49*seed+2.8*flash.x);
    vec3 hue=mix(vec3(0.108,0.179,0.423),vec3(0.058,0.546,0.55),tilt);
    vec3 silver=vec3(0.62,0.85,0.99);
    vec3 copper=vec3(0.87,0.46,0.14);
    vec3 film=hue*wake*(0.39+0.64*tremor)*(0.43+0.79*light);
    film+=silver*(slit*(0.59+1.34*light)+0.36*wake*light);
    film+=mix(hue,copper,open)*lip*0.6;
    film*=hackle*(0.24+0.96*open)*smoothstep(0.06,0.39,radius);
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
    float phase=0.28*TIME+seed;
    vec3 first=spall(p,d,wall,tau,vec4(0.23,-0.27,-0.47,-0.29),0.31,phase,0.0,seed);
    vec3 back=spall(p,d,wall,tau,vec4(-0.31,0.19,0.42,0.32),-0.34,phase,0.34,seed+0.67);
    return first+0.82*back;
}
