shader_type spatial;
// Resolve the glass in one opaque pass. No screen copy, transparency sort
// or feedback between crystals. Positions below are in crystal coordinates.
render_mode unshaded, cull_back;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform sampler2D fibres : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform sampler2D branches : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform int inclusion;
uniform vec4 sheet;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[8];
uniform vec4 spins[8];
uniform vec4 habit[8];
uniform vec4 chips[48];
uniform int count;
uniform float phase;
uniform vec3 extinction;
uniform float anomaly = -1.0;
uniform vec2 branch_axis;
uniform bool chlorite;
uniform bool limonite;
uniform float flank;
uniform vec3 pocket;
uniform vec3 axes;

varying vec3 site;
varying vec4 crystal;
varying flat vec4 spin;
varying flat mat3 frame;
varying flat vec3 buoyancy;

vec3 turn(vec4 q,vec3 p) {
    return p + 2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*turn(CUSTOM1,vec3(1,0,0))),
                 normalize(m*turn(CUSTOM1,vec3(0,1,0))),
                 normalize(m*turn(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    crystal = CUSTOM0;
    spin = CUSTOM1;
    buoyancy = normalize(vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y));
}

float low(vec3 a) { return min(a.x,min(a.y,a.z)); }
float high(vec3 a) { return max(a.x,max(a.y,a.z)); }
float sum3(vec3 a) { return dot(a,vec3(1.0)); }
float square(float x) { return x*x; }

// Each component clips a pair of opposed faces. Two triplets cover {110},
// four more cover {211}. At either end of the habit one family disappears.
vec3 ends(vec3 p,vec3 d,float k) {
    return (k-p*sign(d))/max(abs(d),vec3(0.00001));
}

float travel(vec3 p,vec3 d,float h) {
    vec3 reach = vec3(32.0);
    if (h>1.5001) {
        reach = min(ends(p+p.yzx,d+d.yzx,1.0),ends(p-p.yzx,d-d.yzx,1.0));
    }
    if (h<1.9999) {
        vec3 u = p.yzx+p.zxy;
        vec3 v = p.yzx-p.zxy;
        vec3 du = d.yzx+d.zxy;
        vec3 dv = d.yzx-d.zxy;
        reach = min(reach,min(ends(2.0*p+u,2.0*d+du,h),ends(2.0*p-u,2.0*d-du,h)));
        reach = min(reach,min(ends(2.0*p+v,2.0*d+dv,h),ends(2.0*p-v,2.0*d-dv,h)));
    }
    return low(reach);
}

vec3 face_normal(vec3 q,float h) {
    vec3 a = abs(q);
    vec3 n = (high(a)+sum3(a) > h-0.00005 && h < 1.9999)
        ? vec3(1.0)+step(vec3(high(a)),a)
        : vec3(1.0)-step(a,vec3(low(a)));
    return normalize(n*sign(q)+vec3(1e-7));
}

vec4 escape(vec3 p,vec3 d,float h,int index) {
    float depth = travel(p,d,h);
    vec3 n = face_normal(p+d*depth,h);
    if (index < 0) return vec4(n,max(0.0,depth));
    for (int j=0; j<6; ++j) {
        if (float(j)>=habit[index].w) break;
        vec4 crack = chips[index*6+j];
        float f = dot(d,crack.xyz);
        if (f>0.00001) {
            float t = (crack.w-dot(p,crack.xyz))/f;
            if (t<depth) {
                depth = t;
                n = crack.xyz;
            }
        }
    }
    return vec4(n,max(0.0,depth));
}

// The soft studio windows subtend a finite angle and distance. Their
// reflection moves across a face as the specimen or the camera turns.
float bank(vec3 r,vec3 n,vec3 x,vec2 size,float blur) {
    vec2 k = abs(vec2(dot(r,x),dot(r,cross(x,n))));
    vec2 f = 1.0-smoothstep(size,size+blur,k);
    return f.x*f.y*smoothstep(0.40,0.68,dot(r,n));
}

vec3 studio(vec3 r,float blur) {
    float key = bank(r,vec3(-0.68,0.62,0.39),vec3(0.497,0,0.867),vec2(0.082,0.39),blur);
    float rim = bank(r,vec3(0.92,0.30,-0.25),vec3(0.262,0,0.965),vec2(0.052,0.51),blur);
    float roof = bank(r,vec3(0.08,0.93,-0.36),vec3(0.98,0,0.216),vec2(0.53,0.053),blur);
    float sky = smoothstep(0.05,0.98,r.y)+0.48*smoothstep(0.68,0.98,-r.z);
    float horizon = 1.0-smoothstep(0.022,0.22+blur,abs(r.y+0.16*r.x+0.14));
    float card = bank(r,vec3(0.73,-0.22,0.647),vec3(0.663,0,-0.748),vec2(0.087,0.49),blur*1.72);
    return vec3(0.061,0.076,0.10)*(0.16+sky*2.7+1.12*horizon)
         + vec3(0.91,0.91,0.97)*card*0.49 + vec3(1.0,0.94,0.81)*key*4.0
         + vec3(0.71,0.85,1.0)*(3.1*rim+2.7*roof);
}

