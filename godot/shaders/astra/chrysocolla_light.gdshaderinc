// A deposit lives between entry and first exit of the refracted chord.
// The rest of the specimen pays neither the texture nor the ray cost.
uniform int effect = 0;
uniform sampler2D inlay : repeat_enable, filter_linear_mipmap;
uniform mat3 lens;
uniform vec4 focus;
#include "res://shaders/astra/common/dendrite.gdshaderinc"

// The Keeper pulls two skeins through the stone. Their folds cross in
// projection but carry opposite depth. Refine the ray against each fold
// once so that a lateral view can see underneath a raised strand.
vec3 weave(vec3 input_light,vec3 p,vec3 d,float reach,float pixel,float time) {
    if (abs(d.z)<0.17) return input_light;
    float aperture = smoothstep(0.17,0.51,abs(d.z));
    vec3 silk = input_light;
    float front = 2.0;
    float haze = 0.0;
    for (int j=0;j<3;j++) {
        float s = float(j)-1.0;
        float lam = phase+2.35*s+0.58*sin(time*0.49+s);
        float t = -p.z/d.z;
        float x = p.x+d.x*t;
        float z = 0.245*cos(3.1*x+lam)+0.056*s;
        t = (z-p.z)/d.z;
        // Use the fold's tangent for the second intersection. A bare
        // projection onto z becomes unstable at a steep angle.
        float a = 3.1*(p.x+d.x*t)+lam;
        float slope = d.z+0.7595*d.x*sin(a);
        float offset = 0.245*cos(a)+0.056*s-p.z-d.z*t;
        t += clamp(offset*slope/(slope*slope+0.017),-0.45,0.45);
        if (t<=0.0 || t>=reach) continue;
        vec3 q = p+d*t;
        float wave = 3.1*q.x+lam;
        float b = 0.056+0.129*(0.5+0.5*cos(1.7*wave+1.2));
        float bend = 0.34*sin(wave)+0.16*q.x-0.052*sin(wave*2.35)+0.096*s;
        float y = (q.y-bend)/b;
        float residual = abs(q.z-0.245*cos(wave)-0.056*s);
        float envelope = aperture*(1.0-smoothstep(0.052,0.17,residual));
        envelope *= (1.0-smoothstep(0.80,1.32,abs(y)))*smoothstep(0.0,0.14,min(t,reach-t));
        envelope *= 1.0-smoothstep(0.64,1.38,length(q.xy));
        if (envelope<0.003) continue;
        // A glint runs along one filament, turns, and returns along its
        // neighbour. No screen-facing sprite or emissive corona.
        float threads = y*12.7+0.59*sin(8.0*q.x+s)+3.6*s;
        float hair = 0.5+0.5*cos(threads);
        float footprint = (pixel/b)*(1.0+0.49*abs(d.x/d.z));
        hair = mix(hair*hair,0.38,smoothstep(0.11,0.32,footprint));
        float shuttle = clamp(0.5+0.5*sin(6.7*q.x-2.7*time*s+0.78*y+phase+3.0*s),0.0,1.0);
        float fold = 0.38+0.64*max(0.0,cos(wave+1.17));
        float highlight = pow(shuttle,6.0)+0.45*pow(abs(sin(1.7*wave)),7.0);
        float edge = smoothstep(0.67,1.06,abs(y));
        vec3 thread = mix(vec3(0.069,0.019,0.006),vec3(0.86,0.32,0.044),fold);
        if (j==1) thread = mix(vec3(0.007,0.046,0.079),vec3(0.16,0.67,0.61),fold);
        thread *= 0.13+1.22*hair+0.43*edge;
        thread += vec3(1.0,0.84,0.45)*highlight*(0.034+2.11*hair+0.21*edge);
        thread *= exp2(-t*vec3(0.84,0.23,0.28));
        float alpha = min(1.0,envelope*(0.51+0.68*hair+0.32*edge));
        if (t<front) {
            silk = mix(silk,thread,alpha);
            front = t;
            haze = alpha;
        } else {
            silk += thread*alpha*(1.0-haze)*0.39;
        }
    }
    return silk;
}

