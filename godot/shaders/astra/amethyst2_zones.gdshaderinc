// Earlier generations, sampled only along a refracted path. The apex
// coordinate includes a sector term so a growth boundary turns a corner
// when it crosses a prism edge, even if the viewer stays still.
vec2 particles(vec3 q, float seed) {
    vec2 uv = vec2(q.x-0.64*q.z,q.y+0.38*q.z);
    return texture(fields,uv*0.41+vec2(seed,0.64*seed)).ba;
}

float level_at(vec3 p, float h) {
    float x = p.y/abs(h);
    return h>0.0 ? x : abs(2.0*x-1.0);
}

float zone_density(vec3 q,float h,float delay,float cloud,float seed) {
    vec3 tr = triplet(q);
    float side = max(high(tr),high(-tr)-delay/K);
    float level = level_at(q,h);
    float stair = level+side*(K/abs(h))*(h<0.0 ? 1.37 : 0.82);
    float sector = high(tr)-high(-tr);
    float edge = 0.46+seed*0.22+0.091*(cloud-0.5);
    float burst = smoothstep(edge-0.047,edge,stair)-0.82*smoothstep(edge+0.09,edge+0.12,stair);
    float violet = smoothstep(0.113+0.10*seed,0.86,level+0.15*side+0.19*(cloud-0.5));
    float layer = 0.19*smoothstep(0.46,0.92,sin(49.0*stair+seed*23.1+cloud)*0.5+0.5);
    return max(0.11,0.095+1.59*violet+0.49*burst+0.65*sector+0.31*(cloud-0.5)+layer);
}

// Residual denser snow follows the shoulder of an earlier crystal.
// The two intersections merge gradually, including just beyond tangency.
float shoulder(vec3 p,vec3 d,float reach,float h,float delay,float f,float seed) {
    if (h<0.0) p.y -= abs(h)*0.5*(1.0-f);
    float width = AP*(f-0.058);
    float a = max(0.0,-travel(p,-d,h*f,delay*f,width));
    float b = min(reach,travel(p,d,h*f,delay*f,width));
    vec3 q = p+clamp(a,0.0,reach)*d;
    vec3 tr = triplet(q);
    float gap = abs(h)*f-q.y-max(K*high(tr),-K*low(tr)-delay*f);
    float coat = 1.0-smoothstep(0.012,0.19,abs(gap));
    float rim = 1.0-smoothstep(0.0,0.19,width-high(abs(tr)));
    float grain = particles(q*1.41,seed).x;
    return smoothstep(-0.09,0.16,b-a)*coat*(0.25+0.69*rim)*(0.55+0.85*grain);
}

// A pair of cloudy growth fronts. Integrate both along the same chord.
// Diffuse light bends less coherently at facet boundaries than the image
// behind the glass. Clip its mean direction to the hull and the bed.
vec4 snow_ghost(vec3 p,vec3 d,vec3 eye,float h,float delay,int id,
                vec3 extinction,float seed,float size) {
    vec3 ray = normalize(mix(d,-eye,0.54));
    float reach = escape(p,ray,h,delay,id).w;
    reach = min(reach,ground(site,size*spin_by(spin,ray),reach));
    vec2 fraction = vec2(0.556+seed*0.116,0.79+seed*0.034);
    vec2 tips = abs(h)*(h<0.0 ? 0.5+0.5*fraction : fraction);
    vec2 width = AP*(fraction-0.058);
    float step_len = min(3.2,reach)/10.0;
    vec3 start = p-vec3(0.105*(seed-0.5),0,0.073*(0.6-seed));
    vec3 light = vec3(0.0);
    float depth = 0.0;
    for (int i=0; i<10; i++) {
        float t = (float(i)+0.5)*step_len;
        vec3 q = start+ray*t;
        vec3 tr = triplet(q);
        vec2 dust = particles(q*1.14,seed);
        vec2 roof = max(vec2(high(tr)*K),high(-tr)*K-delay*fraction);
        vec2 gap = tips-q.y-roof+0.086*(dust.x-0.5);
        vec2 side = width-high(abs(tr));
        vec2 veil = smoothstep(vec2(-0.09),vec2(0.14),side);
        // Finer particles settle below the peaks, with a denser shoulder.
        vec2 fall = gap/(0.125+0.135*dust.x+0.10*step_len);
        vec2 mass = veil*exp2(-2.2*fall*fall)*(1.36-0.74*veil);
        float weight = dot(mass,vec2(1.0,0.79))*step_len*(2.1+3.4*dust.x+2.7*dust.y);
        depth += weight;
        light += weight*exp2(-extinction*(0.08+t)*0.46)*(0.57+0.40*dust.x);
    }
    float coat = shoulder(start,ray,reach,h,delay,fraction.x,seed)
               + 0.81*shoulder(start,ray,reach,h,delay,fraction.y,seed);
    light += coat*exp2(-extinction*0.19);
    depth += coat;
    return vec4(vec3(0.87,0.958,1.08)*light/max(0.0001,depth),1.0-exp2(-depth));
}