float ground(vec3 p,vec3 d,float limit) {
    vec3 a = strata*p;
    vec3 b = strata*d;
    if (b.y > -0.00001 || a.y < -0.25 || a.y+b.y*limit>0.17) return 16.0;
    vec2 uv = 0.5+a.xz/(2.52*shelf.xy);
    vec2 stride = b.xz/(2.52*shelf.xy);
    float fall = -b.y;
    float t = clamp((a.y+0.035)/fall,0.0,limit);
    float h = textureLod(bed_profile,uv+t*stride,0.0).r;
    float t1 = clamp((a.y+0.341176-0.6*h)/fall,0.0,limit);
    float next_h = textureLod(bed_profile,uv+mix(t,t1,0.77)*stride,0.0).r;
    if (next_h < 0.135) return 16.0;
    return max(0.0,(a.y+0.341176-0.6*mix(h,next_h,0.74))/fall);
}

vec3 substrate(vec3 point) {
    vec3 p = strata*point;
    vec2 uv = p.xz*vec2(0.53,0.62)+phase;
    vec3 bed = textureLod(stone,uv,1.3).rgb;
    float grain = textureLod(relief,uv*1.43,1.2).g;
    float fold = p.y+p.x*shelf.z-p.z*0.08+0.048*sin(5.2*p.x+2.6*p.z+phase)+0.021*(grain-0.5);
    float base = mix(0.12,0.53,smoothstep(-0.6,0.75,sin(fold*63.0)));
    return (vec3(0.009)+bed*mix(0.25,0.85,shelf.w)*base)*(0.15+1.23*grain);
}

// One triplet for the fracture planes. A receding plane may shorten
// the exit, a facing one may postpone the entry or hide the stone.
void fractures(int i,vec3 p,vec3 d,inout float a,inout float b,inout vec3 n) {
    vec4 x = chips[3*i];
    vec4 y = chips[3*i+1];
    vec4 z = chips[3*i+2];
    mat3 planes = mat3(x.xyz,y.xyz,z.xyz);
    vec3 speed = d*planes;
    vec3 dist = vec3(x.w,y.w,z.w)-p*planes;
    vec3 exit_side = step(vec3(0.0),speed);
    vec3 param = (2.0*exit_side-1.0)*dist/max(abs(speed),vec3(0.000001));
    a = max(a,high(mix(param,vec3(0.0),exit_side)));
    vec3 last = mix(vec3(b),param,exit_side);
    float stop = low(last);
    if (stop<b) {
        b = stop;
        n = stop==last.x ? x.xyz : (stop==last.y ? y.xyz : z.xyz);
    }
}

// Intersect a refracted ray in specimen space with the schist and other
// garnets. Reject by the enclosing sphere before clipping to the two habits.
vec4 beyond(vec3 origin,vec3 ray,int owner) {
    float first = ground(origin,ray,5.0);
    vec4 result = first<12.0 ? vec4(substrate(origin+first*ray),1.0) : vec4(0.0);
    for (int i=0; i<8; ++i) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 c = cores[i];
        vec3 offset = origin-c.xyz;
        vec3 closest = offset+clamp(-dot(offset,ray),0.0,first)*ray;
        if (dot(closest,closest)>c.w*c.w) continue;
        vec3 p = turn(spins[i],offset)/c.w;
        vec3 d = turn(spins[i],ray);
        float h = habit[i].x;
        float a = max(0.0,-travel(p,-d,h));
        float b = travel(p,d,h);
        if (a>=b || a*c.w>=first) continue;
        vec3 n = face_normal(p+b*d,h);
        if (habit[i].w>0.0) {
            fractures(2*i,p,d,a,b,n);
            if (habit[i].w>3.0) fractures(2*i+1,p,d,a,b,n);
            if (a>=b || a*c.w>=first) continue;
        }
        first = a*c.w;
        vec3 up = turn(spins[i],vec3(0,1,0));
        float back = max(0.0,0.38+0.49*dot(d,n)+0.20*dot(n,up));
        float density = 0.73+0.35*habit[i].y+0.21*habit[i].z;
        vec3 tint = exp2(-extinction*(0.42+0.86*c.w)*(b-a)*density);
        result = vec4(vec3(0.012,0.014,0.018) + tint*(0.09+0.28*back),1.0);
    }
    return result;
}

