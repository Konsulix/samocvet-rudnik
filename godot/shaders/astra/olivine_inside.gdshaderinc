// Internal features use the camera's refracted segment in crystal space.
// No screen-space textures and no overlay geometry.
uniform bool capped = false;
uniform int heart_mode = 0;
uniform float phase;
uniform float handed;
uniform vec3 core;
uniform mat3 heart_frame;
uniform sampler2D oxide : repeat_disable, filter_linear_mipmap;

float gold_fraction(float a,float b,float level) {
    // Divided difference of the integral of a softened step. The result
    // is a path fraction even when the beam is almost parallel to a band.
    float hi0=max(a,b)-level;
    float lo0=min(a,b)-level;
    float width=hi0-lo0;
    float s=0.032;
    if (width<0.001) return smoothstep(-s,s,hi0);
    float h=clamp(hi0+s,0.0,2.0*s);
    float l=clamp(lo0+s,0.0,2.0*s);
    float ramp=(h*h-l*l)/(4.0*s);
    return clamp((ramp+max(hi0-s,0.0)-max(lo0-s,0.0))/width,0.0,1.0);
}

float layer_height(vec3 q) {
    return q.y+0.12*handed*q.x-0.058*q.z+0.074*abs(q.x)+0.038*abs(q.z);
}

vec3 honey(vec3 absorb,vec3 p,vec3 q,vec3 rear,float t1,float t2,float haze) {
    float a=layer_height(p);
    float b=layer_height(q);
    float c=layer_height(rear);
    float level=0.31+phase*0.24+0.135*(haze-0.51);
    float part=(gold_fraction(a,b,level)*t1+gold_fraction(b,c,level)*t2)/max(0.0001,t1+t2);
    float seam=gold_fraction(a,b,level-0.12)-gold_fraction(a,b,level-0.063);
    float lip=gold_fraction(a,b,level+0.064)-gold_fraction(a,b,level+0.12);
    vec3 cap=mix(absorb,vec3(0.81,1.55,5.76),part);
    return cap*(1.0-0.23*seam)+vec3(0.26,0.48,0.56)*lip;
}

// Four opposite pairs of planes cut out the chrome spinel octahedron.
vec3 chromite(vec3 body,vec3 origin,vec3 d,float reach,float scale,vec3 sigma,
              vec3 u,vec3 v,vec3 n,float seed) {
    mat3 axes=mat3(u,v,n);
    vec3 cuboid=vec3(1.37,0.89,0.78)*scale;
    vec3 p=transpose(axes)*origin/cuboid;
    vec3 ray=transpose(axes)*d/cuboid;
    vec4 x=vec4(1,1,-1,-1);
    vec4 y=vec4(1,-1,1,-1);
    vec4 start=p.z+p.x*x+p.y*y;
    vec4 rate=ray.z+ray.x*x+ray.y*y;
    float enter=-first4(slabs(vec4(1),start,-rate));
    float leave=first4(slabs(vec4(1),start,rate));
    if (enter>0.0 && enter<min(reach,leave)) {
        vec3 facet=axes*normalize(sign(p+enter*ray)/cuboid);
        vec3 refl=frame*reflect(d,facet);
        vec3 ink=vec3(0.036,0.026,0.022)*(0.48+seed+0.77*refl.y);
        return (ink+studio(refl,0.136)*0.14)*exp2(-sigma*enter);
    }
    return body;
}

// Two planes meet along an oblique hinge. Resolve the visible side of
// the crack and only then sample the deposit in its unfolded coordinates.
vec3 iron_fern(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 inv=1.0/radius[0].xyz;
    vec3 o=(p-core)*inv;
    vec3 d=ray*inv;
    vec3 hinge=vec3(handed,0.21,0.0);
    vec3 n=vec3(-0.17*handed,phase*0.34-0.21,1.0);
    float t=plane_at(o,d,n+hinge*0.29,0.0);
    float side=1.0;
    if (dot(o+t*d,hinge)<0.0) {
        t=plane_at(o,d,n-hinge*0.29,0.0);
        side=-1.0;
        if (dot(o+t*d,hinge)>0.0) return body;
    }
    if (t<=0.0 || t>=limit) return body;
    vec3 hit=o+t*d;
    vec2 uv=vec2(hit.x*handed,hit.y)/vec2(1.85,1.76)+0.5;
    if (max(abs(uv.x-0.5),abs(uv.y-0.5))>0.50) return body;
    float lod=clamp(log2(262.*pixel),0.0,5.0);
    vec2 film=textureLod(oxide,uv,lod).rg;
    float bloom=textureLod(oxide,uv,lod+2.2).r;
    vec3 facet=normalize((n+hinge*(side*0.29))*inv);
    vec3 reflection=frame*reflect(ray,facet);
    float fleck=smoothstep(0.42,0.92,film.y/max(0.06,film.x));
    float bronze=smoothstep(0.19,0.92,reflection.y-reflection.x*0.52+fleck*0.44);
    vec3 bronze_light=vec3(1.01,0.49,0.127)*bronze*(0.06+0.73*fleck);
    vec3 magnetite=vec3(0.044,0.019,0.006)+bronze_light+vec3(0.16,0.067,0.015)*fleck;
    float join=smoothstep(0.0,0.07,min(t,limit-t)*inv.x);
    vec3 rust=exp2(-vec3(0.6,2.4,3.8)*bloom*join);
    float cover=smoothstep(0.019,0.70,film.r)*join*0.93;
    return mix(body*rust,exp2(-sigma*t)*magnetite,cover);
}

