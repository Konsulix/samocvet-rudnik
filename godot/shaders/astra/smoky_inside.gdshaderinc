// Optical inclusions. Distances are measured from the refracted entry,
// clipped at the actual first exit, including any percussion plane.
uniform int inclusion;
uniform int marked;
uniform int marked_from = 0; // the first of them (on a skull: the crystal in plain view)
uniform int phantom_style; // Green, snow, silver, original nested tips
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"

vec4 green_dust(vec3 s, float rise, float buried, float ridge, float seed, float size, float lod) {
    float head = 1.0-smoothstep(0.02,0.18,buried);
    float summit = (1.0-smoothstep(0.016,0.16,ridge))*head;
    vec2 uv = vec2(s.x+0.59*s.z,s.y-0.48*s.z)/size;
    vec3 deposit = textureLod(veils,uv*0.41+seed,lod).rgb;
    vec3 moss = textureLod(veils,uv*1.46-seed,lod+0.90).rgb;
    float glint = textureLod(fields,uv*0.41,lod+0.64).b;
    float patches = 0.51*deposit.r+0.26*deposit.g+0.34*moss.g+0.23*glint;
    float hem = 1.0-smoothstep(0.0,0.13,abs(buried-0.18+0.049*deposit.g));
    float hanging = 1.0-smoothstep(0.75,1.74,rise+0.46*deposit.g);
    float dust = smoothstep(0.39,0.78,patches+0.14*head);
    float bright = smoothstep(0.35,0.89,patches+0.14*hem+0.11*head-0.055*rise);
    vec3 colour = mix(vec3(0.002,0.018,0.014),vec3(0.032,0.169,0.079),bright*bright);
    colour += vec3(0.29,0.46,0.125)*(0.26*glint+0.45*deposit.b+0.27*moss.b+0.20*summit);
    colour += vec3(0.063,0.108,0.061)*hem*bright;
    float worn = smoothstep(0.11,0.51,0.47*deposit.r+0.29*deposit.g+0.33*moss.g);
    float mask = clamp((0.25+0.60*head+0.37*hem+0.39*hanging)*dust+0.13*head,0.0,0.96);
    mask *= 0.19+0.81*worn;
    return vec4(colour,mask);
}

