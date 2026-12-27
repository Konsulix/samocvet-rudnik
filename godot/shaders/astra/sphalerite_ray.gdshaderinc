uniform bool banded;
uniform vec4 section;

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
    vec3 dark=exp2(-vec3(2.89,3.8,4.3)*soot);
    vec3 seam=body*dark+vec3(.009,.005,.009)*(1.-dark);
    vec4 depth=(vec4(-.161,-.091,.119,.205)-start)*sign(rate)/span;
    vec4 glow=exp2(-7.*abs(depth)/unit);
    vec4 window=smoothstep(vec4(-.013),vec4(.012),depth)
              *(1.-smoothstep(vec4(reach-.012),vec4(reach+.012),depth));
    float glint=dot(glow*window,vec4(.84,.24,1.,.51));
    float pale=clamp(b,.108,.146)-clamp(a,.108,.146);
    pale+=clamp(b,-.175,-.14)-clamp(a,-.175,-.14);
    float foil=1.-exp2(-7.3*pale/(unit*span));
    vec3 gold=vec3(.77,.337,.078)*(.33+.95*grain);
    float bury=exp2(-3.55*max(0.,abs(start)-.19)/span/unit);
    return seam+gold*(foil*(.068+.26*bury)+glint*.93)*exp2(-.064*dye);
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
        float rate=dot(d,cut.xyz);
        if (rate<0.00001) continue;
        float hit=(cut.w-dot(p,cut.xyz))/rate;
        if (hit<t) {
            t=hit;
            n=cut.xyz;
        }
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
    float top=smoothstep(-0.49,0.45,out_dir.y);
    light+=vec3(1.,0.90,0.77)*(0.036+top*0.58+1.86*smoothstep(0.82,0.99,-out_dir.z));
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

vec3 transmit(vec3 p, vec3 n, vec3 eye, int id, vec4 spin, mat3 view,
              vec3 dye, float haze, float salt, float wear) {
    // At n=2.37, most rear facets return a second, oblique chord.
    // Deflect at the actual entry, reflect once, then use an angular
    // estimate of the remaining internal returns. No framebuffer copy.
    vec3 d=refract(-eye,n,0.422);
    vec4 first=exit_face(p,d,id);
    vec3 q=p+d*first.w;
    float path=first.w;
    vec3 u=d;
    vec4 hit=first;
    float cosine=dot(d,first.xyz);
    float tir=1.-smoothstep(0.88,0.927,cosine);
    float extra=0.;
    if (tir>0.) {
        u=reflect(d,first.xyz);
        hit=exit_face(q-0.0002*first.xyz,u,id);
        extra=hit.w;
        path+=extra;
        cosine=dot(u,hit.xyz);
    }
    vec3 wall=q+u*extra;
    vec3 end_normal=turn(spin,hit.xyz);
    vec3 site=origins[id].xyz+turn(spin,wall)*origins[id].w;
    vec3 returning=view*turn(spin,reflect(u,hit.xyz));
    float flash=0.8*returning.y-0.39*returning.x-0.28*returning.z+0.27*wall.z;
    vec3 source=vec3(1.,0.87,0.67)*(0.035+1.01*smoothstep(-0.35,0.78,flash));
    source+=vec3(1.,0.94,0.85)*3.1*exp2(-56.*abs(flash-0.46));
    float open=smoothstep(0.886,0.944,cosine);
    if (open>0.) {
        vec3 out_dir=refract(u,-hit.xyz,2.37);
        vec3 dir=normalize(turn(spin,out_dir)+0.029*end_normal);
        source=mix(source,outside_light(site,dir,id,view,dye),open);
    }

    // Sample one point inside the forward chord and one near its far
    // end. Blue is absorbed more strongly than red in the amber varieties.
    vec3 inside=p+d*(first.w*.47);
    vec4 ink=textureLod(flux,vec2(inside.x-.53*inside.z,inside.y+.61*inside.z)*.47+salt,0.8);
    vec4 deep=textureLod(flux,vec2(q.z+.49*q.y,q.x+.5*q.y)*.65+phase,1.3);
    float density=0.64+0.49*ink.r+0.37*deep.b+wear*0.19;
    float offset=smoothstep(0.17,0.85,deep.r);
    float clarity=1.-0.58*wear*ink.b;
    vec3 shadow=exp2(-dye*(density*(first.w+extra*0.64)));
    vec3 t=exp2(-dye*density*first.w);
    vec3 body=shadow*source*clarity;
    float side=dot((view*turn(spin,first.xyz)),vec3(-.51,.79,-.34));
    float kick=0.04+1.45*smoothstep(-0.46,.96,side+0.51*inside.x-0.32*inside.y);
    body+=t*vec3(1.0,0.66,0.32)*kick*(0.074+0.52*offset+deep.g*1.05);
    // Inclined cleavage sheets, clipped to the actual ray. A healed vein
    // is an inclusion at a definite depth even at grazing incidence.
    vec3 normal=normalize(vec3(0.43+salt,0.65,-0.91));
    float slope=dot(normal,d);
    float cross_at=(0.46*(salt-.5)-dot(normal,p))/(slope+0.00001);
    if (cross_at>0. && cross_at<first.w) {
        vec3 k=p+d*cross_at;
        vec4 veil=texture(flux,vec2(k.x+.41*k.z,k.y-.46*k.z)*.61+vec2(salt,phase));
        float scatter=(veil.g*1.28+veil.a*.68)*smoothstep(.17,.61,veil.b);
        vec3 through=exp2(-dye*(0.23+cross_at));
        body+=through*scatter*(0.11+wear)*(0.63+0.43*kick);
    }
    vec3 scatter=exp2(-dye*(0.43+0.31*ink.b+0.19*haze));
    body+=scatter*(1.-t)*(0.078+0.22*ink.r+0.23*deep.g)*(0.41+0.71*kick);
    if (rising && id<2) {
        float unit=origins[id].w;
        vec3 start=origins[id].xyz+turn(spin,p)*unit;
        body=counterflow(body,start,turn(spin,d),first.w*unit,dye,unit);
    } else if (banded) {
        float unit=origins[id].w;
        vec3 start=origins[id].xyz+turn(spin,p)*unit;
        body=iron_seam(body,dye,start,turn(spin,d),first.w*unit,unit,ink.r,deep.b);
    }
    return body;
}
