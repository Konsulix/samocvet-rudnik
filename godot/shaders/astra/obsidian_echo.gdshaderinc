// A pressure front opens a branching fracture, then the flanks close
// again. Only the section of each curved sheet before the exit can glint.
// In impact coordinates the sheets are z = h + tilt.xy + kx² + ly².
vec3 spall(vec3 p,vec3 d,float wall,vec3 tau,vec4 bowl,float height,
        float advance,float offset,float seed,mat3 normals,vec3 inward) {
    vec2 g=bowl.xy+2.0*bowl.zw*p.xy;
    float a=dot(bowl.zw,d.xy*d.xy);
    float b=dot(g,d.xy)-d.z;
    float c=height+dot(p.xy,bowl.xy+p.xy*bowl.zw)-p.z;
    float h=b*b-4.0*a*c;
    float q=-0.5*(b+(b<0.0 ? -1.0 : 1.0)*sqrt(max(0.000001,h)));
    float t=c/q;
    if (t<0.0 && abs(a)>0.00001) t=q/a;
    float depth=clamp(t,0.0,wall);
    float mask=smoothstep(0.0,0.068,min(t,wall-t))*smoothstep(0.001,0.082,h);
    vec3 at=p+d*depth;
    vec2 normal=bowl.xy+2.0*bowl.zw*at.xy;
    vec2 delta=at.xy-offset*vec2(0.44,-0.23)+vec2(0.23*sin(seed*2.7),0.67+0.087*cos(seed*1.09));
    delta.x*=0.91+0.12*sin(seed);
    float radius=length(delta);
    float fan=atan(delta.x,delta.y+0.00001)*0.15915494;
    vec2 shift=seed*vec2(0.71,0.17);
    vec4 scar=texture(melt,at.xy*0.36+shift);
    vec4 detail=texture(melt,at.xy*1.35-shift);
    float r=radius+0.042*(scar.r-0.5)+0.011*(detail.g-0.5);
    float spin=fan+seed*0.163+0.042*radius*sin(seed)+0.009*(scar.g-0.5);
    vec2 uv=vec2(spin,0.446*r);
    float mip=clamp(log2(max(1.0,170.0*length(fwidth(delta))/max(radius,0.31))),0.0,4.0);
    vec4 split=textureLod(deposits,uv,mip);
    float core=split.r;
    float side=split.g;
    float lift=2.0*split.b-1.0;
    float phase=0.859*r-advance+offset+0.038*(split.a-0.5)+0.035*lift;
    float ahead=fract(phase+0.5)-0.5;
    float w=clamp(0.58*fwidth(r),0.005,0.092);
    float front=1.0-smoothstep(0.001,0.019+w,abs(ahead));
    float arc=1.0-smoothstep(0.002,0.008+w,abs(ahead+0.082+0.076*(scar.g-0.5)));
    float strain=exp(-6.9*abs(ahead));
    float wake=smoothstep(-0.50,-0.21,ahead)*(1.0-smoothstep(0.008,0.117,ahead));
    float open=0.39+0.61*wake+0.67*strain;
    vec2 rim=vec2(delta.y,-delta.x)/max(radius,0.01);
    vec3 n=normalize(normals*(vec3(-normal+lift*rim*0.98,1.0)+0.41*(scar.rgb-0.5)));
    vec3 flash=reflect(inward,n);
    float bank=exp(-7.3*abs(flash.x+0.47*flash.y-0.1));
    float power=0.34+0.75*bank+0.63*smoothstep(-0.54,0.81,flash.y);
    float tilt=0.5+0.5*sin(5.3*radius-6.2831853*ahead+1.49*seed+2.8*flash.x);
    vec3 silver=vec3(0.71,0.86,1.0);
    vec3 copper=vec3(0.94,0.525,0.221);
    vec3 steel=mix(vec3(0.151,0.227,0.542),vec3(0.081,0.57,0.655),tilt);
    vec3 hue=mix(steel,copper,smoothstep(0.32,1.14,cos(seed*2.75)-0.46*flash.y));
    float grit=0.21+1.17*detail.b+0.72*(split.a-0.35);
    float sharp=smoothstep(0.21,0.92,core);
    float skin=smoothstep(0.21,0.77,scar.g+0.37*(detail.g-0.5));
    float glint=smoothstep(0.47,0.88,side+0.56*(scar.b-0.5));
    float flare=smoothstep(0.27,0.84,0.73*scar.r+0.45*scar.b-0.12*flash.x);
    vec3 film=hue*side*side*open*(0.33+0.76*power)*grit;
    film+=mix(hue,silver,sharp)*core*open*power*(0.52+0.65*strain+glint*0.76);
    film+=silver*front*(0.21+0.42*flare+1.05*side)*grit*(0.25+1.2*skin);
    film+=mix(hue,copper,tilt)*arc*skin*(0.17+0.69*power*flare)*grit;
    float rippled=0.46+0.54*sin(91.0*ahead+3.1*scar.r);
    float band=smoothstep(-0.31,-0.072,ahead)*(1.0-smoothstep(-0.03,w,ahead));
    film+=hue*strain*power*skin*(0.28+0.47*side);
    film+=hue*band*(0.19+0.31*rippled)*(0.4+0.76*skin)*(0.29+power);
    // The impulse came through a lip. It cannot run back under the hammer.
    float sector=delta.y/max(0.1,radius)+0.48*(scar.r-0.5);
    film*=smoothstep(-0.49,0.36,sector)*smoothstep(0.056,0.22,radius);
    film*=1.0-smoothstep(1.84,2.2,r);
    return film*mask*exp(-tau*depth*0.304);
}

vec3 aftershock(int id,vec3 p,vec3 d,float wall,vec3 tau,vec3 inward) {
    float seed=cores[0].w;
    vec3 axes=spans[id].xyz;
    // A broad plate was struck on a short edge. In two blades the
    // same stroke propagates out of their common heel.
    float a=axes.x>1.17*axes.y ? 1.57*sign(sin(1.47*seed)) : 0.0;
    a+=0.71*min(1.0,axes.x/axes.y)*sin(2.18*seed);
    mat2 plane=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
    p.xy=plane*p.xy;
    d.xy=plane*d.xy;
    mat3 normals=frame*mat3(vec3(plane[0].x,plane[1].x,0.0)/axes,
            vec3(plane[0].y,plane[1].y,0.0)/axes,vec3(0,0,1)/axes);
    float phase=(626.0/3600.0)*TIME+seed;
    vec3 first=spall(p,d,wall,tau,vec4(0.23,-0.27,-0.47,-0.29),0.31,phase,0.0,seed,normals,frame*inward);
    vec3 back=spall(p,d,wall,tau,vec4(-0.31,0.19,0.42,0.32),-0.34,phase,0.225,seed+0.67,normals,frame*inward);
    return first+0.68*back;
}
