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
    float bank=.691+.06*sin(7.*r+phase*TAU);
    // Narrow throats accelerate the grains. Use the same time coordinate
    // in both chambers and keep the deposited beds nearly stationary.
    float velocity=height*.77-.22*clamp(height,-.32,.32)-turn*.5;
    float x=(q.x-.73*q.z)*.91/max(.127,width*.831);
    float in_bed=smoothstep(.64,.83,v-.13*r);
    vec4 dust=textureLod(flux,vec2(.113*x+phase,.84*velocity),.74);
    vec4 stream=textureLod(flux,vec2(.196*x+.57,1.27*velocity+.021*x),.93);
    vec4 ore=textureLod(flux,vec2(.81*q.x-.62*q.z+.3*phase,.79*q.y),.9);
    dust=mix(dust,ore,in_bed*.87);
    stream=mix(stream,ore.bgra,in_bed*.55);
    float shiver=.81+.23*stream.r+.081*dust.g;
    float plume=(1.-smoothstep(.19,1.15,r/(width*shiver)));
    float core=1.-smoothstep(.16,1.21,r/(.012+.075*opening));
    float touch=smoothstep(.014,.073,min(t,reach-t));
    float slope=v-.17*r-bank+.038*ore.b;
    float reservoir=smoothstep(-.071,.054,slope);
    float brim=1.-smoothstep(.002,.021,abs(slope));
    float dune=(reservoir*(.37+.39*dust.r+stream.g)+.89*brim)*(1.-smoothstep(.3,.56,r));
    float beads=clamp((dust.a+stream.a*.67)*1.71+.38*stream.g,0.,1.);
    float wisps=1.-smoothstep(.035,.18,abs(r/width-.72+.18*(stream.r-.5)));
    float quantity=core*(.35+.43*stream.b)+plume*(.17+beads+stream.g)+wisps*.28;
    float metal=clamp(quantity+dune*.71,0.,1.)*touch;
    vec3 transmittance=exp2(-dye*(t/unit*.41+.046));
    vec3 brass=mix(vec3(.064,.015,.003),vec3(1.018,.441,.088),dust.r*.63+stream.b*.36);
    vec3 glint=vec3(2.58,1.76,.66)*(beads+brim*.32+core*.12);
    float power=.54+.53*smoothstep(1.86,3.54,dye.r);
    base=mix(base,transmittance*(brass+glint)*power,metal*.94);
    // Outer grains reach the viewer at a different depth. Moving the
    // observer reveals their separation from the dense inner column.
    float near_t=clamp(t-.63*width,.0,reach);
    vec3 point=o+near_t*d;
    float radius=length(point.xz-shift);
    vec2 st=vec2((point.x+.57*point.z)*.682,point.y*.58-turn*.38);
    float grain=textureLod(flux,st,.65).a;
    float flare=(1.-smoothstep(.81,1.76,radius/width))*smoothstep(.012,.035,near_t);
    return base+flare*grain*power*vec3(2.24,1.51,.44)*exp2(-dye*(near_t/unit*.52));
}
