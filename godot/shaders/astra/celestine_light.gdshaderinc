// Feathered cleavage planes at different depths in neighbouring tables.
// The clear gaps between them leave the rear facets visible.
vec3 cleavage(vec3 p, vec3 d, float dist, float lod, float s, float mass, vec3 core) {
    vec3 n = normalize(vec3(0.58-s,0.42*s-0.18,1));
    float nd = dot(n,d);
    float h = (s-0.5)*habit.y*0.64-dot(n,p);
    float t = h/(abs(nd)<0.0001 ? 0.0001 : nd);
    if (t<=0.0 || t>=dist) return core;
    vec3 q = p+t*d;
    vec4 fleck = textureLod(cloud,q.xy*vec2(0.33,0.25)+s*0.73,lod);
    float extent = smoothstep(0.0,0.07,min(t,dist-t));
    float veil = smoothstep(0.39,0.74,fleck.a+fleck.b*0.21);
    float tooth = smoothstep(0.46,0.78,fleck.g);
    float sparkle = 0.82*tooth+fleck.b*0.53;
    vec3 tint = exp2(-colour_loss*mass*0.66*t/max(dist,0.001));
    vec3 room = frame*reflect(d,n);
    float light = clamp(0.45+room.x*0.24+room.y*0.53,0.0,1.0);
    vec3 colour = PEARL*(0.21+0.58*fleck.r+0.68*light+sparkle)*tint;
    float density = (0.067+0.64*crystal_grain.g*crystal_grain.g)*(0.19+0.83*sparkle);
    return mix(core,colour,extent*veil*min(0.86,density));
}

