// Optical inclusions. Distances are measured from the refracted entry,
// clipped at the actual first exit, including any percussion plane.
uniform int inclusion;
uniform int marked;

vec3 face_front(vec4 rotation) {
    vec3 f = rotate_by(vec4(-rotation.xyz,rotation.w),vec3(0,0.12,1));
    return normalize(vec3(f.x,0,f.z)+vec3(0,0,0.0001));
}

// Two generations of dusty quartz grown over a dark seed. Clip the chord
// against the six walls and six old roof planes, recovering the thickness
// seen through the previous crystal and the point hit on its near skin.
vec3 ghost(vec3 body,vec3 p,vec3 ray,float reach,float apex,float r,
           vec3 extinction,float seed,float second,float pixel) {
    p.xz += vec2(0.082,-0.037)*(0.5+seed-1.42*second);
    vec3 x = section(p.xz);
    vec3 d = section(ray.xz);
    vec3 a = (-r-x)*reciprocal(d);
    vec3 b = (r-x)*reciprocal(d);
    float start = hi(min(a,b));
    float stop = lo(max(a,b));
    float k = 1.34+0.14*second;
    vec3 va = ray.y+k*d;
    vec3 vb = ray.y-k*d;
    vec3 ta = (apex-p.y-k*x)*reciprocal(va);
    vec3 tb = (apex+0.084-p.y+k*x)*reciprocal(vb);
    vec3 nears = max(mix(ta,vec3(-1000),step(vec3(0),va)),mix(tb,vec3(-1000),step(vec3(0),vb)));
    vec3 fars = min(mix(vec3(1000),ta,step(vec3(0),va)),mix(vec3(1000),tb,step(vec3(0),vb)));
    float near_cap = hi(nears);
    float enter = max(0.0,max(start,near_cap));
    float leave = min(reach,min(stop,lo(fars)));
    float thickness = leave-enter;
    float cover = smoothstep(0.0,0.045+pixel,thickness);
    vec3 q = p+ray*clamp(enter,0.0,reach);
    vec3 u = section(q.xz);
    float roof = apex-q.y-max(hi(u)*k,hi(-u)*k-0.084);
    float wall = r-hi(abs(u));
    float edge = max(wall,roof*0.68);
    vec4 dust = texture(fields,vec2(q.x-0.53*q.z,q.y-0.27*q.x+0.31*q.z)*0.46+seed);
    float lid = smoothstep(-0.027-pixel,0.038+pixel,near_cap-start);
    float crest = exp(-12.0*abs(edge));
    float side = 1.0-smoothstep(0.0,r*(0.15+0.06*dust.r),max(0.0,thickness));
    float blend = smoothstep(0.05,0.36,q.y/apex);
    float cut = clamp(0.31+0.41*dust.r+0.22*dust.g+0.09*u.x/r,0.0,1.0);
    float scatter = (0.057+0.41*lid+0.69*crest+0.33*side)*cut*(0.69+0.79*dust.g);
    vec3 milk = mix(vec3(0.86,0.88,1.0),vec3(1.0,0.72,0.438),second*0.81);
    vec3 tr = exp(-extinction*enter);
    vec3 under = body*exp(-vec3(0.67,1.14,1.25)*max(0.0,thickness));
    vec3 skin = milk*scatter*tr*(1.2-0.36*second);
    return mix(body,under+skin,cover*blend);
}

// Finite rutile needles fan out in two growth directions. Project the closest
// pair of points on the transmitted segment and each filament. The apparent
// width is filtered in crystal units to keep fine hairs visible on a card.
vec3 spray(vec3 body,vec3 p,vec3 d,float reach,float h,vec3 front,
           vec3 extinction,float seed,float pixel) {
    vec3 right = vec3(front.z,0,-front.x);
    vec3 sun = vec3(0.0);
    float shadow = 0.0;
    for (int i=0;i<13;i++) {
        float j = float(i);
        float a = fract(j*0.618034+seed*3.1);
        float b = fract(j*0.414214-seed);
        float group = step(8.5,j);
        float off = mix(0.29,-0.09,group);
        vec3 root = front*(0.14+0.11*a)+right*(off+0.061*(b-0.5))
                  +vec3(0,(0.276+0.101*group+0.052*b)*h,0);
        float spread = mix(0.23*j-0.93,0.36*(j-9.0)-0.25,group);
        vec3 end = right*spread+front*(0.73*b-0.39)+vec3(0,(0.55+0.323*a-0.17*group)*h,0);
        vec3 v = end-root;
        vec3 u = root-p;
        float ds = dot(v,d);
        float denom = max(0.00001,dot(v,v)-ds*ds);
        float f = clamp((dot(u,d)*ds-dot(v,u))/denom,0.0,1.0);
        vec3 w = u+f*v;
        float t = clamp(dot(w,d),0.0,reach);
        float radius = (0.008+0.012*b)*(1.08-0.44*f);
        float dist = length(w-t*d);
        float width = max(radius,0.54*pixel);
        float core = 1.0-smoothstep(0.24*width,1.63*width,dist);
        float halo = 1.0-smoothstep(0.33*width,0.058+width,dist);
        float gleam = 0.34+0.66*abs(dot(frame*normalize(v),normalize(vec3(0.65,0.33,0.55))));
        float taper = (1.0-smoothstep(0.84,1.02,f))*min(1.0,1.73*radius/width);
        vec3 amber = mix(vec3(0.69,0.167,0.017),vec3(1.0,0.693,0.171),a);
        sun += amber*(0.169*halo+3.67*core)*gleam*taper*exp(-extinction*t);
        shadow = max(shadow,core*taper);
    }
    return body*(1.0-0.81*shadow)+sun;
}

