uniform bool banded;
uniform vec4 section;
#include "res://shaders/astra/common/zoned.gdshaderinc"

// Exact line integral of an iron-rich seam along the first chord. Thin
// Zn-rich boundaries scatter through the overlying thickness of blende.
vec3 iron_seam(vec3 body, vec3 dye, vec3 p, vec3 ray, float reach, float unit,
               float vein, float grain) {
    float start=(dot(section.xyz,p)-section.w+.022*(vein-.5))*1.28;
    float rate=dot(section.xyz,ray)*1.28;
    float stop=start+rate*reach;
    float span=max(.00001,abs(rate));
    float a=min(start,stop);
    float b=max(start,stop);
    float ore=clamp(b,-.138,.108)-clamp(a,-.138,.108);
    ore+=.56*(clamp(b,.148,.194)-clamp(a,.148,.194));
    ore+=.64*(clamp(b,-.205,-.177)-clamp(a,-.205,-.177));
    float soot=ore/(unit*span);
    vec3 iron=vec3(2.65,3.44,3.91);
    float milk=growth_zones(.49+.5*(start+stop),vein,phase,vec3(1.4,1.68,1.82),
            vec3(.12,.22,.33),iron);
    vec3 dark=exp2(-iron*soot);
    vec3 seam=body*dark+vec3(.009,.005,.009)*(1.-dark);
    vec4 depth=(vec4(-.161,-.091,.119,.205)-start)*sign(rate)/span;
    vec4 glow=exp2(-7.*abs(depth)/unit);
    vec4 window=smoothstep(vec4(-.013),vec4(.012),depth)
              *(1.-smoothstep(vec4(reach-.012),vec4(reach+.012),depth));
    float glint=dot(glow*window,vec4(.84,.24,1.,.51));
    float pale=clamp(b,.108,.146)-clamp(a,.108,.146);
    pale+=clamp(b,-.175,-.14)-clamp(a,-.175,-.14);
    float foil=1.-exp2(-7.3*pale/(unit*span));
    vec3 gold=vec3(.77,.337,.078)*(.33+.95*grain+.14*milk);
    float bury=exp2(-3.55*max(0.,abs(start)-.19)/span/unit);
    return seam+gold*(foil*(.068+.26*bury)+glint*.93)*exp2(-.064*dye);
}

void clip_break(vec3 p, vec3 d, vec4 plane, inout float t, inout vec3 n) {
    float rate=dot(d,plane.xyz);
    if (rate<.00001) return;
    float hit=(plane.w-dot(p,plane.xyz))/rate;
    if (hit<t) {
        t=hit;
        n=plane.xyz;
    }
}

// Chord in the undeformed lattice, returned in units of physical length.
// Three pairs of {100}, four polar pairs of {111}, six pairs of {110}.
vec4 exit_face(vec3 point, vec3 ray, int id) {
    vec4 h=habits[id];
    vec3 p=unwarp(point,h.x);
    vec3 d=unwarp(ray,h.x);
    vec3 cube=(vec3(1.)-p*sign(d))/max(abs(d),vec3(0.00001));
    vec4 s=tetra(d);
    vec4 wall=mix(minus_t[id],plus_t[id],step(vec4(0.),s));
    vec4 polar=(wall-tetra(p)*sign(s))/max(abs(s),vec4(0.00001));
    vec3 f=d+d.yzx;
    vec3 g=d-d.yzx;
    vec3 left=(h.y-(p+p.yzx)*sign(f))/max(abs(f),vec3(0.00001));
    vec3 right=(h.y-(p-p.yzx)*sign(g))/max(abs(g),vec3(0.00001));
    float t=min(min(lo(cube),min4(polar)),lo(min(left,right)));
    vec3 n=sign(d)*step(cube,vec3(t));
    n+=diagonal(sign(s)*step(polar,vec4(t)));
    vec3 a=sign(f)*step(left,vec3(t));
    vec3 b=sign(g)*step(right,vec3(t));
    n+=a+a.zxy+b-b.zxy;
    for (int j=0; j<2; j++) {
        vec4 cut=cuts[2*id+j];
        if (cut.w>5.) break;
        clip_break(p,d,cut,t,n);
    }
    if (damaged) {
        clip_break(p,d,breaks[2*id],t,n);
        clip_break(p,d,breaks[2*id+1],t,n);
    }
    return vec4(normalize(unwarp(n,h.x)+vec3(1.e-7)),max(0.,t));
}

// Where an outgoing ray meets a different crystal, solve the two
// tetrahedra as entry and exit slabs before accepting the silhouette.
vec2 interval(vec3 p, vec3 ray, int id) {
    vec3 x=unwarp(into(frames[id],p-origins[id].xyz),habits[id].x);
    vec3 d=unwarp(into(frames[id],ray),habits[id].x);
    float r=origins[id].w;
    vec4 v=tetra(d);
    vec4 s=sign(v);
    vec4 a=mix(minus_t[id],plus_t[id],step(vec4(0.),v));
    vec4 b=minus_t[id]+plus_t[id]-a;
    vec4 inv=1./max(abs(v),vec4(0.00001));
    vec3 inv2=1./max(abs(d),vec3(0.00001));
    float start=max(max4((-r*b-tetra(x)*s)*inv),hi((-r-x*sign(d))*inv2));
    float end=min(min4((r*a-tetra(x)*s)*inv),lo((r-x*sign(d))*inv2));
    return vec2(max(0.,start),end);
}