// The front and rear of an earlier growth stage are cut by the
// refracted ray. A displaced rhombic core gives neighbouring facets
// different depths of colour, even when both look into the same window.
vec2 inner_span(vec3 p,vec3 d,float r,float limit) {
    vec3 a = p+p.yzx;
    vec3 b = p-p.yzx;
    vec3 da = d+d.yzx;
    vec3 db = d-d.yzx;
    float enter = -low(min(ends(a,-da,r),ends(b,-db,r)));
    float leave = low(min(ends(a,da,r),ends(b,db,r)));
    return clamp(vec2(enter,leave),vec2(0.0),vec2(limit));
}

// A dark growth centre surrounded by an irregular luminous rind. Work
// entirely on the first refracted segment, clipped against rock and cuts.
vec3 eclipse(vec3 body,vec3 p,vec3 d,float reach,float scale,vec3 density,float shift,float seed) {
    vec3 x = p/scale-vec3(0.157*(seed-0.42),0.081*flank,0.019);
    float limit = reach/scale;
    float t = clamp(-dot(x,d),0.0,limit);
    vec3 near = x+d*t;
    vec2 span = inner_span(x,d,0.59,limit);
    vec3 facet = x+d*span.x;
    vec3 abs_q = abs(near);
    float r = mix(length(near),sum3(abs_q)-low(abs_q),0.49);
    // The closest points lie in a plane normal to d. Weight the three
    // projections to keep the inclusions round even in very skew views.
    vec3 w = d*d;
    vec3 map = near*0.78+seed;
    vec4 stone_map = texture(growth,map.yz)*w.x+texture(growth,map.zx)*w.y
                   + texture(growth,map.xy)*w.z;
    vec2 layer = facet.yz+vec2(0.56,-0.83)*facet.x;
    vec4 dust = texture(growth,layer*1.41-seed);
    float rough = 0.53*stone_map.b+0.29*dust.b+0.11*dust.a+0.32*stone_map.a;
    float band = r-0.21-0.083*seed+0.22*(rough-0.47)+0.041*(stone_map.g-0.5);
    float shell = smoothstep(0.0,0.17,span.y-span.x);
    float center = (1.0-smoothstep(-0.053,0.014,band))*shell;
    float halo = exp2(-18.0*abs(band));
    float fire = exp2(-113.0*abs(band-0.007));
    float split = 1.0-smoothstep(0.0,0.032,abs(band-0.085-0.086*dust.b));
    float cloud = smoothstep(0.29,0.62,rough+0.24*(dust.g-0.51));
    vec3 extinction_filter = exp2(-density*(0.057+0.26*span.x));
    float temper = smoothstep(0.33,0.59,shift+0.19*(dust.b-0.5));
    vec3 flame = mix(vec3(1.0,0.21,0.052),vec3(0.095,0.41,0.42),temper);
    vec3 edge = mix(vec3(1.0,0.69,0.34),vec3(0.44,0.66,0.85),temper);
    vec3 dark = vec3(0.005,0.003,0.008)+body*(0.24+0.52*dust.a);
    body = mix(body,dark,center*0.96);
    vec3 aureole = flame*(halo*(0.094+0.25*cloud)+split*0.19*cloud);
    aureole += edge*fire*(0.12+0.51*rough+0.83*dust.a);
    aureole += edge*stone_map.a*exp2(-7.3*abs(band-0.061))*0.37;
    return body+aureole*shell*extinction_filter*(0.23+1.11*cloud);
}