// A healed inclined fissure. The apparent colour of the thicker, iridescent
// variety changes with both local film thickness and the ray's incidence.
vec3 fissure(vec3 body,vec3 p,vec3 d,float reach,float h,vec3 front,
             vec3 extinction,float seed,float wear,bool iris) {
    vec3 right = vec3(front.z,0,-front.x);
    float hand = seed<0.5 ? -1.0 : 1.0;
    vec3 plane = normalize(front*(0.43+0.34*seed)+right*(0.59*hand)+vec3(0,0.45,0));
    vec3 center = front*0.11+vec3(0,h*(iris ? 0.565 : 0.245+0.245*seed),0);
    float rate = dot(plane,d);
    float t = dot(center-p,plane)/(rate+(rate<0.0 ? -0.0001 : 0.0001));
    vec3 local = p+d*clamp(t,0.0,reach)-center;
    vec2 at = vec2(dot(local,right),local.y);
    vec2 uv = vec2(at.x-0.46*hand*at.y,at.y+0.74*hand*at.x);
    vec4 cracks = texture(fields,uv*vec2(0.267,0.39)+vec2(phase,seed));
    vec4 grain = texture(fields,vec2(uv.x*0.173-0.24*uv.y,uv.y*0.63)-seed);
    float f = length(uv*vec2(0.74,1.65))+(0.52-cracks.r)*0.79+0.29*(grain.r-0.5);
    float boundary = smoothstep(0.0,0.113,min(t,reach-t))*smoothstep(0.069,0.24,abs(rate));
    float scale = iris ? 1.0 : 0.62+0.29*wear;
    float aperture = (1.0-smoothstep(0.72*scale,1.09*scale,f))*boundary;
    float rind = 1.0-smoothstep(0.002,0.095,abs(f-0.855*scale));
    float plume = clamp(0.049+0.95*cracks.g+0.62*grain.g,0.0,1.0);
    vec3 tr = exp(-extinction*max(0.0,t));
    if (iris) {
        float film = 0.64*uv.x+0.813*uv.y+0.32*cracks.r+0.109*grain.r+1.6*abs(rate)+seed;
        vec3 spectrum = 0.5+0.5*cos(6.283185*film+vec3(0.0,2.13,4.27));
        spectrum = mix(spectrum,vec3(0.65,0.81,1.0),0.13+0.53*plume);
        float shine = 0.57+0.43*abs((frame*reflect(d,plane)).y);
        vec3 flare = spectrum*(0.51+0.54*plume+0.38*rind)*shine;
        body += (flare+vec3(0.32,0.277,0.223)*grain.g)*tr*aperture;
    } else {
        vec3 dust = mix(vec3(0.54,0.66,0.76),vec3(1,0.76,0.55),cracks.r);
        body += dust*tr*aperture*(plume*0.52+rind*0.36)*wear;
    }
    return body;
}

vec3 inside_quartz(vec3 body,vec3 p,vec3 ray,float reach,float h,int slot,
                   vec3 extinction,float seed,float wear,float pixel) {
    vec3 front = face_front(spin);
    int kind = slot<marked ? inclusion : 0;
    if (kind==1) {
        body = ghost(body,p,ray,reach,h*(0.713+0.084*seed),0.60,extinction,seed,0.0,pixel);
        body = ghost(body,p,ray,reach,h*(0.547+0.066*seed),0.397,extinction,seed,1.0,pixel);
    }
    if (kind==2) body = spray(body,p,ray,reach,h,front,extinction,seed,pixel);
    if (wear>0.14 || kind==3)
        body = fissure(body,p,ray,reach,h,front,extinction,seed,wear,kind==3);
    return body;
}