// A lily pad is an extremely thin, partly healed disk around a grain
// of opaque chromite. Individual pads have distinct tilts and depths.
vec3 lily(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,
          vec3 center,vec3 plane,float r,float seed,float pixel) {
    vec3 norm=normalize(plane);
    vec3 o=p-center;
    float t=plane_at(o,ray,norm,0.0);
    if (t<=0.0 || t>=limit) return body;
    vec3 u=normalize(cross(heart_frame[1],norm));
    vec3 v=cross(norm,u);
    vec3 at=(o+t*ray)/r;
    vec2 h=vec2(dot(at,u),dot(at,v));
    h+=vec2(seed*0.38-0.18,seed*0.19-0.075);
    h.y*=1.21;
    float x=length(h);
    if (x>1.28) return body;
    float grain_lod=clamp(log2(211.0*pixel/r),0.0,6.0);
    vec4 leaf=textureLod(growth,h*vec2(0.17,0.31)+seed,grain_lod);
    vec2 axis=vec2(sin(seed*8.6),cos(seed*8.6));
    float angle=dot(h,axis);
    float cut=dot(h,vec2(axis.y,-axis.x));
    float ed=clamp(pixel/r,0.006,0.092);
    float rho=x+0.19*(leaf.b-0.43)+0.054*leaf.a+0.053*sin(6.7*angle+0.37);
    float edge=1.0-smoothstep(0.96-ed,1.0+ed,rho);
    float notch=smoothstep(0.31,0.89,angle+leaf.b*0.52)*smoothstep(0.07,0.91,cut+leaf.a+0.55);
    float slit=(1.0-smoothstep(ed*0.28,ed+0.018,abs(cut+0.12*(leaf.b-0.5))))*step(0.0,angle);
    float disc=edge*(1.0-notch)*smoothstep(0.0,r*0.101,min(t,limit-t));
    float rim=(1.0-smoothstep(0.007,0.043+ed,abs(rho-0.934)))+0.31*slit;
    float line=1.0-smoothstep(0.004,0.014+ed,abs(rho-0.81+0.19*angle));
    float tilt=abs(dot(ray,norm));
    vec3 bend=normalize(norm+0.19*at+0.13*(leaf.g-0.50)*u);
    vec3 refl=frame*reflect(ray,bend);
    float lighting=smoothstep(-0.49,0.62,refl.y-refl.x*0.84+0.53*cut);
    float bands=(1.0-0.54*rho*rho+0.22*leaf.b+0.43*angle+0.094*leaf.a)*(0.42+0.68*tilt);
    vec3 oil=0.5+0.5*cos(vec3(8.97,11.68,15.28)*bands+seed*3.1);
    vec3 film=mix(vec3(0.06,0.09,0.072),vec3(0.85,0.81,0.66),lighting);
    film*=0.33+0.79*oil;
    float sparkle=0.11+0.89*smoothstep(-0.21,0.38,cut+0.23*angle+leaf.b*0.26);
    vec3 glint=vec3(1.0,0.94,0.81)*(1.04*rim+0.49*line+0.59*leaf.a)*sparkle;
    vec3 tint=exp2(-sigma*t);
    float silver=clamp(0.15+0.41*leaf.b+0.61*rim+0.61*leaf.a,0.0,0.98);
    body=mix(body,tint*(film+glint),disc*silver);
    return chromite(body,o,ray,limit,r*(0.133+0.051*seed),sigma,u,v,norm,seed);
}

