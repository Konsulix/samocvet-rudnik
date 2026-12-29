// Liquid is lighter than the gas in this sealed pocket. Gravity is
// the damped *up* of the displayed stone, never a free-running tilt.
uniform vec4 tide; // original fill, capillary height, phase, iron stain
uniform int wet_count;
uniform vec4 free_surface = vec4(0,1,0,0);
uniform float current_time;

vec2 ripple(float x,float phase) {
    vec2 k = vec2(7.6,18.1);
    vec2 arg = x*k+vec2(phase,phase*1.72);
    vec2 amp = vec2(0.006,0.002)+free_surface.w*vec2(0.096,0.023);
    return vec2(dot(amp,sin(arg)),dot(amp*k,cos(arg)));
}

// Finite droplets on the dry side. Their highlights and trailing beads
// are intersections with the refracted chord, not billboards.
vec4 droplet(vec3 p,vec3 d,float reach,vec3 center,float radius,vec3 key,vec3 hue) {
    vec3 dp = p-center;
    float t = clamp(-dot(dp,d),0.0,reach);
    vec3 r = (dp+t*d)/max(0.001,radius);
    float d2 = dot(r,r);
    if (d2>1.0) return vec4(0);
    vec3 n = r-d*sqrt(max(0.0,1.0-d2));
    float spec = pow(max(0.0,dot(n,normalize(key-d))),37.0);
    vec3 light = hue*(0.66+0.48*d2)+vec3(0.73,0.96,1.0)*(spec+0.36*pow(max(0.0,-dot(n,key)),5.0));
    return vec4(light*(1.0-smoothstep(0.59,1.0,d2)),1.0-smoothstep(0.78,1.0,d2));
}

// A small gas lens trapped against the wet side. Use the closest point
// of the finite sub-chord, so a lens cannot show through a dry bevel.
vec3 gas_lens(vec3 p,vec3 d,float limit,vec3 center,float size,vec3 light,vec3 key) {
    vec3 v = p-center;
    float t = clamp(-dot(v,d),0.0,limit);
    vec3 r = (v+d*t)/size;
    float range = dot(r,r);
    if (range>=1.0) return light;
    // Clamping to a wall shortens the visible chord. Its projected
    // centre still determines the normal at the front of the sphere.
    vec3 radial = r-d*dot(d,r);
    vec3 n = radial-d*sqrt(max(0.0,1.0-dot(radial,radial)));
    float h = clamp(dot(n,normalize(key-d)),0.0,1.0);
    float rim = smoothstep(0.39,0.87,range);
    vec3 glint = vec3(0.82,0.98,1.0)*(pow(h,66.0)+0.39*rim*max(0.0,-dot(n,key)));
    float focus = max(0.0,dot(n,-key));
    glint += vec3(1.0,0.85,0.61)*pow(focus,8.0)*0.20;
    return mix(light,light*(1.09-0.93*rim)+glint,1.0-smoothstep(0.78,1.0,range));
}