// Rock crystal, astra-quartz 373302ed. Same two atlases, local height
// in radii and per-point age for the lateral drift of the fissures.
// Iron-rich fissures and thin, more oxidised veils. The atlas stores only
// the branching deposit. A wider footprint gives a halo of fine sediment.
vec4 plume_sheet(vec3 p, vec3 d, float reach, vec3 u, vec3 origin, vec2 scale,
                 float id, float lod, float wash, out float depth) {
    vec3 n = cross(u,vec3(0,1,0));
    float den = dot(d,n);
    depth = reach;
    if (abs(den)<=0.05) return vec4(0);
    float t = dot(origin-p,n)/den;
    if (t<=0.0 || t>=reach) return vec4(0);
    float mask = smoothstep(0.0,0.052,min(t,reach-t))*smoothstep(0.05,0.38,abs(den));
    vec3 x = p+d*t-origin;
    vec2 h = vec2(dot(x,u),x.y)/scale+vec2(0.5,0);
    h.x += (0.50-plume_slant)*0.32*h.y;
    if (any(lessThanEqual(h,vec2(0.0))) || any(greaterThanEqual(h,vec2(1.0)))) return vec4(0);
    vec2 tile = vec2(mod(id,2.0),floor(0.5*id));
    vec3 rust = textureLod(layers,h*vec2(0.89,0.73)+tile*0.207,lod).rgb;
    // Wisps sweep out from the main spine. Tear the edges into fine bands.
    h.x += wash*(0.095*(rust.r-0.5)+0.085*sin(6.7*h.y+id));
    float fade = min(min(h.x,1.0-h.x),min(h.y,1.0-h.y));
    mask *= smoothstep(0.012,0.093,fade);
    vec2 uv = (clamp(h,vec2(0.039),vec2(0.961))+tile)*0.5;
    float iron = textureLod(plume_growth,uv,lod+0.68).a;
    float stain = textureLod(plume_growth,uv,clamp(lod+3.1,4.2,6.0)).a;
    float lace = textureLod(plume_growth,h*vec2(0.63,0.29)+rust.r*0.021+id*0.39,lod).b;
    float branch = smoothstep(0.036,0.62,iron);
    float veil = smoothstep(0.017,0.32,stain)*clamp(0.09+1.86*lace+0.39*rust.b,0.0,1.0);
    float dust = mix(0.32,0.91,wash)*veil;
    mask *= min(0.98,branch*(0.96-0.43*wash)+dust);
    float edge = max(0.0,iron-stain)*(1.0-branch);
    float age = 0.53*h.y+0.32*rust.g+0.28*rust.r-0.31*iron+0.23*wash;
    vec3 red = mix(vec3(0.067,0.002,0.001),vec3(0.55,0.064,0.009),smoothstep(0.06,0.52,age));
    float foil = smoothstep(0.49,0.89,age+0.26*lace+0.58*edge+0.13*rust.b);
    red = mix(red,vec3(1.23,0.57,0.072),foil);
    float light = 0.72+0.22*dot(frame*n,vec3(-0.49,0.56,0.48))+0.32*rust.g;
    depth = t;
    return vec4(red*mask*light*exp2(-0.52*t),mask);
}

// Order premultiplied layers along the ray. Crossing branches can hide
// more distant ones while open patches still show the veils behind them.
void order_oxide(inout vec4 a, inout float ta, inout vec4 b, inout float tb) {
    if (ta>tb) {
        vec4 c = a;
        a = b;
        b = c;
        float t = ta;
        ta = tb;
        tb = t;
    }
}