vec3 pads(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 u=heart_frame[0];
    vec3 v=heart_frame[1];
    vec3 w=heart_frame[2];
    float width=radius[0].x;
    float off=0.51+0.13*phase;
    vec3 low=core+width*(0.35*handed*u-(0.26+phase*0.21)*v-0.21*w);
    vec3 high=core+width*((phase-0.47)*handed*u+0.41*v-0.029*w);
    if (phase<0.76) body=lily(body,p,ray,limit,sigma,low,w-1.48*v+0.84*u,width*0.34,0.77-phase*0.51,pixel);
    if (phase>0.22) body=lily(body,p,ray,limit,sigma,high,w+0.94*v-1.15*handed*u,width*0.27,0.21+0.39*phase,pixel);
    return lily(body,p,ray,limit,sigma,core,w+v*(0.77+phase*0.81)+u*(phase-0.30)*1.4,
            width*off,0.41+0.53*phase,pixel);
}


// A little dawn trapped below ground. Three separate joints of iron
// make the distant ridge, the middle peaks and the near escarpment.
// They clip the buried sun and exchange depth as the stone is turned.
vec3 escarpment(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,
                vec3 sun,vec3 plane,float z,float base,float order,float pixel) {
    float t=plane_at(p,ray,plane,z);
    if (t<=0.0 || t>=limit) return body;
    vec3 a=p+ray*t;
    float lod=clamp(log2(228.0*pixel),0.0,4.0);
    float h=a.x+phase*1.93+order*0.71;
    float steppe=textureLod(growth,vec2(h*0.15,order*0.294+phase),lod).b;
    vec4 grit=textureLod(growth,vec2(h*0.58,order*0.359+phase),lod);
    float crest=base+0.27*(steppe-0.44)+0.13*(grit.b-0.47)+0.084*abs(sin(h*4.6+order));
    crest+=0.18*abs(a.x-sun.x)-0.073*abs(sin(h*14.1+steppe));
    float above=a.y-crest;
    float edge=clamp(pixel,0.003,0.028);
    float cover=1.0-smoothstep(-edge,edge,above);
    float ragged=a.x*(0.98+0.19*order);
    float depth=-a.y-0.07*steppe;
    float end=1.0-smoothstep(0.33,0.90,length(vec2(ragged,depth*1.57)));
    end*=smoothstep(0.0,0.047,min(t,limit-t));
    vec4 stone_grit=textureLod(growth,a.xy*vec2(0.69,1.15)+order*0.61,lod);
    float band=1.0-smoothstep(0.0,0.031+edge,abs(above));
    float reach=exp2(-2.51*length(a.xy-sun.xy));
    vec3 tint=exp2(-sigma*t);
    float face=clamp(0.79+0.87*stone_grit.a+1.07*(stone_grit.b-0.42)+0.33*(grit.r-0.5),0.23,1.67);
    vec3 ridge=mix(vec3(0.55,0.243,0.079),vec3(0.045,0.037,0.023),order);
    vec3 light=vec3(1.0,0.49,0.11)*reach*band*(0.16+grit.a);
    float fold=abs(above+0.12+0.073*stone_grit.b);
    light+=vec3(0.97,0.56,0.19)*reach*(0.13+0.72*stone_grit.a)*
        (1.0-smoothstep(0.004,0.057+stone_grit.g*0.074,fold));
    float mist=smoothstep(0.0,0.29,above)*(1.0-smoothstep(0.035,0.34,above));
    vec3 b=body+tint*vec3(0.57,0.19,0.021)*mist*end*reach;
    return mix(b,tint*(ridge*face+light),cover*end);
}