// Three healed fractures meet at a buried seed. The two sides of a
// facet refract different parts of its branches, at different depths.
vec3 dendrite(vec3 body,vec3 p,vec3 d,float reach,float scale,vec3 density,float shift,float seed) {
    vec3 x = p/scale-vec3(0.20*flank*(seed-0.44),0.099-0.11*seed,0.08);
    float limit = reach/scale;
    mat2 plane = mat2(branch_axis,vec2(-branch_axis.y,branch_axis.x));
    x.xy = plane*x.xy;
    d.xy = plane*d.xy;
    vec3 a = vec3(-0.92,0.81,0.19)*flank;
    vec3 b = vec3(0.19,-0.27,0.74);
    vec3 denom = d.z+a*d.x+b*d.y;
    vec3 t = -(x.z+x.x*a+x.y*b+vec3(-0.064,0.049,0.15))/(denom+mix(vec3(-0.0001),vec3(0.0001),step(vec3(0.0),denom)));
    vec3 cover = smoothstep(vec3(0.0),vec3(0.11),min(t,limit-t))*smoothstep(vec3(0.07),vec3(0.44),abs(denom));
    t = clamp(t,vec3(0.0),vec3(limit));
    vec3 u = 0.5+(x.x+d.x*t)*vec3(0.77,0.91,0.79)*flank;
    vec3 v = 0.5-(x.y+d.y*t)*vec3(0.72,0.81,0.92);
    vec2 uv0 = vec2(u.x,v.x);
    vec2 uv1 = vec2(u.y,v.y);
    vec2 uv2 = vec2(u.z,v.z);
    vec3 veins = vec3(texture(branches,uv0,-0.41).r,texture(branches,uv1,-0.41).g,texture(branches,uv2,-0.41).b);
    vec3 diffuse = vec3(texture(branches,uv0,2.38).r,texture(branches,uv1,2.38).g,texture(branches,uv2,2.38).b);
    // Each plane has its own distance from the polished face. A darker
    // precipitate on its margins surrounds the brighter inner filaments.
    vec3 falloff = cover*(0.39+0.67*smoothstep(vec3(0.21),vec3(1.40),abs(denom)));
    vec3 filaments = veins*falloff;
    vec3 plume = diffuse*falloff;
    vec3 silt = vec3(texture(growth,uv0*1.14+seed).b,texture(growth,uv1*1.12-seed).b,
                     texture(growth,uv2*1.43-seed).b);
    float temper = smoothstep(0.29,0.67,shift);
    vec3 shadow = mix(vec3(0.34,0.081,0.017),vec3(0.037,0.132,0.14),temper);
    vec3 edge = mix(vec3(1.0,0.56,0.073),vec3(0.21,0.51,0.53),temper);
    mat3 layers = mat3(exp2(-density*(0.05+0.53*t.x)),exp2(-density*(0.08+0.53*t.y)),exp2(-density*(0.06+0.61*t.z)));
    vec3 flame = layers*(filaments*veins*vec3(0.69,0.46,0.39)*(0.49+silt));
    vec3 steam = layers*(plume*vec3(0.51,0.32,0.39));
    vec3 tip = layers*(filaments*veins*veins*smoothstep(vec3(0.52),vec3(0.83),silt)*0.46);
    float spray = sum3(plume);
    float strand = sum3(filaments);
    vec3 fissure = shadow*(steam+0.15*spray)+edge*flame+tip;
    fissure += vec3(0.028,0.014,0.009)*spray;
    return body*exp2(-strand*1.79-spray*0.49)+fissure;
}

// Three non-parallel fans spring from the same dark grain. Clip all
// intersections to the part of the ray that is actually in the stone.
vec4 horsetail(vec3 p,vec3 d,float reach,float grain) {
    vec3 u = vec3(sheet.xy,0.0);
    vec3 v = vec3(-sheet.y,sheet.x,0.0);
    vec3 s = vec3(dot(p,u)+0.13,dot(p,v)+0.29,p.z-sheet.z);
    vec3 ray = vec3(dot(d,u),dot(d,v),d.z);
    vec3 a = vec3(-0.49,0.19,0.54);
    vec3 b = vec3(-0.22,-0.06,0.29);
    vec3 den = vec3(ray.z)+ray.x*a+ray.y*b;
    vec3 t = -(s.z+s.x*a+s.y*b)/(den+mix(vec3(-0.0001),vec3(0.0001),step(vec3(0.0),den)));
    vec3 cover = smoothstep(vec3(0.0),vec3(0.063),min(t,reach-t))*smoothstep(vec3(0.10),vec3(0.44),abs(den));
    t = clamp(t,vec3(0.0),vec3(reach));
    vec3 sweep = s.y+ray.y*t;
    vec3 bow = sweep*(0.43-1.11*sweep);
    vec3 x = 0.385 + (s.x+ray.x*t+bow)*sheet.w;
    vec3 y = 0.79 - sweep*0.99;
    vec3 hairs = vec3(texture(fibres,vec2(x.x,y.x)).r,
                      texture(fibres,vec2(x.y,y.y)).g,
                      texture(fibres,vec2(x.z,y.z)).b);
    vec3 weight = hairs*cover*exp2(-0.59*t);
    float fill = dot(weight,vec3(1.0,0.81,0.66));
    float root = length(s+ray*clamp(-dot(s,ray),0.0,reach));
    float seed = 1.0-smoothstep(0.009,0.047,root+0.011*(grain-0.5));
    vec3 straw = mix(vec3(0.22,0.12,0.032),vec3(1.0,0.77,0.32),grain);
    vec3 color = straw*(0.25+0.49*grain+0.25*abs(ray.y)+0.13*hairs.g);
    float weight_sum = 1.0-exp2(-2.06*fill);
    return vec4(mix(color,vec3(0.045,0.024,0.009),seed),max(seed,weight_sum)*0.85);
}

