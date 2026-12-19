uniform vec4 cavity; // half-sizes and gas radius
uniform mat3 pocket_basis;
uniform vec3 pocket_origin;
uniform vec4 wet_planes[8];
uniform vec3 bubble; // centre in the pocket frame

// Clip a line first to the box, then to the eight unequal cleavage
// facets. Keep both normals so each end of the water path bends the ray.
// Input position, view and transmitted ray are in crystal coordinates.
// frame and spin map crystal axes into view and specimen space respectively.
vec4 fluid(vec3 pos, vec3 view, float seed, vec3 tint, inout vec3 d, out float gain, out float front_depth) {
    front_depth = 0.0;
    gain = 1.0;
    vec3 origin = rotate_by(spin,pos);
    vec3 sight = rotate_by(spin,normalize(mix(-view,d,0.043)));
    vec3 p = transpose(pocket_basis)*(origin-pocket_origin);
    vec3 ray = transpose(pocket_basis)*sight;
    vec3 t = reciprocal(ray);
    vec3 c = -p*t;
    vec3 span = abs(t)*cavity.xyz;
    vec3 near_t = c-span;
    vec3 far_t = c+span;
    float enter = hi(near_t);
    float leave = lo(far_t);
    if (enter<0.0 || leave<=enter) return vec4(0.0);
    vec3 front = -sign(ray)*step(vec3(enter),near_t);
    vec3 rear = sign(ray)*step(far_t,vec3(leave));
    for (int i=0; i<8; ++i) {
        vec4 cut = wet_planes[i];
        float den = dot(cut.xyz,ray);
        // A nearly parallel ray must stay on the same side of the
        // plane. Forcing the denominator positive swapped entry and exit.
        float distance_to_plane = cut.w-dot(cut.xyz,p);
        if (abs(den)<0.00001) {
            if (distance_to_plane<0.0) return vec4(0.0);
            continue;
        }
        float at = distance_to_plane/den;
        if (den<0.0 && at>enter) {
            enter = at;
            front = cut.xyz;
        } else if (den>=0.0 && at<leave) {
            leave = at;
            rear = cut.xyz;
        }
    }
    if (leave<=enter) return vec4(0.0);
    front_depth = enter;
    vec3 lip = p+enter*ray;
    vec3 wall = lip/cavity.xyz;
    float depth = leave-enter;
    vec2 uv = (wall.xy+vec2(-0.15,0.44)*wall.z)*vec2(0.49,0.17);
    vec3 detail = textureLod(veils,uv+seed,1.3).rgb;
    float path = depth/cavity.z;
    // Crystal terraces cross the lower wall at unequal depths. Broken,
    // tapering highlights mark healed portions of the fracture.
    float basal = smoothstep(0.06,0.93,-wall.y);
    float ridges = smoothstep(0.30,0.71,detail.r-0.14*wall.x*wall.y);
    path += basal*(ridges-0.55)*0.66;
    float coverage = smoothstep(0.0,0.19,path+0.17*(detail.r-0.53));
    vec3 wet_grain = textureLod(veils,(wall.xy+wall.z*vec2(0.27,-0.41))*vec2(1.47,0.64)-seed,1.8).rgb;
    float broken = smoothstep(0.31,0.64,detail.g*0.49+wet_grain.r*0.51);
    // Wet film on partially healed crystal faces. Pit the margins and
    // interrupt the caustic at the small terraces that fill the fracture.
    float clear = smoothstep(0.0,1.23,path+0.46*detail.g);
    coverage *= mix(0.18+0.79*broken,1.0,clear);
    vec3 n = normalize(front+(0.063+0.18*(1.0-clear))*(detail+wet_grain-1.0));
    // Two co-incident plane hits can share an edge of the prism.
    rear *= inversesqrt(max(1.0,dot(rear,rear)));
    vec3 wet = refract(ray,n,1.072);
    bool mirror = dot(wet,wet)<0.1;
    if (mirror) wet = reflect(ray,n);
    vec3 bent = refract(wet,-rear,0.933);
    // Disturb the main transmission ray *before* tracing the crystal.
    // The vein behind this wall, the other crystals and the matrix all
    // inherit the same displacement. No colour buffer is sampled.
    vec3 deflect = mirror ? 0.058*(wet-ray) : (bent-ray)*0.74+(wet-ray)*0.23;
    deflect *= min(1.0,0.23*inversesqrt(max(0.0001,dot(deflect,deflect))));
    vec3 nf = studio_normal(pocket_basis*n);
    vec3 nr = studio_normal(pocket_basis*rear);
    float lip_shift = 0.59*(detail.r-0.5)+0.36*(wet_grain.g-0.5);
    float caustic = 1.0-smoothstep(0.0,0.51,abs(path-0.74+lip_shift));
    float ledge = 1.0-smoothstep(0.0,0.28,abs(path-1.36+lip_shift));
    float light = clamp(0.18-0.63*nf.y-0.42*nr.y+0.17*nf.x,0.0,1.0);
    float reflectivity = smoothstep(0.19,0.91,1.0+dot(n,ray));
    float flare = smoothstep(0.26,0.87,broken*detail.r+0.23*wet_grain.g);
    gain = 0.56+0.32*detail.g+0.39*light-0.31*reflectivity;
    vec3 ice = vec3(0.45,0.83,1.0);
    vec3 liquid = vec3(0.002,0.013,0.026)*(0.8+light);
    liquid += ice*light*(0.024+0.19*broken)*detail.g;
    liquid += ice*basal*ledge*(0.05+0.17*ridges);
    liquid += mix(ice,tint,0.21)*(0.11+0.89*flare)*
              (caustic*(0.058+0.54*light)+ledge*0.18+0.14*reflectivity);
    liquid += bank_light(studio_normal(pocket_basis*reflect(ray,n)))*
              ((mirror ? 0.054 : 0.011)*(0.28+0.89*broken));
    float opacity = coverage*(0.86+0.12*caustic);
    // Resolve the small free surface separately. Limit the lateral split
    // at a bevel so the moving air remains a single bead at card scale.
    vec3 trace = mirror ? ray : normalize(mix(ray,wet,0.32));
    vec3 delta = lip-bubble;
    float center = -dot(delta,trace);
    vec3 v = (delta+center*trace)/cavity.w;
    float g = dot(v,v);
    if (center>0.0 && g<3.36) {
        // The narrow wetting film curves up toward the ceiling either
        // side of the bubble. This glint travels with the meniscus.
        vec2 rim_uv = studio_normal(pocket_basis*v).xy;
        float climb = 0.67+0.27*smoothstep(0.78,1.64,abs(rim_uv.x));
        float contact = 1.0-smoothstep(0.0,0.22,abs(rim_uv.y-climb));
        float meniscus = contact*smoothstep(0.86,1.33,g)*(1.0-smoothstep(1.54,3.36,g));
        liquid += ice*(0.13+0.48*broken)*meniscus;
        vec3 normal = normalize(v-trace*sqrt(max(0.0,1.0-g)));
        vec3 gas = studio_normal(pocket_basis*normal);
        // g is sin²(theta) at the water/air surface. Beyond (1/1.333)²
        // the shell reflects dark surroundings and a short bright sky arc.
        float tir = smoothstep(0.49,0.63,g);
        float sky = smoothstep(-0.15,0.74,0.68*gas.x-0.75*gas.y);
        float arc = 1.0-smoothstep(0.035,0.20,abs(g-0.67));
        float flash = smoothstep(0.863,0.986,dot(gas,normalize(vec3(-0.49,0.45,0.75))));
        float gleam = smoothstep(0.925,0.999,dot(gas,normalize(vec3(-0.21,0.56,0.81))));
        vec3 air = mix(ice*0.095+0.042*tint,vec3(0.001,0.003,0.007),tir);
        air += vec3(0.73,0.94,1.0)*arc*(0.15+1.85*sky);
        air += vec3(1.0,0.98,0.93)*(2.1*flash+1.4*gleam)*(1.0-tir);
        float mask = 1.0-smoothstep(0.95,1.16,g);
        deflect = mix(deflect,0.24*v,mask);
        gain = mix(gain,0.45*(1.0-tir),mask);
        liquid = mix(liquid,air,mask);
        opacity = max(opacity,1.0-smoothstep(0.97,1.14,g));
    }
    vec3 bend = pocket_basis*deflect;
    d = normalize(d+rotate_by(vec4(-spin.xyz,spin.w),bend)*coverage);
    return vec4(liquid,opacity);
}