vec3 buried_dawn(vec3 body,vec3 at,vec3 d,float distance_max,vec3 dye_local,float pixel) {
    float width=radius[0].x;
    vec3 p=transpose(heart_frame)*(at-core)/width;
    vec3 ray=transpose(heart_frame)*d;
    p.x*=handed;
    ray.x*=handed;
    float limit=distance_max/width;
    vec3 sigma=dye_local*width;
    vec3 sun=vec3((phase-0.5)*0.46,0.081+phase*0.102,-0.256);
    vec3 o=p-sun;
    float r=0.189-0.042*phase;
    float t=-dot(o,ray);
    float near_t=clamp(t,0.0,limit);
    vec3 b=o+near_t*ray;
    float offset=length(b);
    float lod=clamp(log2(214.*pixel),0.0,5.0);
    vec4 veil=textureLod(growth,b.xy*vec2(0.29,1.36)+phase,lod);
    float y=b.y+0.027*(veil.b-0.5);
    float haze=exp2(-6.19*length(vec3(0.71*b.x,1.14*y,b.z)));
    float cover=smoothstep(-0.23,0.12,min(t,limit-t));
    vec3 tint=exp2(-sigma*0.59*near_t);
    float glow=clamp(haze*cover*(1.68+0.57*veil.b),0.,0.92);
    vec3 air=vec3(1.59,0.39,0.031)*(0.43+0.91*veil.b)+vec3(1.07,0.57,0.17)*haze;
    body=mix(body,air*tint,glow);
    // Exact first intersection with the hot sphere. The crack profiles
    // are evaluated only in front of this hit when viewing from the back.
    vec3 closest=o+t*ray;
    float disc=t-sqrt(max(0.0,r*r-dot(closest,closest)));
    if (t>0.0 && disc<limit && offset<r+pixel) {
        float hot=1.0-smoothstep(r-pixel,r+pixel,offset);
        vec3 amber=mix(vec3(3.21,0.61,0.056),vec3(4.71,2.30,1.16),smoothstep(-r,r,y));
        body=mix(body,amber*(0.49+0.68*veil.b)*exp2(-sigma*max(0.,disc)*0.39),hot);
        if (hot>0.5) limit=max(0.0,disc);
    }
    if (ray.z>0.0) {
        body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.19,0.09,1),0.269,-0.23,0.97,pixel);
        body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.063,-0.129,1),0.098,-0.127,0.59,pixel);
        return escarpment(body,p,ray,limit,sigma,sun,vec3(-0.14,0.065,1),-0.068,-0.038,0.11,pixel);
    }
    body=escarpment(body,p,ray,limit,sigma,sun,vec3(-0.14,0.065,1),-0.068,-0.038,0.11,pixel);
    body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.063,-0.129,1),0.098,-0.127,0.59,pixel);
    return escarpment(body,p,ray,limit,sigma,sun,vec3(0.19,0.09,1),0.269,-0.23,0.97,pixel);
}

// The entire family and its lava recur inside the first three crystals.
// Magnify the refracted ray into specimen space. Its intersections reuse
// the actual cuts, axes, proportions and centres of the parent specimen.
uniform vec4 replica;
uniform vec4 strata[24];
uniform vec2 shear;

// Four break planes at once. The inclusion retains the split faces of
// the rock; the little scales of its weathering only modulate the light.
vec4 relic(vec3 origin,vec3 ray) {
    vec3 p=(bed_inv*origin)/bed_size+vec3(0,0.9,0);
    vec3 d=(bed_inv*ray)/bed_size;
    p.xz-=p.y*shear;
    d.xz-=d.y*shear;
    float start=-32.0;
    float stop_at=32.0;
    vec3 facet=vec3(0.0);
    for (int i=0;i<8;i++) {
        vec4 x=strata[3*i];
        vec4 y=strata[3*i+1];
        vec4 z=strata[3*i+2];
        vec4 gap=1.0-p.x*x-p.y*y-p.z*z;
        vec4 speed=d.x*x+d.y*y+d.z*z;
        vec4 times=gap/mix(-max(abs(speed),vec4(1e-6)),max(abs(speed),vec4(1e-6)),step(vec4(0),speed));
        vec4 entering=1.0-step(vec4(0.0),speed);
        vec4 leads=mix(vec4(-32.0),times,entering);
        float near_t=-first4(-leads);
        if (near_t>start) {
            start=near_t;
            vec4 mask=step(vec4(start),leads);
            facet=vec3(dot(x,mask),dot(y,mask),dot(z,mask));
        }
        stop_at=min(stop_at,first4(mix(times,vec4(32.0),entering)));
    }
    if (start>=stop_at || start<=0.0) return vec4(0,0,0,32);
    facet.y-=dot(facet.xz,shear);
    return vec4(transpose(bed_inv)*normalize(facet/bed_size),start);
}