vec4 fire_plume(vec3 p, vec3 d, float reach, vec3 u, float seed, float lod) {
    vec3 w = cross(u,vec3(0,1,0));
    vec3 root = vec3(0,abs(local.w)*(0.20+0.083*seed),0);
    float tile = min(3.0,floor(seed*4.0));
    vec3 stem = normalize(u+w*(seed-0.5)*0.78);
    vec3 left = normalize(0.61*u+0.79*w);
    vec3 right = normalize(0.67*u-0.74*w);
    float ta, tb, tc, te, tf;
    vec4 a = plume_sheet(p,d,reach,stem,root,vec2(2.07,abs(local.w)*(0.69-0.092*seed)),tile,lod,0.0,ta);
    vec4 b = plume_sheet(p,d,reach,left,root-u*0.36-w*0.14,vec2(1.39,abs(local.w)*0.48),mod(tile+1.0,4.0),lod,0.25,tb);
    vec4 c = plume_sheet(p,d,reach,right,root+u*0.34+w*0.22,vec2(1.47,abs(local.w)*0.55),mod(tile+3.0,4.0),lod,0.51,tc);
    vec3 upper = root+vec3(0,0.12*abs(local.w),0);
    vec4 e = plume_sheet(p,d,reach,normalize(u-0.23*w),upper-u*0.26+w*0.43,
                         vec2(1.62,abs(local.w)*0.49),mod(tile+2.0,4.0),lod,1.0,te);
    vec4 f = plume_sheet(p,d,reach,normalize(u+0.41*w),root+u*0.21-w*0.44,
                         vec2(1.71,abs(local.w)*0.61),mod(tile+1.0,4.0),lod,0.83,tf);
    order_oxide(a,ta,b,tb);
    order_oxide(e,te,f,tf);
    order_oxide(c,tc,f,tf);
    order_oxide(c,tc,e,te);
    order_oxide(a,ta,e,te);
    order_oxide(a,ta,c,tc);
    order_oxide(b,tb,f,tf);
    order_oxide(b,tb,e,te);
    order_oxide(b,tb,c,tc);
    vec4 out_col = a+(1.0-a.a)*(b+(1.0-b.a)*(c+(1.0-c.a)*(e+(1.0-e.a)*f)));
    return vec4(out_col.rgb/max(0.0001,out_col.a),out_col.a);
}

// A little veiled fissure crossing a growth face. The same fracture
// appears at different heights through two neighbouring prism facets.
vec3 fissure(vec3 p,vec3 d,float reach,float h,vec3 extinction,float seed,float wear) {
    vec3 n = normalize(vec3(0.64-1.23*seed,0.68,0.65));
    float speed = dot(n,d);
    float t = (dot(vec3(0,h*(0.27+0.29*seed),0)-p,n))/(abs(speed)>0.00001 ? speed : 0.00001);
    float inside = smoothstep(0.0,0.064,min(t,reach-t))*smoothstep(0.071,0.26,abs(speed));
    vec3 q = p+clamp(t,0.0,reach)*d;
    vec2 uv = vec2(q.x-0.412*q.y,q.z+0.63*q.x);
    vec4 sheet = texture(fields,uv*vec2(0.56,0.39)+seed);
    float frost = smoothstep(0.26,0.86,sheet.b+0.42*sheet.a+0.25*wear);
    float bands = smoothstep(0.078,0.38,abs(sheet.r-0.5)+0.4*abs(sheet.g-0.5));
    float patch = 1.0-smoothstep(0.16,0.91,abs(q.x-0.21+0.36*seed)+0.13*sheet.g);
    float dust = 0.069+0.39*sheet.a+0.115*bands;
    return exp2(-extinction*(0.11+max(0.0,t)))*inside*patch*frost*dust*(0.12+wear);
}

// Fraction of the path in the citrine sector. Diffusion softens the front
// without asking for a second transparent surface or a full ray march.
float citrine(vec3 p,vec3 d,float reach,float height,float seed) {
    vec3 n = normalize(vec3(0.75-1.42*seed,1.0,0.27+0.52*seed));
    float a = dot(p-vec3(0,height,0),n);
    float b = a+dot(d,n)*reach;
    float depth = -min(a,b);
    return smoothstep(-0.068,abs(a-b)+0.068,depth);
}