vec2 stars(vec2 uv) {
    vec3 p = fract(vec3(uv.xyx)*vec3(0.1031,0.1030,0.0973));
    p += dot(p,p.yzx+33.33);
    return fract((p.xx+p.yz)*p.zy);
}

// A pocket looks out on a night sky below the ground. Its lights rise
// against gravity. The horizon stays level when the host turns. Each
// cloud deck has its own depth, speed and refracted position.
vec3 night(vec3 light,vec3 p,vec3 d,float reach,float pixel,float time) {
    if (abs(d.z)<0.12) return light;
    mat3 turn = frame*lens;
    vec3 axial = transpose(turn)*vec3(0.0,0.0,-1.0);
    vec2 ray = mix(0.65*axial.xy,d.xy,0.04)/max(0.58,abs(axial.z));
    vec3 glow = vec3(0.0);
    float cover = 0.0;
    for (int i=0;i<3;i++) {
        float k = float(i);
        float t = (0.32*(k-1.0)-p.z)/d.z;
        if (t<=0.0 || t>=reach) continue;
        vec3 q = p+d*t;
        vec3 sky = turn*q;
        float fade = (1.0-smoothstep(0.61,1.29,length(q.xy)))*smoothstep(0.015,0.16,min(t,reach-t));
        vec2 uv = vec2(sky.x,sky.y-0.11*k+0.18);
        float sill = uv.y+0.138*sin(4.0*uv.x+phase+0.35*time+k);
        float strand = textureLod(ore,vec2(uv.x*0.79+0.03*time,uv.y*0.079+k*0.38)+phase,1.0).g;
        float curtain = smoothstep(-0.54,0.08,sill+strand*0.32)*exp2(-abs(sill-0.06)*5.5);
        vec3 aurora = mix(vec3(0.007,0.025,0.23),vec3(0.068,0.69,0.51),strand*strand);
        glow += aurora*(0.24+1.38*strand)*curtain*fade;
        // Keep the horizon level, but anchor the lights in the pocket's
        // own frame. Only a ray that crossed this cloud inside the stone
        // can see the virtual sky behind it. Use the smooth lens axis for
        // the long path so surface scratches don't split distant lights.
        float distance_back = 0.53+0.69*k;
        vec2 axis_hit = p.xy + axial.xy*(p.z-0.32*(k-1.0))/max(abs(axial.z),0.38)*sign(-axial.z);
        vec2 far_uv = mix(axis_hit,q.xy,0.24) + distance_back*ray;
        far_uv.y -= time*(0.041-0.011*k);
        float freq = 7.3+1.6*k;
        vec2 cell = (far_uv+0.27*k)*freq;
        vec2 dice = stars(floor(cell)+phase+13.0*k);
        vec2 delta = fract(cell)-0.21-0.58*dice;
        float r2 = dot(delta,delta);
        // Keep subpixel stars faint as the view shrinks. Do not inflate
        // all of them to the same white disk at card resolution.
        float radius = 0.013+0.019*dice.y*dice.y;
        float blur = min(0.13,pixel*freq*0.30);
        float variance = radius*radius+blur*blur;
        float point = exp2(-r2/variance)*radius*radius/variance;
        float halo = 0.006*exp2(-r2/(variance*6.0));
        float twinkle = 0.77+0.23*sin(1.7*time+31.0*dice.x);
        float mist = exp2(-0.77*t-0.31*k-2.4*curtain*strand);
        vec3 hue = mix(vec3(0.27,0.69,1.0),vec3(1.0,0.79,0.43),dice.x*dice.y);
        glow += hue*(point+halo)*twinkle*mist*fade*11.1*smoothstep(0.18,0.73,dice.x);
        cover = max(cover,fade);
    }
    return mix(light,vec3(0.001,0.006,0.047)+0.053*light,cover*0.988)+glow;
}