vec3 body(vec3 p, vec3 d, vec3 pivot, float px, inout float light) {
    float id = floor(0.5+255.0*crystal_grain.a);
    float s = crystal_grain.r;
    float w = habit.x;
    float lod = clamp(log2(px*261.0),0.0,5.6);
    vec4 hit = escape(p,d);
    if (hollow && w<0.063) {
        vec3 wall = frame*hit.xyz;
        vec3 back_ray = frame*reflect(d,hit.xyz);
        float diffuse = clamp(0.46+dot(wall,vec3(-0.48,0.39,0.04))+back_ray.y*0.23,0.0,1.0);
        vec3 rear = p+hit.w*d;
        vec4 salt = textureLod(cloud,rear.xy*0.38+rear.z*vec2(-0.2,0.13)+s,lod);
        vec3 young = exp2(-colour_loss*hit.w*(0.63+0.51*salt.r));
        float haze = (0.17+0.34*crystal_grain.g)*smoothstep(0.19,0.62,salt.r+0.21*salt.b);
        vec3 glass = mix(young,PEARL,haze);
        float edge = 1.0-smoothstep(0.0,0.029+0.31*px,second_edge(rear));
        float transmitted = 0.049+0.16*crystal_grain.r+0.51*diffuse+0.104*edge+0.14*salt.r;
        return glass*transmitted+0.077*bank_light(back_ray)*sqrt(young);
    }
    vec3 travel = rotate_by(spin,d);
    float bed = intercept(site,travel)/w;
    // Close to a root the visible chord ends on limestone. Keep only a
    // thin contact layer and fade the rear edge over the last part of
    // the chord, instead of giving the whole cut plane a grey backing.
    bool soil = bed<hit.w;
    float burial = smoothstep(0.0,0.13+0.26*hit.w,hit.w-bed);
    hit.w = min(hit.w,max(0.094*hit.w,bed));
    vec3 rear = p+d*hit.w;
    vec3 mid = p+d*(0.51*hit.w);
    vec3 bounce = reflect(d,hit.xyz);
    float path = hit.w;
    float tir = 1.0-smoothstep(0.778,0.804,dot(hit.xyz,d));
    vec3 towards = d;
    vec3 last_n = hit.xyz;
    vec3 exit_p = rear;
    bool fine = id>=24.0 || w<0.121;
    if (!fine && tir>0.0 && !soil) {
        vec4 again = escape(rear-0.0004*hit.xyz,bounce);
        vec3 wall_site = site+travel*(hit.w*w);
        bed = intercept(wall_site,rotate_by(spin,bounce))/w;
        soil = bed<again.w;
        burial = tir*smoothstep(0.0,0.13+0.26*again.w,again.w-bed);
        again.w = min(bed,again.w);
        exit_p += bounce*again.w*tir;
        path += again.w*tir;
        towards = normalize(mix(d,bounce,tir));
        last_n = normalize(mix(hit.xyz,again.xyz,tir)+0.0001*towards);
    }
    vec3 out_ray = refract(towards,-last_n,INDEX);
    bool trapped = dot(out_ray,out_ray)<0.0001;
    if (trapped) out_ray = reflect(towards,last_n);
    vec3 far_dir = normalize(frame*out_ray+0.38*pivot+0.17*w*(frame*exit_p));
    vec3 glint = normalize(frame*bounce+0.28*pivot);
#ifdef CELESTINE_BREATH
    // Keep etching and suspended grain attached to the flexing plate.
    mid = relaxed(mid);
    vec3 surface = relaxed(rear);
#endif
    vec4 depth = textureLod(cloud,vec2(mid.x+mid.z*0.49,mid.y-mid.z*0.81)*0.29+s,lod);
#ifdef CELESTINE_BREATH
    vec4 ice = textureLod(cloud,(surface.xy+vec2(-0.41,0.57)*surface.z)*0.44-s,lod+0.1);
#else
    vec4 ice = textureLod(cloud,(rear.xy+vec2(-0.41,0.57)*rear.z)*0.44-s,lod+0.1);
#endif
    // Each pocket has one clarity. A late clear cap follows the growth
    // direction of every individual prism, even at the back of a fan.
    float basal = 1.0-smoothstep(-0.74,0.31,mid.y/cell.w+0.26*(depth.a-0.5));
    float mist = graduated ? basal*(0.62+0.43*clarity) : (frosted ? 0.79 : 0.06+0.17*clarity);
    float mass = min(path,6.0)*(0.43+1.53*w)*(0.68+0.41*depth.r+0.19*s);
    mass *= 0.84+0.17*mist;
    vec3 filter_color = exp2(-mass*colour_loss);
    vec3 half_filter = sqrt(filter_color);
    float scatter = 0.43*depth.r+0.32*depth.a+0.25*ice.b;
    vec3 wall = frame*hit.xyz;
    float side = clamp(0.47+dot(wall,vec3(-0.37,0.46,-0.10)),0.0,1.0);
    float shine = 0.21+0.74*side+0.27*ice.r;
    vec3 exit_site = site+w*rotate_by(spin,exit_p-p);
    vec4 back = vec4(0.0);
    if (soil) back = vec4(limestone(exit_site),0.48+0.49*burial);
    else if (!fine) back = surroundings(exit_site,rotate_by(spin,out_ray),id,light);
#ifdef CELESTINE_BREATH
    if (id<0.5 && !soil) slits(p,exit_p,out_ray,lod,light,back);
#endif
    vec3 sky = dome(far_dir);
    if (trapped) sky *= 0.26+0.68*side;
    sky = mix(sky,back.rgb,back.a);
    // Keep an intersected neighbour distinct from the distant dome. Its
    // own absorption is already included in surroundings().
    float clear_path = (1.0-mist)*back.a*(soil ? 0.0 : 1.0);
    filter_color = mix(filter_color,half_filter,clear_path*0.49);
    vec3 core = filter_color*(sky+window(glint,0.092)*(0.029+tir*0.078))*shine;
    float backlight = smoothstep(-0.63,0.94,glint.y-0.36*glint.x);
    core += half_filter*vec3(0.025,0.087,0.214)*(1.0-filter_color.r)*(0.26+0.48*side+0.57*backlight);
    float salt = smoothstep(0.36,0.68,scatter);
    float haze = mist*(0.26+0.72*salt+0.19*depth.g+0.18*ice.b)*(0.56+crystal_grain.g);
    haze += abrasion*(0.06+0.15*salt);
    haze += burial*(0.059+0.14*ice.r);
    float fog = 1.0-exp2(-mass*(0.013+haze));
    vec3 milk = PEARL*(0.076+0.23*side+0.12*scatter+0.23*backlight)*mix(half_filter,vec3(1.0),0.41);
    core = mix(core,milk,fog);
    float edge = second_edge(rear);
    float rear_lip = 1.0-smoothstep(0.0,0.024+px*0.66,edge);
    float rim = (1.0-burial)*(1.0-0.82*fog);
    float bevel_shadow = 1.0-smoothstep(0.012,0.061+px*0.88,edge);
    core *= 1.0-0.38*rim*bevel_shadow;
    core += PEARL*half_filter*(0.16+0.35*side+0.46*ice.r)*rear_lip*rim;
    vec3 clear_glass = core;
    if (!fine) {
#ifdef CELESTINE_BREATH
        vec3 layer = relaxed(p);
        core = cleavage(layer,(surface-layer)/max(hit.w,0.0001),hit.w,lod,s,mass,core);
#else
        core = cleavage(p,d,hit.w,lod,s,mass,core);
#endif
#ifdef CELESTINE_LAYERS
        core = mix(clear_glass,core,0.20+0.67*mist);
        if (deposit==2 && id<0.5) core = cloud_sea(p,d,hit.w,lod,core);
        if (deposit==3 && id<0.5) {
            vec4 r = rutile(p+vec3(0,cell.w,0),d,hit.w,px,frame,0.49);
            core = mix(core,r.rgb*sqrt(half_filter),r.a);
        }
        if (deposit==4 && id<0.5) core = phantom(p,d,hit.w,lod,core);
        if (deposit==5 && id<0.5) {
            vec4 iris = iris_veil(veils,iris_detail,2.0*cell.w,PEARL,2.4,
                    p+vec3(0,cell.w,0),d,hit.w,vec3(1,0,0),phase,true,lod);
            core = mix(core,iris.rgb*sqrt(half_filter),iris.a);
        }
#else
        core = inclusion(p,d,hit.w,px,lod,id,mix(clear_glass,core,0.31));
#endif
    }
#ifdef CELESTINE_LAYERS
    // A needle counts as fine for secondary rays but can carry full
    // growth bands. Leave only the short fringe unzoned.
    if (deposit==1 && (!fine || cell.w>4.0)) core = tide(p,d,hit.w,px,lod,core);
#endif
    return core;
}