// Evaluate both intersections at the original growth front. Clip their
// opacity at the real exit instead of moving a sample to a fracture.
vec4 old_skin(vec3 q,float below,float r,float k,float seed,float lod) {
    vec3 u = section(q.xz);
    vec3 f = max(k*u,-k*u-0.084);
    float ridge = hi(f)-max(min(f.x,f.y),min(max(f.x,f.y),f.z));
    float gap = abs(below-hi(f));
    vec4 dust;
    if (phantom_style==0) {
        dust = green_dust(q,below/r,gap,ridge,seed,r,lod);
        dust.rgb *= vec3(1.13,1.34,1.16);
    } else {
        vec2 uv = (q.xy+q.z*vec2(0.71,-0.46))/r;
        vec3 grain = textureLod(veils,uv*0.89,lod).rgb;
        vec3 tint = phantom_style==1 ? vec3(1.0,0.98,0.91) : vec3(0.62,0.81,1.0);
        dust = phantom_layer(below,gap,ridge,grain,tint,r);
    }
    dust.a *= 1.0-smoothstep(1.60,2.0,below/r);
    return dust;
}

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
    if (phantom_style!=3) {
        vec2 t = vec2(max(start,near_cap),min(stop,lo(fars)));
        if (min(reach,t.y)<=max(0.0,t.x)) return body;
        vec3 front = p+ray*t.x;
        vec3 rear = p+ray*t.y;
        float lod = clamp(log2(pixel*194.0),0.4,4.6);
        vec4 a1 = old_skin(front,apex-front.y,r,k,seed,lod);
        vec4 b1 = old_skin(rear,apex-rear.y,r,k,seed,lod);
        vec2 visible = smoothstep(vec2(0.0),vec2(0.045),min(t,reach-t));
        a1.a *= visible.x;
        b1.a *= visible.y;
        a1.rgb *= exp(-0.52*extinction*max(0.0,t.x));
        b1.rgb *= exp(-0.52*extinction*max(0.0,t.y));
        vec4 layer = phantom_pair(a1,b1,t.y-t.x);
        return mix(body,layer.rgb+0.14*body,layer.a);
    }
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
    float scatter = (0.035+0.275*lid+0.49*crest+0.25*side)*cut*(0.61+1.23*dust.g);
    scatter *= mix(0.52,1.08,smoothstep(0.21,0.64,dust.r));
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
    float hand = seed<0.5 ? 1.0 : -1.0;
    // The same hair mineral occurs as a compact spray, a comb of almost
    // parallel filaments or two diffuse, interleaved trains of needles.
    float comb = smoothstep(0.09,0.86,fract(6.213*seed+0.342));
    float low = 0.203+0.107*fract(7.391*seed);
    float incline = fract(2.917*seed)-0.5;
    float foot = mix(0.27,-0.13,comb);
    for (int i=0;i<16;i++) {
        float j = float(i);
        float a = fract(j*0.618034+seed*3.1);
        float b = fract(j*0.414214-seed);
        float c = fract(j*0.732051+3.74*seed);
        float group = step(8.67+2.7*comb,j);
        float off = mix(foot+comb*(0.098*j-0.478),-0.73+0.34*a,group);
        float root_y = low+0.139*(b-0.21)+group*(0.031+0.273*c);
        vec3 root = front*(0.06+0.52*(a-0.35))+right*hand*(off+0.205*(c-0.5))
                  +vec3(0,root_y*h,0);
        float spread = hand*mix(0.181*j-0.994+0.26*c+0.32*incline,0.39+0.44*b,group);
        float end_y = mix(0.536+0.359*a,0.368+0.284*b+0.27*incline,group);
        vec3 end = right*spread+front*(1.015*b-0.61)+vec3(0,end_y*h,0);
        vec3 v = end-root;
        vec3 u = root-p;
        float ds = dot(v,d);
        float denom = max(0.00001,dot(v,v)-ds*ds);
        float f = clamp((dot(u,d)*ds-dot(v,u))/denom,0.0,1.0);
        vec3 w = u+f*v;
        float t = clamp(dot(w,d),0.0,reach);
        float radius = (0.0039+0.0098*b)*(1.12-0.57*f);
        float dist = length(w-t*d);
        float width = max(radius,0.54*pixel);
        float core = 1.0-smoothstep(0.24*width,1.63*width,dist);
        float halo = 1.0-smoothstep(0.33*width,0.058+width,dist);
        float angle = dot(frame*normalize(v),normalize(vec3(0.61,0.28,0.739)));
        float gleam = 0.17+0.59*b+0.76*pow(1.0-abs(angle),6.0);
        float glint = 1.0-smoothstep(0.04,0.21,abs(f-a+angle*0.47));
        float taper = (1.0-smoothstep(0.78,1.02,f))*min(1.0,2.1*radius/width);
        vec3 amber = mix(vec3(0.432,0.179,0.039),vec3(1.0,0.664,0.207),a);
        vec3 transmittance = exp(-extinction*t);
        sun += amber*(0.049*halo+(1.36+1.57*glint)*core)*gleam*taper*transmittance;
        shadow = max(shadow,core*taper*(0.22+0.76*transmittance.r));
    }
    return body*(1.0-0.82*shadow)+sun/(1.0+0.23*sun);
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
        float film = 0.37*uv.x+0.63*uv.y+0.84*cracks.r+0.184*grain.r+1.6*abs(rate)+seed;
        vec3 spectrum = 0.5+0.5*cos(6.283185*film*vec3(0.874,1.096,1.327)+vec3(0.0,2.31,4.12));
        spectrum *= spectrum*vec3(0.98,1.02,1.19);
        float plumelet = smoothstep(0.18,0.66,cracks.g+0.78*grain.g+0.32*grain.r);
        float shine = 0.56+0.44*abs((frame*reflect(d,plane)).y);
        float edge = smoothstep(0.18,0.55,0.47*cracks.r+0.31*grain.r+0.73*grain.g);
        float lace = (0.19+0.84*plumelet+0.49*rind)*(0.59+0.45*edge);
        vec3 flare = (spectrum+vec3(0.033,0.054,0.067))*(0.32+0.58*plume+0.31*rind)*shine*lace;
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
    int kind = slot>=marked_from && slot<marked_from+marked ? inclusion : 0;
    if (kind==1) {
        body = ghost(body,p,ray,reach,h*(0.713+0.084*seed),0.60,extinction,seed,0.0,pixel);
        if (phantom_style==0 || phantom_style==3)
            body = ghost(body,p,ray,reach,h*(0.547+0.066*seed),0.397,extinction,seed,1.0,pixel);
    }
    if (kind==2) body = spray(body,p,ray,reach,h,front,extinction,seed,pixel);
    if (wear>0.14 || kind==3)
        body = fissure(body,p,ray,reach,h,front,extinction,seed,wear,kind==3);
    if (slot==0 && dendrite_form.x>0.0) {
        vec4 tree = dendrite(p,ray,reach,vec3(front.z,0,-front.x),h,pixel);
        body = mix(body,tree.rgb*exp(-0.31*extinction*reach),tree.a);
    }
    return body;
}