vec3 outside_light(vec3 p, vec3 d, int id, mat3 view, vec3 dye) {
    vec3 out_dir=view*d;
    vec3 light=vec3(0.017,0.014,0.022)+backdrop;
    float distance=10.0;
    float top=smoothstep(-0.39,0.65,out_dir.y);
    float port=smoothstep(.71,.912,-out_dir.z)*(1.-smoothstep(.942,.998,-out_dir.z));
    light+=vec3(1.,0.90,0.77)*(.024+top*.57+2.29*port);
    if (bed.x>0. && d.y< -0.001) {
        float t=max(0.,-p.y/d.y);
        float level=floor_data(p.xz+t*d.xz).x;
        if (level>-1.21) {
            t=max(0.,(level-p.y)/d.y);
            level=floor_data(p.xz+t*d.xz).x;
            if (level>-1.21) {
                distance=max(0.,(level-p.y)/d.y);
                light=substrate(p+distance*d);
            }
        }
    }
    for (int i=0; i<8; i++) {
        vec4 c=origins[i];
        if (c.w<=0.) break;
        if (i==id) continue;
        vec3 delta=c.xyz-p;
        vec3 q=delta-clamp(dot(d,delta),0.,distance)*d;
        float reach=1.84*c.w*max(1.,habits[i].x);
        if (dot(q,q)>reach*reach) continue;
        vec2 hit=interval(p,d,i);
        if (hit.x>=hit.y || hit.x>=distance) continue;
        distance=hit.x;
        vec3 facet=into(frames[i],(p+hit.y*d-c.xyz)/c.w);
        float glint=0.16+0.93*smoothstep(-0.9,1.2,facet.x+0.5*facet.y);
        light=vec3(0.024,0.019,0.015)+glint*exp2(-dye*((hit.y-hit.x)/c.w+0.12));
    }
    return light;
}

// Intersect a smaller, earlier growth stage rather than staining the
// front polygon. Its iron content counts only over the submerged length.
vec2 nucleus(vec3 p, vec3 d, int id, float length_v, float fraction) {
    vec4 o=tetra(unwarp(p,habits[id].x));
    vec4 v=tetra(unwarp(d,habits[id].x));
    vec4 t=1./max(abs(v),vec4(.00001));
    vec4 positive=plus_t[id]*fraction;
    vec4 negative=minus_t[id]*fraction;
    vec4 a=mix(negative,positive,step(vec4(0.),v));
    vec4 b=positive+negative-a;
    vec4 f=o*sign(v);
    float entry=max(0.,max4((-b-f)*t));
    float leave=min(length_v,min4((a-f)*t));
    return vec2(entry,max(0.,leave-entry));
}