vec4 brine(vec3 p,vec3 d,float limit,int arm,float lod,vec3 back) {
    if (arm>=wet_count) return vec4(0);
    vec4 lead = forms[arm];
    vec4 root = roots[arm];
    vec4 q = turns[arm];
    float seed = lead.w;
    // A tabular pocket follows the growth sectors, inside the outer
    // shell and below its inclined cap. First find the whole wettable chord.
    vec3 o = vec3(p.x,p.z,p.y-p.x*lead.z);
    vec3 u = vec3(d.x,d.z,d.y-d.x*lead.z);
    vec3 rec = mix(vec3(-1),vec3(1),step(vec3(0),u))/max(abs(u),vec3(0.00001));
    float width = 0.74+0.12*seed;
    float deep = lead.y*(0.60+0.12*seed);
    float top = lead.x-abs(lead.z)-0.36-wear*wear*lead.x*0.026;
    vec3 a = (vec3(-width,-deep,0.28)-o)*rec;
    vec3 b = (vec3(width,deep,top)-o)*rec;
    vec3 enter = min(a,b);
    vec3 leave = max(a,b);
    float first = max(max(0.0,enter.z),max(enter.x,enter.y));
    float last = min(min(limit,leave.z),min(leave.x,leave.y));
    if (last<=first) return vec4(0);

    // In plate coordinates the common free surface is a tilted shallow
    // bowl. Solve its quadratic on [0,1] along the refracted chord. This
    // also gives the second crossing when looking under the meniscus.
    vec3 start = p+d*first;
    vec3 step_v = d*(last-first);
    vec3 up = rotate_q(q,free_surface.xyz);
    float half_y = 0.5*(top-0.28);
    vec3 center = vec3(0,half_y+0.28,0);
    vec3 upright = rotate_q(q,vec3(0,1,0));
    float fill = (tide.x-root.y)/root.w-dot(center,upright);
    // The skewed cavity is centrally symmetric. A plane through its
    // centre always partitions equal volumes, even upside down.
    float level = dot(center,up)+clamp(fill,-0.072,0.07);
    vec3 tangent = normalize(cross(up,abs(up.z)<0.92 ? vec3(0,0,1) : vec3(0,1,0)));
    vec3 side = cross(tangent,up);
    vec2 curvature = vec2(0.081+tide.y*0.86,0.069/(deep*deep));
    float phase = tide.z+4.0*seed+current_time*9.15;
    vec2 xy = vec2(dot(start-center,tangent),dot(start-center,side));
    vec2 du = vec2(dot(step_v,tangent),dot(step_v,side));
    vec2 radii = vec2(width,deep);
    // The bowl cannot turn into a wall when the long axis is level.
    vec3 scale = vec3(width,half_y,deep);
    float extent = length(scale*vec3(tangent.x+lead.z*tangent.y,tangent.y,tangent.z));
    float depth_extent = length(scale*vec3(side.x+lead.z*side.y,side.y,side.z));
    curvature *= radii*radii/max(vec2(0.001),vec2(extent*extent,depth_extent*depth_extent));
    float surface_a = ripple(xy.x,phase).x;
    float surface_b = ripple(xy.x+du.x,phase).x;
    float qa = max(0.00001,dot(du*du,curvature));
    float qb = dot(step_v,up)-2.0*dot(xy*du,curvature);
    float qc = dot(start,up)-level-dot(xy*xy,curvature);
    qc -= surface_a;
    qb += surface_a-surface_b;

    // Follow the same vertical line inside the inclined, finite prism.
    // No division by up.y: the light remains continuous during a roll.
    vec3 key = rotate_q(q,to_stone(transpose(frame)*vec3(-0.54,0.72,0.435)));
    vec3 hue = mix(vec3(0.027,0.236,0.402),vec3(0.67,0.195,0.043),tide.w);
    vec3 skew_up = abs(vec3(up.x,up.y-up.x*lead.z,up.z));
    vec3 travel = scale/max(skew_up,vec3(0.0001));
    float span = min(travel.x,min(travel.y,travel.z));
    float run = current_time*0.91+seed*3.1;
    float r = deep*(0.31+0.14*fract(8.2*seed));
    float flip = seed<0.5 ? 1.0 : -1.0;
    float rad = min(r*0.88,0.095);
    vec4 drops = vec4(0);
    float surge = smoothstep(0.005,0.23,free_surface.w);
    if (surge>0.0) {
        for (int i=0;i<3;i++) {
            float j = float(i);
            float progress = fract(run+0.39*j);
            float radius = rad*(1.0-0.23*j);
            float above = mix(-0.80*span,0.12,progress*(0.47+0.53*progress));
            vec3 c = center+tangent*flip*(0.19-0.21*j+0.031*sin(4.0*progress+j))+up*above;
            vec4 drop = droplet(start,d,last-first,c,radius,key,hue);
            drop.a *= surge*smoothstep(0.0,0.21,progress);
            if (drop.a>drops.a) drops=drop;
        }
    }
    float det = qb*qb+4.0*qa*qc;
    if (det<=0.0) return drops;
    // Keep the near root accurate even down the long axis of a blade.
    float h = sqrt(det);
    float large = 0.5*(qb+(qb<0.0 ? -h : h));
    vec2 pair = vec2(large/qa,-qc/large);
    vec2 cut = qb<0.0 ? pair : pair.yx;
    float lo = max(cut.x,0.0);
    float hi = min(cut.y,1.0);
    if (lo>=hi) return drops;
    vec3 entry = start+step_v*lo;
    float path = (hi-lo)*(last-first);
    vec3 mid = entry+0.46*path*d;
    vec2 mid_uv = xy+du*mix(lo,hi,0.46);
    float column = max(0.0,dot(mid,up)-level-dot(mid_uv*mid_uv,curvature));
    vec2 uv = vec2(mid.x+0.43*mid.z,mid.y-0.20*mid.z);
    vec4 veil = textureLod(tissue,uv*vec2(0.52,0.33)+seed,lod+0.39);
    vec4 salt = textureLod(tissue,uv.yx*vec2(0.61,0.72)-seed,lod);
    float grain = 0.51*veil.g+0.31*salt.b+0.18*salt.g;
    float margin = min(width-abs(mid.x),min(top-mid.y+mid.x*lead.z,mid.y-mid.x*lead.z-0.28));
    float border = margin+0.22*(grain-0.46)+0.1*(salt.a-0.55);
    float fence = smoothstep(0.015,0.17,border);
    float depth = path*(0.54+1.24*grain)*(0.74+0.78*column);
    vec3 absorption = mix(vec3(5.2,2.57,1.21),vec3(1.13,3.54,6.1),tide.w);
    vec3 filter_color = exp2(-absorption*depth);

    vec3 film = exp2(-dye*length(entry-p)*0.72);
    float band = exp2(-max(column,0.0)*4.1);
    float dust = smoothstep(0.56,0.89,0.62*salt.a+0.38*veil.b);
    vec3 light = back*filter_color+hue*film*(0.09+0.36*grain+0.94*band)*(1.0-filter_color);
    light += film*(0.12*dust+0.14*band*grain)*sqrt(filter_color);
    // Grains trapped as the interior planes closed. A clear rind
    // remains outside even where the brine reaches its highest point.
    float deposit = (1.0-smoothstep(0.0,0.24,border))*smoothstep(0.31,0.70,0.49*salt.g+0.51*veil.a);
    vec3 mineral = vec3(0.68,0.51,0.28)*(0.21+1.4*salt.b);
    light = mix(light,mineral*film,deposit*0.71);

    // Gas sinks towards the underside of the inverted pool. Once
    // settled it stays in contact with the meniscus without bobbing.
    float fall = smoothstep(0.16,1.19,current_time-0.09*seed);
    vec3 lens = center+flip*tangent*0.19+up*(0.041+r*1.29+level-dot(center,up));
    light = gas_lens(entry,d,path,lens,r,light,key);
    light = gas_lens(entry,d,path,lens-tangent*flip*2.15*r+up*r*0.57,r*0.41,light,key);
    light = gas_lens(entry,d,path,lens-tangent*flip*1.63*r-up*r*0.49,r*0.23,light,key);
    vec3 vent = center-flip*tangent*0.27-side*0.33*deep;
    vent += up*(0.16+level-dot(center,up));
    // Release a large lens at the roof once per turn. Its size falls
    // to zero at the underside before another turn can release it again.
    if (surge>0.0 && fall<1.0) {
        float size = r*1.04*smoothstep(0.0,0.11,fall)*(1.0-smoothstep(0.75,1.0,fall));
        vec3 sinking = vent+up*(1.0-fall)*span*0.60;
        sinking += tangent*0.048*sin(8.27*fall+seed);
        if (size>0.002) light = gas_lens(entry,d,path,sinking,size,light,key);
    }
    light = gas_lens(entry,d,path,vent,r*0.39,light,key);
    light = gas_lens(entry,d,path,vent+tangent*0.066+up*0.08,r*0.22,light,key);

    if (cut.x>0.0 || cut.y<1.0) {
        vec3 at = start+step_v*(cut.x>0.0 ? lo : hi);
        vec4 grit = textureLod(tissue,at.xz*vec2(0.57,0.72)+seed,lod+0.66);
        vec2 st = xy+du*(cut.x>0.0 ? lo : hi);
        vec3 n = -up+tangent*(2.0*st.x*curvature.x+ripple(st.x,phase).y)+side*(2.0*st.y*curvature.y);
        n = normalize(n+vec3(grit.g-0.5,0,grit.b-0.5)*0.17);
        vec3 bounce = reflect(d,n);
        vec3 world = rotate_q(vec4(-q.xyz,q.w),bounce);
        vec3 ray = frame*rotate_q(vec4(-spin.xyz,spin.w),world);
        vec3 mirror = gallery(ray,0.065);
        float glancing = 1.0-abs(dot(d,n));
        float line = smoothstep(0.26,0.88,glancing);
        float lip = smoothstep(0.65,1.0,abs(at.z)/deep+0.18*(grit.a-0.55));
        vec3 gleam = mix(hue,vec3(0.99,0.91,0.77),0.10+0.65*lip);
        mirror /= 1.0+0.86*max(mirror.x,max(mirror.y,mirror.z));
        vec3 meniscus = gleam*(0.04+0.21*grain+0.48*lip)+mirror*(0.08+0.32*line);
        meniscus *= 0.48+0.86*grit.g+0.21*grit.r;
        meniscus += vec3(0.66,0.76,0.72)*smoothstep(0.64,0.92,grit.a)*lip;
        light = mix(light,meniscus*film,0.47+0.46*line);
    }
    float wet = smoothstep(0.0,0.085,path)*(0.30+0.70*fence);
    return vec4(mix(light,drops.rgb,(1.0-wet)*drops.a),max(wet,drops.a));
}
