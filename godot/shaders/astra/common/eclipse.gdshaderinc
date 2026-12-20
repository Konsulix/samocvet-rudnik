uniform float anomaly = -1.0;
uniform vec3 eclipse_tint;
uniform float eclipse_scale;
uniform float eclipse_density_scale;
uniform float eclipse_shift;
uniform bool eclipse_cube;

// Orientation is measured in specimen space, so clusters turn together.
// The body decides how much of this density to retain under its own zoning.
vec3 eclipse_density(vec3 eye, vec3 d, vec3 host, out float shift) {
    vec3 axis = normalize(vec3(0.89*flank,0.17,0.43));
    vec3 incident = rotate_by(spin,0.38*eye-0.62*d);
    shift = smoothstep(0.21,0.74,abs(dot(incident,axis)));
    float type = smoothstep(0.44,0.57,anomaly);
    vec3 cool = mix(vec3(3.97,1.57,1.27),vec3(2.28,4.22,1.08),anomaly);
    vec3 warm = mix(vec3(1.02,4.26,2.45),vec3(4.21,1.24,2.18),type);
    return mix(host,mix(cool,warm,shift),eclipse_shift);
}

// Opt in before including crystal.gdshaderinc. ECLIPSE_MOTION is the
// strength (0.0..1.0). Leave it undefined for the original static gene.
#ifdef ECLIPSE_MOTION
// Each pair of plumes folds in a different plane through the inclusion.
// Intersect the actual refracted segment, including the cut at its far end.
// Returns ink, light scattered at its lip, and the travelling colour.
vec3 eclipse_plume(vec3 x,vec3 d,float limit,vec2 axis,float tilt,
                   float phase_v,float clock,float front) {
    vec3 n = vec3(-axis.y,tilt,axis.x);
    float incidence = dot(n,d);
    if (abs(incidence)<0.12) return vec3(0.0);
    float t = -dot(n,x)/incidence;
    if (t<=0.0 || t>=limit) return vec3(0.0);
    vec3 q = x+d*t;
    float h = abs(q.y);
    float u = dot(q.xz,axis);
    if (h<0.08 || h>0.94 || abs(u)>0.60) return vec3(0.0);
    float side = sign(q.y);
    float phase_t = phase_v + side*2.1;
    float drift = clock*1.17+phase_t;
    float extent = 0.62+0.115*sin(drift-0.8)+0.075*sin(phase_t);
    float a = h/extent;
    float weight = smoothstep(0.12,0.50,abs(incidence))*smoothstep(0.0,0.08,min(t,limit-t));
    weight *= smoothstep(0.08,0.21,h)*(1.0-smoothstep(0.64,1.13,a));
    weight *= 1.0-smoothstep(0.39,0.60,abs(u));
    if (weight<=0.0) return vec3(0.0);

    // The thin end rolls back into the current. A fainter filament peels
    // away from the stem as it stretches, then dissolves into the host.
    float bend = 0.29+0.23*sin(phase_t*1.83)+0.16*sin(drift-2.7*h);
    float sway = 0.085*sin(10.0*h-drift+0.53*sin(clock*0.71+phase_t));
    float stem = side*(bend*h+sway);
    vec2 eddy = vec2(u-stem,h-0.79*extent);
    float turn = side*(2.09+1.24*sin(drift-1.6))*exp2(-84.0*dot(eddy,eddy));
    float v = dot(eddy,vec2(cos(turn),sin(turn)));
    // Broaden and dilute the filament where the curl folds over or the
    // ray grazes the plane. Keeps the tips soft at inventory resolution.
    float width = 0.064-0.031*a;
    float blur = 0.012+0.019*abs(turn)+0.026*(1.0-abs(incidence));
    float ink = 1.0-smoothstep(0.0,width+blur,abs(v));
    float wisp = 1.0-smoothstep(0.0,0.035+blur,abs(v-side*0.094*sin(7.0*h-drift)));
    float lip = exp2(-39.0*abs(v+side*width));
    weight *= width/(width+blur);
    weight *= 1.18-0.42*t/limit;
    float wave = 1.0-smoothstep(0.0,0.165,abs(front-h));
    return weight*vec3(ink+0.47*wisp,lip+0.32*wisp,wave*(ink+lip+wisp*0.5));
}