vec3 inclusion(vec3 body,vec3 p,vec3 d,float t,float pixel,float time) {
    vec3 q = transpose(lens)*(p-focus.xyz)/focus.w;
    vec3 dir = transpose(lens)*d;
    float reach = t/focus.w;
    float px = pixel/focus.w;
    if (effect==2) {
        q = q*1.35+vec3(0.0,1.59,0.0);
        vec4 branch = dendrite(q,dir,reach*1.35,vec3(1,0,0),3.0,px*1.73);
        // The silica between the eye and the feather keeps its own
        // scattering. Deep twigs lose contrast before the near ones.
        float distance_in = min(t,abs(q.z*focus.w)*0.74/max(0.001,abs(dir.z)));
        float transmittance = 0.96*exp2(-1.48*distance_in);
        return mix(body,branch.rgb,branch.a*transmittance);
    }
    if (effect==3) return weave(body,q,dir,reach,px,time);
    if (effect==4) return night(body,q,dir,reach,px,time);
    return body;
}

// Follow the view through the aperture, in the same two projections as
// the dry cracks. An oblique view hides the copper behind the nearer lip.
vec4 channel(vec2 uv,vec2 shift,float lod) {
    vec4 entry = textureLod(inlay,uv,lod);
    if (entry.a<0.015) return entry;
    vec4 mid = textureLod(inlay,uv+shift*entry.a*0.55,lod);
    vec4 hit = textureLod(inlay,uv+shift*min(entry.a,mid.a),lod);
    return mix(entry,hit,smoothstep(0.0,0.16,entry.a));
}

vec3 reflux(vec3 p,vec4 stain,vec4 small,float time,vec3 v,vec2 uv,vec2 other,
        float pick,float pixel,inout vec3 n,inout vec3 body,out float metal) {
    vec3 inward = transpose(frame)*(n-v/max(0.34,dot(n,v)))*0.009;
    vec2 shift = inward.xy+vec2(-0.68,0.47)*inward.z;
    vec2 alt = inward.xy+vec2(1.03,-0.70)*inward.z;
    float lod = clamp(log2(max(pixel*418.0,1.0)),0.0,4.0);
    vec4 vein = vec4(0.5,0.5,0.0,0.0);
    if (pick<1.0) vein = channel(uv,shift*0.57,lod);
    if (pick>0.0) vein = mix(vein,channel(other,alt*0.63,lod),pick);
    float depth = vein.a;
    metal = smoothstep(0.31,0.87,vein.b);
    vec2 slope = 2.0*vein.rg-1.0;
    vec3 bevel = frame*vec3(slope,dot(slope,mix(vec2(-0.68,0.47),vec2(1.03,-0.70),pick)));
    n = normalize(n+(bevel-n*dot(n,bevel))*(1.71*metal-0.44*depth));
    vec3 cu = mix(vec3(0.34,0.071,0.025),vec3(0.95,0.42,0.19),1.0-depth);
    vec3 r = reflect(-v,n);
    float sky = smoothstep(-0.41,0.63,r.y-0.26*r.x);
    cu *= 0.21+0.79*sky;
    body = mix(body*(1.0-0.94*depth),cu,metal);
    // Keep the travelling light narrow enough to see the reflected
    // room on the sides and in the pauses between crests.
    float offset = dot(frame*p,vec3(-0.38,1.0,0.12))+0.148*stain.r+0.052*small.g;
    float front = 0.5+0.5*cos(offset*9.15-1.88*time+phase);
    float leap = front*front*front;
    float heat_v = leap*leap*(0.12+0.98*stain.a)*(1.0-0.72*depth);
    vec3 reflected = bank_light(r)*vec3(0.94,0.49,0.25);
    return metal*(reflected*0.52+vec3(2.4,0.89,0.24)*heat_v);
}