vec3 transmit(vec3 p, vec3 n, vec3 eye, int id, vec4 spin, mat3 view,
              vec3 dye, float haze, float salt, float wear, float lod) {
    // At n=2.37, most rear facets return a second, oblique chord.
    // Deflect at the actual entry, reflect once, then use an angular
    // estimate of the remaining internal returns. No framebuffer copy.
    vec3 d=refract(-eye,n,0.422);
    vec4 first=exit_face(p,d,id);
    // At a silhouette the entry and exit can round to the same point.
    // The sample then sees the dark card through a vanishing sliver.
    if (first.w<.0005) return backdrop;
    vec3 q=p+d*first.w;
    vec3 u=d;
    vec4 hit=first;
    float cosine=dot(d,first.xyz);
    float extra=0.;
    if (cosine<.908) {
        u=reflect(d,first.xyz);
        hit=exit_face(q-0.0002*first.xyz,u,id);
        extra=hit.w;
        cosine=dot(u,hit.xyz);
    }
    vec3 wall=q+u*extra;
    vec3 returning=view*turn(spin,reflect(u,hit.xyz));
    float flash=0.8*returning.y-0.39*returning.x-0.28*returning.z+0.27*wall.z;
    vec3 source=vec3(1.,.844,.63)*(.014+1.16*smoothstep(-.17,.82,flash));
    // Blue remains trapped at angles at which red has already escaped.
    // Vary both the critical angle and the return from a bright slit.
    vec3 split=vec3(.445,.463,.486);
    source+=vec3(1.,.889,.716)*3.29*exp2(-49.*abs(flash-split));
    vec3 opening=smoothstep(vec3(.884,.892,.901),vec3(.921,.929,.938),vec3(cosine));
    if (opening.r>0.) {
        vec3 start=origins[id].xyz+turn(spin,wall)*origins[id].w;
        vec3 tangent=u-cosine*hit.xyz;
        float incidence=clamp(2.37*2.37*dot(tangent,tangent),.0,.999);
        vec3 dir=normalize(turn(spin,2.37*tangent+sqrt(1.-incidence)*hit.xyz));
        source=mix(source,outside_light(start,dir,id,view,dye),opening);
    }

    vec3 inside=p+d*(first.w*.47);
    vec4 ink=textureLod(flux,vec2(inside.x-.53*inside.z,inside.y+.61*inside.z)*.47+salt,lod);
    vec4 deep=textureLod(flux,vec2(q.z+.49*q.y,q.x+.5*q.y)*.65+phase,lod+.49);
    float density=.418+.56*ink.r+.42*deep.b+wear*.17;
    vec2 core=nucleus(p,d,id,first.w,.526+.177*salt+.046*(ink.r-.5));
    float depth=density*first.w+(.39+.61*salt)*core.y;
    float offset=smoothstep(.19,.83,deep.r);
    float clarity=1.-.52*wear*ink.b;
    vec3 shadow=exp2(-dye*(depth+extra*.62));
    vec3 t=exp2(-dye*depth);
    vec3 body=shadow*source*clarity;
    float side=dot((view*turn(spin,first.xyz)),vec3(-.51,.79,-.34));
    float kick=.021+1.55*smoothstep(-.42,.97,side+.52*inside.x-.33*inside.y);
    vec3 fill=colour==4 ? vec3(1.,.807,.457) : vec3(1.,.63,.291);
    body+=t*fill*kick*(.048+.534*offset+deep.g*1.16);
    if (core.y>0.) {
        vec3 k=p+d*core.x;
        vec4 growth=textureLod(flux,vec2(k.z-.49*k.x,k.y+.52*k.x)*.51+vec2(salt,.318),lod);
        float rim=smoothstep(.0,.091,core.y)*(1.-smoothstep(.14,.55,core.y));
        float glitter=(.039+.11*rim+.27*growth.g+.089*growth.a)*growth.r;
        vec3 inner=colour==4 ? vec3(1.21,.974,.421) : vec3(1.,.529,.139);
        body+=inner*glitter*(.51+kick)*exp2(-dye*core.x*density);
    }

    // Inclined cleavage sheets, clipped to the actual ray. A healed vein
    // is an inclusion at a definite depth even at grazing incidence.
    vec3 normal=normalize(vec3(.43+salt,.65,-.91));
    float slope=dot(normal,d);
    float cross_at=(.46*(salt-.5)-dot(normal,p))*sign(slope)/max(.00001,abs(slope));
    if (cross_at>0. && cross_at<first.w) {
        vec3 k=p+d*cross_at;
        vec4 veil=textureLod(flux,vec2(k.x+.41*k.z,k.y-.46*k.z)*.61+vec2(salt,phase),lod);
        float scatter=(veil.g*1.43+veil.a*.63)*smoothstep(.17,.61,veil.b);
        vec3 through=exp2(-dye*(.126+cross_at));
        body+=through*scatter*(.096+wear)*(.64+.46*kick);
    }
    vec3 scatter=exp2(-dye*(.43+.31*ink.b+.19*haze));
    body+=scatter*(1.-t)*(.041+.238*ink.r+.29*deep.g)*(.34+.68*kick);
    // The inclined return from a back facet opens a sliver of the
    // opposite window. Its colours separate before extinction in ZnS.
    if (!rising) {
        vec3 mirror=view*turn(spin,reflect(d,first.xyz));
        float line=dot(mirror,vec3(.69,.62,-.35))+.27*q.y-.19*q.x+.085*(deep.r-.5);
        vec3 slit=exp2(-abs(line-vec3(.253,.296,.345))*vec3(19.,23.,26.));
        vec3 flare=exp2(-dye*(.137+.61*first.w))*slit*(.52+1.71*deep.r+.83*deep.g);
        float strength=colour==0 || colour==4 ? .63 : (colour==1 ? .57 : .88);
        body*=mix(1.03,.72,smoothstep(.09,.69,core.y));
        body+=flare*strength*(1.-.59*haze)*smoothstep(.03,.46,first.w);
    }
    if (id==phantom_id) {
        body=early_blende(body,p,d,first.w,id,dye,salt,lod,haze);
    } else if (id==veil_id) {
        body=healed_blende(body,turn(spin,p),turn(spin,d),first.w,dye,salt,lod,haze);
    }
    if (rising && id<2) {
        float unit=origins[id].w;
        vec3 start=origins[id].xyz+turn(spin,p)*unit;
        body=counterflow(body,start,turn(spin,d),first.w*unit,dye,unit);
    } else if (banded) {
        float unit=origins[id].w;
        vec3 start=origins[id].xyz+turn(spin,p)*unit;
        body=iron_seam(body,dye,start,turn(spin,d),first.w*unit,unit,ink.r,deep.b);
    }
    return mix(backdrop,body,smoothstep(.0,.116,first.w));
}