// A buried rind. The ray actually meets the early crystal, so the dust
// splits across facet boundaries and moves behind the outer reflections.
vec4 moss(vec3 p,vec3 d,float reach,float h,vec4 q,float seed) {
    float r = h*0.376;
    vec2 span = inner_span(p,d,r,reach);
    vec3 shell = turn(q,p+span.x*d)*(2.0/h);
    vec2 field = shell.xy+shell.z*vec2(0.47,0.38);
    vec4 carpet = texture(growth,field*0.48+seed);
    vec4 tuft = texture(growth,field*1.67+vec2(seed,-seed));
    float bank = 0.42*carpet.b+0.29*tuft.b+0.22*carpet.a+0.18*tuft.a;
    float ridge = 0.051*sin(13.0*shell.y+4.0*carpet.b-4.1*shell.x);
    float island = bank+ridge+0.26*shell.x*flank-0.19*shell.y;
    float cover = smoothstep(0.38,0.62,island)*smoothstep(0.0,0.109,span.y-span.x);
    float light = clamp(0.69*tuft.b+0.36*carpet.b+0.33*tuft.a+0.56*tuft.g-0.29,0.0,1.0);
    vec3 base = mix(vec3(0.004,0.021,0.016),vec3(0.049,0.194,0.057),light);
    base = mix(base,vec3(0.244,0.42,0.119),0.65*smoothstep(0.60,0.98,light));
    vec3 depth = exp2(-extinction*(0.05+0.48*span.x));
    return vec4(base*depth,0.94*cover);
}

// A negative crystal filled with water. The gas sphere touches the
// uppermost point along world gravity. Its radius is smaller than the
// minimum wall curvature radius (b*b/a), so it fits at every angle.
vec3 liquid(vec3 body,vec3 p,vec3 d,float reach,vec4 q,mat3 to_view,float grain) {
    vec3 a = (p-pocket)/axes;
    vec3 b = d/axes;
    float length2 = dot(b,b);
    float t = -dot(a,b)/length2;
    vec3 closest = a+t*b;
    float radial = dot(closest,closest);
    if (radial>1.23) return body;
    // A ragged rind of precipitated grains in the enclosing garnet.
    // Its position is attached to the cavity, including at a grazing angle.
    vec2 band = closest.xy+vec2(-0.74,0.58)*closest.z;
    vec4 rind = textureLod(growth,band*0.24+pocket.yz,0.8);
    float dust = 0.41*rind.r+0.76*rind.b+0.56*rind.a;
    float edge = smoothstep(0.54,1.01,radial);
    float lip = smoothstep(0.38,0.88,dust)*edge;
    float chord = sqrt(max(0.0,1.0-radial)/length2);
    float start = t-chord;
    if (start<0.0 || start>reach) return body;
    vec3 point = p+start*d-pocket;
    vec3 wall_site = point/axes;
    vec2 frost = textureLod(growth,0.28*(wall_site.xy+vec2(0.37,-0.77)*wall_site.z)+pocket.xz,1.3).rg-0.5;
    vec3 n = normalize(normalize(point/(axes*axes))+vec3(frost,0.0)*(0.12+edge*1.14));
    float angle = clamp(-dot(n,d),0.0,1.0);
    float tir = 1.0-smoothstep(0.61,0.78,angle);
    vec3 rim = to_view*turn(q,reflect(d,n));
    vec3 reflection = studio(rim,0.18);
    vec3 tint = exp2(-extinction*(0.057+start*0.88));
    vec3 light = mix(vec3(0.013,0.018,0.022),vec3(0.16,0.18,0.21),0.5-0.5*rim.y);
    // Keep the broken image of the far facets visible through the water.
    vec3 water = body*(0.84+0.79*grain)+light*tint*(0.16+0.19*grain+0.12*rind.b);
    vec3 wall = tint*(vec3(0.004,0.003,0.004)+reflection*(0.063+0.17*dust)+0.41*light*lip);
    water = mix(water,wall,tir*(0.67+0.19*rind.g));
    water += tint*reflection*0.033;
    water += tint*vec3(0.22,0.18,0.11)*lip*(0.17+rind.a);
    float radius = axes.y*0.47;
    vec3 gas = axes*axes*buoyancy/length(axes*buoyancy)-radius*buoyancy;
    // A finite cone of incident directions softens the transition
    // through the critical angle at the curved water interface.
    vec3 bent = refract(d,n,1.336);
    vec3 path = normalize(mix(d,bent,0.61*(1.0-tir)));
    float along = dot(gas-point,path);
    vec3 ray = (point+along*path-gas)/radius;
    float distance2 = dot(ray,ray);
    if (along>0.0 && distance2<1.10) {
        vec3 wall_n = normalize(ray-sqrt(max(0.0,1.0-distance2))*path);
        vec3 light_dir = to_view*turn(q,reflect(path,wall_n));
        float meniscus = smoothstep(0.28,0.80,distance2);
        float arc = smoothstep(0.39,0.88,-dot(wall_n,buoyancy));
        vec3 sky = studio(light_dir,0.21);
        vec3 gas_light = mix(0.24*body+vec3(0.034,0.029,0.028),vec3(0.007,0.003,0.002),meniscus);
        gas_light += sky*(0.37+meniscus*0.21)+arc*vec3(0.89,0.87,0.81);
        water = mix(water,gas_light*sqrt(tint),1.0-smoothstep(0.86,1.10,distance2));
    }
    vec3 rock = body+tint*vec3(0.17,0.11,0.05)*lip*(0.12+0.82*rind.a);
    rock = mix(rock,body,smoothstep(0.97,1.23,radial));
    return mix(rock,water,1.0-smoothstep(0.74+0.16*rind.b,1.0,radial));
}

