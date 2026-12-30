shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/astra/celestine_tablet.gdshaderinc"

uniform float phase;

// Each curtain follows the long axis. Its foot is a quadratic spline in
// the cross-section, with a different height at every grain of the seam.
// The ray can meet both sides of a fold through a single facet.
void streamers(inout vec4 veil, inout float mass, vec3 a, vec3 b, vec3 d, float dist, float px, float lod,
               vec2 start, vec2 speed, vec2 bend, float part, float u, float hand) {
    if (u<0.0 || u>=1.0) return;
    vec2 foot = start+u*(speed+u*bend);
    float reach = dot(foot-a.xz,b.xz)/dot(b.xz,b.xz);
    if (reach<=0.0 || reach>=dist) return;
    vec3 q = a+reach*b;
    float seam = part+u;
    float seed = phase+crystal_grain.r;
    float time = clock_at(TIME);
    float sweep = sin(0.86*time+1.91*seam+seed*3.1);
    float along = seam+0.12*foot.x+0.19*sweep;
    vec4 mist = textureLod(cloud,vec2(along*0.25,0.17*q.y)+seed,lod+0.52);
    float low = 0.039-0.43*foot.y+0.21*foot.x+
                0.11*sin(4.4*foot.x-0.56*seam+seed*3.1)+0.033*(mist.a-0.5);
    float y = q.y-low-0.084*sweep-0.047*sin(1.48*time-0.87*seam);
    if (y < -0.11 || y>1.17) return;
    vec2 tangent = normalize(speed+2.0*bend*u);
    vec3 n = normalize(vec3(-tangent.y*hand,-tangent.y*(0.13+0.27*crystal_grain.r)/cell.w,tangent.x/habit.y));
    float facing = abs(dot(n,d));
    float aa = clamp(0.5*px,0.001,0.041);
    float tex_lod = lod+0.59-log2(max(facing,0.19));
    vec4 silk = textureLod(cloud,vec2(along*0.59+0.009*y,0.034*y+0.047*sin(0.82*time))-seed,tex_lod);
    vec4 rime = textureLod(cloud,foot*0.72+vec2(y*0.22,phase),lod+0.41);
    float strand = 0.13+1.02*silk.r+silk.b*0.61+1.01*silk.g;
    float height = 0.18+0.41*mist.r+0.21*mist.a+0.14*strand;
    float tip = smoothstep(0.0,height,y);
    float body = smoothstep(-0.009-aa,0.021+aa,y)*(1.0-tip);
    float hem = 1.0-smoothstep(0.0,0.026+aa,abs(y));
    float fringe = 1.0-smoothstep(0.0,0.043+aa,abs(y+0.025));
    float density = (body*(0.14+0.77*strand)*exp2(-2.5*y)+hem*0.71+fringe*0.34);
    density *= (0.11+mist.a+0.67*mist.r)*(0.57+0.51*silk.r);
    density *= smoothstep(0.0,0.13,min(reach,dist-reach));
    density *= smoothstep(0.0,0.39,min(seam,3.0-seam));
    density *= 1.0-smoothstep(0.58,0.82,abs(q.y));
    density *= 0.82/(0.26+facing);
    vec3 glint = frame*reflect(d,n);
    float silver = 0.47+0.25*glint.y+0.24*glint.x;
    vec3 mint = mix(vec3(0.054,0.49,0.49),vec3(0.37,1.71,0.62),mist.r);
    vec3 iris = mix(vec3(0.21,0.19,0.73),vec3(1.07,0.31,0.66),rime.a);
    float fire = 0.5+0.5*cos(1.09*time-3.1*seam+4.0*tip);
    mint = mix(mint,vec3(0.08,0.77,1.56),fire*0.75);
    vec3 colour = mix(mint,iris,smoothstep(0.12,0.74,tip+0.28*mist.a+0.19*sweep));
    colour = mix(colour,vec3(1.34,0.46,0.37),fringe*(1.0-hem));
    colour += PEARL*(hem*0.61+0.27*rime.b)*(silver+0.71*silk.b);
    colour += bank_light(glint)*rime.b*0.29;
    colour *= (0.092+0.65*strand)*exp2(-colour_loss*reach*0.66);
    float weight = density*exp2(-2.2*reach);
    veil += vec4(colour,1.0)*weight;
    mass += density;
}

vec3 inclusion(vec3 p, vec3 d, float dist, float px, float lod, float id, vec3 core) {
    if (id>0.5) return core;
    // The undissolved blue left around the curtain makes the cavity
    // deep, particularly in the almost colourless variety.
    core *= exp2(-vec3(1.12,0.81,0.39)*dist);
    float hand = phase<0.5 ? -1.0 : 1.0;
    vec3 scale = vec3(hand,1.0/cell.w,1.0/habit.y);
    vec3 a = p*scale;
    vec3 b = d*scale;
    float tilt = 0.13+0.27*crystal_grain.r;
    a.x += tilt*a.y;
    b.x += tilt*b.y;
    if (dot(b.xz,b.xz)<0.00001) return core;
    vec2 side = vec2(-b.z,b.x);
    vec2 left = vec2(-0.99,-0.73);
    vec2 far_fold = vec2(1.02+0.27*phase,-0.52+0.21*crystal_grain.r);
    vec2 near_fold = vec2(-1.22+0.27*crystal_grain.r,0.24+0.26*phase);
    vec2 right = vec2(0.99,0.72);
    float drift = clock_at(TIME)*0.71+6.283185*phase;
    far_fold.y += 0.071*sin(drift);
    near_fold.y -= 0.092*cos(drift+0.84);
    vec2 middle = vec2(0.39*(phase-0.5),-0.12+0.21*crystal_grain.r)
            +vec2(0.36*sin(drift),0.17*cos(1.11*drift));
    vec2 join_far = (far_fold+middle)*0.5;
    vec2 join_near = (middle+near_fold)*0.5;
    vec4 veil = vec4(0.0);
    float mass = 0.0;
    for (int j=0;j<3;j++) {
        vec2 start = j==0 ? left : (j==1 ? join_far : join_near);
        vec2 pole = j==0 ? far_fold : (j==1 ? middle : near_fold);
        vec2 end = j==0 ? join_far : (j==1 ? join_near : right);
        vec2 speed = 2.0*(pole-start);
        vec2 bend = start+end-2.0*pole;
        float c = dot(start-a.xz,side);
        float k = dot(speed,side)*0.5;
        float m = dot(bend,side);
        float disc = k*k-m*c;
        if (disc<0.0) continue;
        // Paired roots avoid cancellation when the ray almost follows
        // the parabola's axis. In the linear limit only c/root survives.
        float root = -k-(k<0.0 ? -1.0 : 1.0)*sqrt(disc);
        if (abs(root)>0.000001)
            streamers(veil,mass,a,b,d,dist,px,lod,start,speed,bend,float(j),c/root,hand);
        if (abs(m)>0.000001)
            streamers(veil,mass,a,b,d,dist,px,lod,start,speed,bend,float(j),root/m,hand);
    }
    return mix(core,veil.rgb/max(veil.a,0.0001),1.0-exp2(-1.96*mass));
}

#include "res://shaders/astra/celestine_light.gdshaderinc"
