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