vec3 eclipse_ink(vec3 x,vec3 d,float limit,float clock,float key) {
    // One departure per 12.5 s window. Jitter stays within +/-1.25 s.
    float cycle = clock*0.08+key;
    float age = fract(cycle)*12.5-4.0-1.25*sin(floor(cycle)*2.39996+key*19.0);
    float front = age*0.59;
    float angle = key*6.283185;
    vec2 axis = vec2(cos(angle),sin(angle));
    vec2 across = vec2(-axis.y,axis.x);
    vec3 plumes = eclipse_plume(x,d,limit,axis,0.32,angle,clock,front);
    plumes += eclipse_plume(x,d,limit,across,-0.28,angle+2.7,clock,front);
    plumes += 0.76*eclipse_plume(x,d,limit,0.6*axis-0.8*across,0.08,angle+4.3,clock,front);
    return plumes;
}
#endif

// A dark growth centre surrounded by an irregular luminous rind. Work
// entirely on the first refracted segment, clipped against rock and cuts.
vec3 eclipse(vec3 body,vec3 p,vec3 d,float reach,float size,vec3 optical_depth,
             vec3 tint,float haze,float shift,float seed) {
    float scale = size*eclipse_scale;
    vec3 x = p/scale-vec3(0.157*(seed-0.42),0.081*flank,0.019);
    float limit = reach/scale;
    float t = clamp(-dot(x,d),0.0,limit);
    vec3 near = x+d*t;
#ifdef ECLIPSE_MOTION
    float r2 = dot(near,near);
    if (r2>1.06) return body;
#endif
    vec2 span = inner_span(x,d,0.59,limit);
    if (eclipse_cube) {
        vec3 inv = reciprocal(d);
        vec3 mid = -x*inv;
        vec3 half_span = abs(inv)*0.59;
        span = clamp(vec2(hi(mid-half_span),lo(mid+half_span)),vec2(0.0),vec2(limit));
    }
    vec3 facet = x+d*span.x;
    vec3 abs_q = abs(near);
    float r = eclipse_cube ? mix(length(near),hi(abs_q),0.72)
                           : mix(length(near),sum3(abs_q)-lo(abs_q),0.49);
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
#ifdef ECLIPSE_MOTION
    float breath = sin(TIME*1.7952+anomaly*6.283185)*ECLIPSE_MOTION;
    band -= 0.036*breath;
#endif
    float shell = smoothstep(0.0,0.17,span.y-span.x);
    float center = (1.0-smoothstep(-0.053,0.014,band))*shell;
    float halo = exp2(-18.0*abs(band));
    float fire = exp2(-113.0*abs(band-0.007));
    float split = 1.0-smoothstep(0.0,0.032,abs(band-0.085-0.086*dust.b));
    float cloud = smoothstep(0.29,0.62,rough+0.24*(dust.g-0.51));
    float depth = span.x/max(0.001,limit);
    float visible = eclipse_density_scale*exp2(-haze*depth*2.7);
    vec3 extinction_filter = exp2(-optical_depth*depth*0.68);
    vec3 mineral = mix(eclipse_tint,tint,0.41);
    float temper = smoothstep(0.33,0.59,shift+0.19*(dust.b-0.5));
    vec3 flame = mix(vec3(1.0,0.21,0.052),vec3(0.095,0.41,0.42),temper);
    vec3 edge = mix(vec3(1.0,0.69,0.34),vec3(0.44,0.66,0.85),temper);
    flame = mix(flame,mineral,eclipse_cube ? 0.82 : 0.25);
    edge = mix(edge,eclipse_tint,0.49);
    vec3 dark = mineral*0.008+body*(0.24+0.52*dust.a);
    body = mix(body,dark,center*visible);
    vec3 aureole = flame*(halo*(0.094+0.25*cloud)+split*0.19*cloud);
    aureole += edge*fire*(0.12+0.51*rough+0.83*dust.a);
    aureole += edge*stone_map.a*exp2(-7.3*abs(band-0.061))*0.37;
#ifdef ECLIPSE_MOTION
    aureole *= 1.0+0.09*ECLIPSE_MOTION+0.29*breath;
#endif
    body += aureole*shell*visible*extinction_filter*(0.23+1.11*cloud);
#ifdef ECLIPSE_MOTION
    if (r2>0.011 && r2<1.0) {
        vec3 ink = eclipse_ink(x,d,limit,TIME,anomaly);
        ink *= ECLIPSE_MOTION*visible*smoothstep(0.011,0.045,r2)*(1.0-smoothstep(0.75,1.0,r2));
        body *= 1.0-min(0.88,ink.x*1.12);
        body += (edge*0.23*ink.y+flame*0.43*ink.z)*extinction_filter;
    }
#endif
    return body;
}