void fragment() {
    vec3 p = crystal.xyz*0.99994;
    float h = crystal.w;
    float radius = UV.y;
    int id = int(round(UV.x));
    float stone_id = COLOR.r;
    float wear = COLOR.g;
    float fresh = smoothstep(0.73,0.91,COLOR.b);
    float fracture = id<0 ? 0.0 : COLOR.a;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 u = normalize(cross(n,abs(n.y)>0.88 ? vec3(1,0,0) : vec3(0,1,0)));
    vec3 v = cross(n,u);
    vec2 patch = vec2(dot(p,u),dot(p,v));
    vec2 uv = patch*(0.55+0.22*stone_id)+n.xy*0.68+stone_id;
    vec4 etch = texture(growth,uv);
    float angle = clamp(dot(eye,n),0.0,1.0);
    float erosion = (0.17+wear)*(0.07+0.85*smoothstep(0.12,0.92,etch.b)
                    +0.43*smoothstep(0.13,0.59,length(patch)));
    vec3 slope = (etch.r-0.5)*u+(etch.g-0.5)*v;
    vec3 bend = p*0.067*wear+slope*(0.133*erosion+fresh*0.35);
    vec3 split = vec3(0.0);
    if (fracture>0.0) {
        split = texture(relief,patch*0.57+stone_id).xyz*2.0-1.0;
        bend += fracture*(u*split.x+v*split.y)*0.31;
    }
    n = normalize(n+bend*smoothstep(0.03,0.24,angle));
    vec3 d = refract(-eye,n,0.562);
    vec4 hit = escape(p,d,h,id);
    vec3 path = turn(spin,d)*radius;
    float bed = ground(site,path,hit.w);
    bool buried = bed < hit.w;
    if (buried) hit.w = bed;
    vec3 q = p+hit.w*d;
    vec3 mirror = reflect(d,hit.xyz);
    float reflection = buried ? 0.0 : 1.0-smoothstep(0.799,0.854,dot(hit.xyz,d));
    vec4 next = hit;
    if (reflection>0.0) {
        next = escape(q-0.0003*hit.xyz,mirror,h,id);
        float second_bed = ground(site+hit.w*path,turn(spin,mirror)*radius,next.w);
        if (second_bed<next.w && reflection>0.5) {
            next.w = second_bed;
            buried = true;
        }
    }
    vec3 far = q+mirror*next.w*reflection;
    vec3 end = site + turn(spin,far-p)*radius;
    vec3 last = reflection>0.5 ? mirror : d;
    vec3 exit_n = reflection>0.5 ? next.xyz : hit.xyz;
    vec3 onward = refract(last,-exit_n,1.779);
    // At the critical angle some of the finite window is reflected and
    // some transmitted. Suppress the sharp key on a trapped second leg.
    float critical = 4.0*reflection*(1.0-reflection);
    float trapped = 1.0-smoothstep(0.786,0.865,dot(last,exit_n));
    if (dot(onward,onward)<0.01) onward = reflect(last,exit_n);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(substrate(end),1.0);
    else if (trapped<0.999) through = beyond(end,turn(spin,onward),id);
    vec3 local = p+d*hit.w*0.48;
    vec2 field = local.xy+vec2(-0.78,0.64)*local.z;
    vec2 veil = texture(growth,field*0.39+stone_id).ba;
    vec2 deep = texture(growth,(far.zy+vec2(0.61,-0.83)*far.x)*0.31-stone_id).ba;
    vec3 offset = vec3(0.12*stone_id-0.06,0.10*wear-0.071,0.023);
    float growth_radius = (0.47+0.20*stone_id+0.19*(veil.x-0.5))*h*0.5;
    vec2 span = inner_span(p-offset,d,growth_radius,hit.w);
    float core = max(0.0,span.y-span.x);
    vec3 fossil = p + d*span.x;
    vec2 fines = texture(growth,(fossil.xy+vec2(0.51,-0.62)*fossil.z)*0.63-stone_id).ba;
    float lower = 1.0-smoothstep(-0.06,0.74,(strata*site).y/radius);
    float stain = veil.x*0.54+deep.x*0.28+fines.x*0.18;
    float clarity = smoothstep(0.29,0.98,stain+wear*0.31+lower*0.14-0.19);
    float thick = hit.w+0.73*reflection*next.w;
    float optical = (0.83*thick+core*(0.23+0.56*wear))*(0.54+0.87*radius)
                  *(0.67+0.44*stone_id+0.66*(stain-0.47)+wear*0.47);
    // An anomalous zone absorbs different wavelengths along its two
    // growth axes. Include the bent direction so neighbouring facets
    // change colour at slightly different points in the turn.
    vec3 density = extinction;
    float shift = 0.0;
    if (anomaly>=0.0) {
        vec3 axis = normalize(vec3(0.89*flank,0.17,0.43));
        vec3 incident = turn(spin,0.38*eye-0.62*d);
        shift = smoothstep(0.21,0.74,abs(dot(incident,axis)));
        float type = smoothstep(0.44,0.57,anomaly);
        vec3 cool = mix(vec3(3.97,1.57,1.27),vec3(2.28,4.22,1.08),anomaly);
        vec3 warm = mix(vec3(1.02,4.26,2.45),vec3(4.21,1.24,2.18),type);
        density = mix(cool,warm,shift);
    }
    vec3 atten = exp2(-density*optical);
    vec3 orient = frame*exit_n;
    vec3 reflected = frame*reflect(last,exit_n);
    vec3 out_dir = frame*onward;
    float bounce = clamp(0.38+0.36*orient.y-0.34*orient.x+0.28*reflected.y-0.08*reflected.x,0.0,1.0);
    float sharp = 0.48*(1.0-trapped)*(1.0-0.93*critical);
    vec3 daylight = vec3(0.043+0.69*square(bounce)) + sharp*studio(normalize(out_dir+0.41*frame*far),0.094);
    float cloud = clarity*(0.13+wear)*(0.36+lower*0.78+fines.x);
    vec3 scatter = exp2(-density*1.16);
    float diffuse = clamp(0.31+dot(frame*n,vec3(-0.35,0.45,0.16))+0.27*(frame*p).y,0.03,1.0);
    // A rough back face spreads the illumination, strongest on long rays.
    // Vary it with the position *inside* the crystal, not the front normal.
    float wrap = clamp(0.39+0.42*(frame*local).y-0.18*(frame*local).x+0.33*(veil.x-0.5),0.02,0.99);
    float scatter_weight = clamp(0.046+0.27*wear+0.24*cloud+0.085*reflection,0.0,0.69);
    float ambient = (0.047+0.36*wrap)*(0.28+0.63*deep.x+0.24*fines.x);
    vec3 source = mix(daylight,through.rgb,through.a*(buried ? 1.0 : 1.0-trapped));
    source = mix(source,vec3(0.061+ambient),0.64*critical);
    source = mix(source,vec3(ambient),scatter_weight);
    vec3 body = source*atten;
    body += scatter*(0.012+0.17*bounce*bounce+0.086*cloud+0.067*wrap)*(1.0-atten)*(0.32+diffuse);
    body += (vec3(0.014,0.013,0.011)+scatter*0.047)*cloud*diffuse;
    float residue = (fines.y*(0.16+smoothstep(0.0,0.18,core))+veil.y*0.64+deep.y*0.36);
    body += (vec3(0.11,0.09,0.069)+scatter*0.66)*residue*(0.057+wear*0.28)*(0.31+diffuse);
    vec3 front = p+hit.w*0.19*d;
    vec2 wisps = texture(growth,front.yz*0.46+vec2(0.68,-0.37)*front.x+stone_id).ba;
    float fog = smoothstep(0.49,0.93,0.66*wisps.x+0.27*veil.x+0.16*deep.x+0.14*lower);
    float scale = (0.104+0.94*wear)*smoothstep(0.02,0.54,hit.w);
    body += (scatter+vec3(0.071,0.064,0.053))*scale*(fog*(0.048+0.20*wisps.y)+0.027*wisps.y);
    body *= 1.0-0.27*scale*smoothstep(0.46,0.89,0.63*fines.x+0.37*deep.x);
    body *= 1.0-0.29*min(cloud,1.0);
    if (anomaly>=0.0 && id==0) {
        if (dot(branch_axis,branch_axis)>0.5) {
            body = dendrite(body,turn(spin,p),turn(spin,d),hit.w,0.5*h,density,shift,stone_id);
        } else {
            body = eclipse(body,p,d,hit.w,0.5*h,density,shift,stone_id);
        }
    }
    if (chlorite && id>=0) {
        vec4 flakes = moss(p-offset,d,hit.w,h,spin,stone_id);
        body = mix(body,flakes.rgb,flakes.a);
    }
    if (id==0 && inclusion==1) {
        vec4 plume = horsetail(turn(spin,p),turn(spin,d),hit.w,fines.x);
        body = mix(body,plume.rgb,plume.a);
    } else if (id==0 && inclusion==2) {
        vec2 kernel = inner_span(p-offset,d,growth_radius*(0.57+0.19*stone_id),hit.w);
        float amber = smoothstep(0.016,0.47,kernel.y-kernel.x);
        vec3 shell = exp2(-extinction*(0.13+0.37*kernel.x));
        vec3 honey = mix(vec3(0.26,0.045,0.012),vec3(1.01,0.55,0.10),fines.x);
        vec3 light = honey*shell*(0.14+0.42*bounce+0.36*veil.x);
        body = mix(body,light+0.49*body,amber*(0.55+0.34*deep.x));
    }
    if (id==0 && axes.y>0.0) {
        body = liquid(body,turn(spin,p),turn(spin,d),hit.w,vec4(-spin.xyz,spin.w),frame,fines.x);
    }
    vec3 r = frame*reflect(-eye,n);
    float blur = 0.043+0.084*wear+0.12*fresh;
    vec3 window = studio(normalize(r+0.69*radius*frame*p),blur);
    float grazing = pow(1.0-angle,5.0);
    float fresnel = 0.053+0.43*grazing;
    vec3 spec = window*fresnel*(1.04-0.22*erosion-0.34*fresh);
    spec += vec3(0.069,0.079,0.092)*grazing + vec3(0.043,0.038,0.033)*fresh*etch.b;
    spec += vec3(0.057,0.064,0.068)*(length(slope)*erosion+0.24*etch.a*fresh)*(0.38+diffuse);
    if (fracture>0.0) {
        float grit = clamp(0.41+0.53*etch.b+0.63*split.x+0.48*split.y+0.47*etch.a,0.05,1.39);
        vec3 flakes = (vec3(0.019,0.017,0.015)+scatter*0.14)*grit*(0.23+diffuse);
        body = mix(body,flakes,fracture*0.41);
        body *= 1.0-fracture*(0.24-0.13*grit);
        spec *= 1.0-0.39*fracture;
    }
    if (limonite) {
        vec3 crust = turn(spin,p)*(2.0/h);
        vec2 map = crust.xy+vec2(-0.69,0.51)*crust.z;
        vec4 film = texture(growth,map*0.61+stone_id);
        float base = (strata*site).y/max(0.061,radius);
        float rim = smoothstep(0.05,0.78,COLOR.b);
        float debris = film.b*0.39+etch.b*0.29+0.24*(film.r+etch.g-1.0);
        float stain = 0.13+debris-0.77*base+0.098*crust.x+film.a*0.43;
        float crack = (rim+etch.a+film.a)*smoothstep(0.39,0.91,debris+0.24);
        float cover = smoothstep(0.16,0.42,stain)+crack*0.57;
        vec3 ochre = mix(vec3(0.072,0.009,0.002),vec3(0.42,0.138,0.028),smoothstep(0.27,0.67,debris));
        body = mix(body,ochre*(0.29+diffuse+0.35*etch.a),clamp(cover,0.0,0.88));
        spec *= 1.0-0.72*clamp(cover,0.0,1.0);
    }
    float free = smoothstep(-0.07,0.41*radius,(strata*site).y);
    float grain = id < 0 ? 0.71 : 1.0;
    ALBEDO = ((1.0-fresnel)*body+spec*grain)*(0.31+0.69*free)*grain;
}
