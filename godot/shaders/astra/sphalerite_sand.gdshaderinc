// Countergravity. Sand moves up through a sealed twin, gathering at
// the upper cleavage. All distances and coordinates here are specimen
// units so the same flow continues through both unequal lattice frames.
uniform vec3 throat;
uniform vec3 spindle;
uniform vec2 chambers;
uniform bool rising;

vec3 counterflow(vec3 base, vec3 origin, vec3 direction, float reach, vec3 dye, float unit) {
    vec3 x_axis=normalize(cross(spindle,vec3(0.,0.,1.)));
    vec3 z_axis=cross(x_axis,spindle);
    mat3 axes=transpose(mat3(x_axis,spindle,z_axis));
    vec3 o=axes*(origin-throat);
    vec3 d=axes*direction;
    float rate=max(.00001,dot(d.xz,d.xz));
    float t=clamp(-dot(o.xz,d.xz)/rate,.0,reach);
    float h=o.y+d.y*t;
    vec2 shift=vec2(.036*sin(8.*h+phase*TAU),.031*cos(11.*h-phase*12.))*min(1.,abs(h)*3.);
    t=clamp(dot(shift-o.xz,d.xz)/rate,.0,reach);
    float turn=TIME*.25+phase*14.;
    vec3 q=o+d*t;
    float height=q.y;
    float v=abs(height)/(height<0. ? chambers.x : chambers.y);
    float r=length(q.xz-shift);
    float opening=smoothstep(.04,.93,v);
    float width=.018+.205*opening;
    float bank=.691+.062*sin(7.*r+phase*TAU);
    float velocity=height*.66+.16*clamp(height,-.32,.32)-turn*.5;
    float x=(q.x-.73*q.z)*.91/max(.127,width*.831);
    vec4 dust=textureLod(flux,vec2(.094*x+phase,.74*velocity),.74);
    vec4 stream=textureLod(flux,vec2(.177*x+.57,1.15*velocity+.021*x),.93);
    float shiver=.81+.23*stream.r+.081*dust.g;
    float plume=(1.-smoothstep(.19,1.15,r/(width*shiver)));
    float core=1.-smoothstep(.16,1.21,r/(.012+.075*opening));
    float touch=smoothstep(.014,.073,min(t,reach-t));
    float reservoir=smoothstep(bank-.094,bank+.051,v-.17*r);
    float brim=1.-smoothstep(.006,.026,abs(v-.17*r-bank+.029*stream.b));
    float dune=(reservoir*(.42+.36*dust.r+stream.g)+.96*brim)*(1.-smoothstep(.28,.61,r));
    float beads=clamp((dust.a+stream.a*.67)*1.71+.38*stream.g,0.,1.);
    float wisps=1.-smoothstep(.035,.18,abs(r/width-.72+.18*(stream.r-.5)));
    float quantity=core*(.41+.38*stream.b)+plume*(.23+beads+stream.g)+wisps*.39;
    float metal=clamp(quantity+dune*.71,0.,1.)*touch;
    vec3 transmittance=exp2(-dye*(t/unit*.41+.046));
    vec3 brass=mix(vec3(.12,.029,.004),vec3(1.21,.56,.11),dust.r*.63+stream.b*.36);
    vec3 glint=vec3(2.41,1.66,.68)*(beads+brim*.42+core*.16);
    base=mix(base,transmittance*(brass+glint),metal*.94);
    // Outer grains reach the viewer at a different depth. Moving the
    // observer reveals their separation from the dense inner column.
    float near_t=clamp(t-.63*width,.0,reach);
    vec3 point=o+near_t*d;
    float radius=length(point.xz-shift);
    vec2 st=vec2((point.x+.57*point.z)*.682,point.y*.58-turn*.38);
    float grain=textureLod(flux,st,.65).a;
    float flare=(1.-smoothstep(.81,1.76,radius/width))*smoothstep(.012,.035,near_t);
    return base+flare*grain*vec3(2.24,1.51,.44)*exp2(-dye*(near_t/unit*.52));
}