void fragment() {
    vec3 p = cell.xyz;
    float s = crystal_grain.r;
    float px = clamp(length(fwidth(p))*0.49,0.0003,0.24);
    vec3 v = transpose(frame)*VIEW;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 axis = abs(n.y)>0.79 ? vec3(0,0,1) : vec3(0,1,0);
    vec3 u = normalize(cross(axis,n));
    vec3 w = cross(n,u);
#ifdef CELESTINE_BREATH
    vec3 unbent = relaxed(p);
    vec2 face = vec2(dot(u,unbent),dot(w,unbent));
#else
    vec2 face = vec2(dot(u,p),dot(w,p));
#endif
    vec4 etch = texture(terraces,face*vec2(0.48,0.32)+s);
    float fresh = smoothstep(0.991,0.999,dot(fracture.xyz,n))*abrasion;
    float wear = crystal_grain.b*(0.20+0.75*etch.a)+fresh*0.72;
    vec3 ripple = u*(etch.r-0.5)+w*(etch.g-0.5);
    vec3 bow = (u*face.x+w*face.y)*0.026;
    vec3 normal = normalize(n+(0.21*ripple+bow)*(0.16+wear));
    if (dot(normal,v)<0.0) normal=n;
    vec3 d = refract(-v,normal,1.0/INDEX);
    vec3 pivot = studio_normal(site);
    float ground = bed_distance(site);
    float light = hollow ? 0.45+0.55*smoothstep(-0.058,0.32,ground)
                         : 0.34+0.66*smoothstep(-0.027,0.277,ground);
#ifdef CELESTINE_LAYERS
    float gain = 1.0, front_depth = 0.0, bubble_light = 0.0;
    vec4 liquid = vec4(0);
    if (deposit==6 && crystal_grain.a<0.001)
        liquid = fluid(p,v,phase,PEARL,d,gain,front_depth,bubble_light);
#endif
    vec3 core = body(p,d,pivot,px,light);
#ifdef CELESTINE_LAYERS
    if (deposit==6 && crystal_grain.a<0.001) {
        vec3 tint = exp2(-colour_loss*max(0.0,front_depth)*0.46);
        core = mix(core*gain,liquid.rgb*tint,liquid.a)+PEARL*bubble_light*tint;
    }
#endif
    if (bed_size.y>0.01) light *= 0.78+0.22*smoothstep(-0.43,0.53,pivot.y);
    else light *= 0.64+0.36*smoothstep(0.0,0.86,length(site));
    vec3 reflection = normalize(frame*reflect(-v,normal)+pivot*0.34);
    float edge = 1.0-clamp(dot(normal,v),0.0,1.0);
    float fresnel = 0.057+0.90*edge*edge*edge*edge*edge;
    if (hollow) {
        vec3 q = rotate_by(bed_axis,site)/bed_size;
        float inner = length(q.xz)+0.25*q.y+0.11;
        light *= mix(0.46,1.24,smoothstep(0.14,0.72,inner));
        if (habit.x<0.064) light *= 1.06;
        float pale = 1.0-smoothstep(0.52,0.97,colour_loss.r);
        vec3 fill = vec3(0.008,0.028,0.052)+pale*vec3(0.021,0.064,0.129);
        core += fill*(1.0-smoothstep(0.21,0.79,inner));
    }
    float scratch = smoothstep(0.052,0.23,length(ripple))*wear;
    vec3 lamp = window(reflection,0.011+0.084*wear);
    vec3 coat = lamp+PEARL*(0.042+0.25*max(0.0,reflection.y));
#ifdef CELESTINE_BREATH
    if (crystal_grain.a<0.001) coat = cut_reflection(coat,unbent,n,px);
#endif
    if (irid_area>0.0)
        core += rainbow(film_uv,face,1.0-edge,etch.rgb,s,1.42);
    core = mix(core,PEARL*(0.31+0.57*etch.b+0.24*etch.a),fresh*0.76);
    ALBEDO = mix(core*light,coat*pow(light,1.32),fresnel)+PEARL*scratch*0.071*light;
}