vec3 future_growth(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel,int id) {
    vec4 inv=reverse_spin[0];
    vec4 to_world=vec4(-inv.xyz,inv.w);
    float scale=replica.w*radius[id].x/radius[0].x;
    vec3 origin=rotate_by(to_world,p-vec3(0,0.07,0.12)*radius[id].xyz)/scale+replica.xyz;
    vec3 d=rotate_by(to_world,ray);
    vec4 rock=relic(origin,d);
    float best=min(limit/scale,rock.w);
    int winner=-1;
    vec3 face=rock.xyz;
    vec3 address=vec3(0);
    float thickness=0.0;
    for (int i=0;i<31;i++) {
        vec3 delta=origin-anchors[i].xyz;
        vec3 b=delta+d*clamp(-dot(d,delta),0.0,best);
        if (dot(b,b)>radius[i].w*radius[i].w) continue;
        vec3 o=rotate_by(reverse_spin[i],delta);
        vec3 v=rotate_by(reverse_spin[i],d);
        vec4 front=prism_bound(o,-v,i);
        float start=-front.w;
        if (start<=0.0 || start>=best) continue;
        vec4 back=prism_bound(o,v,i);
        if (start>=back.w) continue;
        best=start;
        winner=i;
        address=(o+v*best)/radius[i].xyz;
        face=front.xyz;
        thickness=(back.w-start)/radius[i].x;
    }
    vec3 lamp=normalize(vec3(-0.74,0.81,0.13));
    vec3 tint=exp2(-sigma*best*scale);
    if (winner<0) {
        if (rock.w>=limit/scale) return body;
        vec3 n=frame*rotate_by(inv,face);
        vec3 host_light=foot_colour(origin+rock.w*d)*(0.31+max(0.,dot(n,lamp)));
        return mix(body,host_light*tint,0.92);
    }
    vec4 spin_local=reverse_spin[winner];
    float lod=clamp(log2(1341.0*pixel),0.0,6.0);
    vec2 uv=address.xy+address.z*vec2(0.66,-0.71);
    vec4 fleck=textureLod(growth,uv*vec2(0.46,0.28)+float(winner)*0.43+phase,lod);
    vec3 facet=normalize(face+vec3(fleck.rg-0.5,fleck.b-0.45)*0.28);
    vec3 n=rotate_by(inv,rotate_by(vec4(-spin_local.xyz,spin_local.w),facet));
    vec3 r=frame*reflect(ray,n);
    float sky=smoothstep(-0.74,0.85,r.y-0.64*r.x+0.21*address.y);
    vec3 bronze=mix(vec3(0.039,0.015,0.006),vec3(0.93,0.42,0.097),sky*sky);
    bronze*=0.21+1.26*fleck.b+0.77*fleck.a;
    bronze+=studio(r,0.11)*0.14;
    vec3 transmission=exp2(-vec3(0.81,1.93,3.8)*thickness*(0.62+fleck.b));
    return mix(bronze*tint,body,0.049+transmission*0.88);
}

// A torn flake of the alloy has been drawn out with the glass. Clip
// the iron to the first path segment, then sample the damage along
// stretched grain coordinates on that internal fracture.
vec3 drawn_iron(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,int id,float key,float pixel) {
    vec3 inv=1.0/radius[id].xyz;
    vec3 o=p*inv;
    vec3 d=ray*inv;
    vec4 k=slopes[id];
    vec3 plane=vec3(0.83*key-0.44,phase*0.23-0.12,1);
    float t=plane_at(o,d,plane,0.25*k.w);
    if (t<=0.0 || t>=limit) return body;
    vec3 hit=o+t*d;
    float r=mix(k.x,1.0,hit.y*hit.y)+k.y*hit.y;
    float x=(hit.x-k.z*(1.0-hit.y*hit.y))/max(0.16,r);
    vec2 uv=vec2(0.36*x,hit.y*0.114)+vec2(key,phase);
    float lod=clamp(log2(376.0*pixel),0.0,5.0);
    vec4 band=textureLod(growth,uv,lod);
    vec4 grit=textureLod(growth,uv*vec2(1.91,4.7),lod);
    float tongue=abs(hit.y)+0.57*(band.b-0.41)+0.29*(grit.b-0.46);
    float stain=smoothstep(0.18,0.96,tongue);
    float seam=abs(band.b-0.63+0.12*grit.b);
    float strands=(1.0-smoothstep(0.009,0.043+pixel,seam))*smoothstep(0.23,0.76,abs(hit.y));
    float flakes=smoothstep(0.57,0.93,grit.r+grit.a*0.76);
    float cover=clamp(smoothstep(0.63,0.89,tongue)+strands*0.81+flakes*stain,0.,0.97);
    float e=smoothstep(0.0,0.14,min(t,limit-t)*inv.z);
    vec3 m=normalize(plane*inv+(grit.rgb-0.47)*inv*0.79);
    vec3 refl=frame*reflect(ray,m);
    float high=smoothstep(-0.49,0.84,refl.y-0.67*refl.x+band.b-0.41);
    vec3 bronze=mix(vec3(0.067,0.041,0.023),vec3(0.78,0.57,0.32),high*high);
    bronze*=0.26+grit.g+0.91*flakes;
    bronze+=vec3(0.72,0.73,0.66)*strands*high+studio(refl,0.16)*0.054;
    vec3 stain_tint=exp2(-vec3(0.63,1.61,2.38)*stain*e);
    return mix(body*stain_tint,bronze*exp2(-sigma*t),cover*e);
}
