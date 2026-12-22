uniform vec4 cavity; // half-sizes and gas radius
uniform mat3 pocket_basis;
uniform vec3 pocket_origin;
uniform vec4 wet_planes[8];
uniform vec3 bubble; // centre in the pocket frame
uniform float gas_squash = 1.0; // inverse axial scale, always inside the resting sphere
uniform vec3 water_color;
uniform int satellite_count;
uniform vec4 satellites[2]; // centre in the main pocket frame, relative scale

// Clip a line first to the box, then to the eight unequal cleavage
// facets. Keep both normals so each end of the water path bends the ray.
vec2 wet_interval(vec3 p, vec3 ray, vec3 t, out vec3 front, out vec3 rear) {
    vec3 c = -p*t;
    vec3 span = abs(t)*cavity.xyz;
    vec3 near_t = c-span;
    vec3 far_t = c+span;
    float enter = hi(near_t);
    float leave = lo(far_t);
    if (enter<0.0 || leave<=enter) return vec2(0.0);
    front = -sign(ray)*step(vec3(enter),near_t);
    rear = sign(ray)*step(far_t,vec3(leave));
    for (int i=0; i<8; ++i) {
        vec4 cut = wet_planes[i];
        float den = dot(cut.xyz,ray);
        // A nearly parallel ray must stay on the same side of the
        // plane. Forcing the denominator positive swapped entry and exit.
        float distance_to_plane = cut.w-dot(cut.xyz,p);
        if (abs(den)<0.00001) {
            if (distance_to_plane<0.0) return vec2(0.0);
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
    return leave>enter ? vec2(enter,leave) : vec2(0.0);
}

#ifndef GEM_ENHYDRO
// Input position, view and transmitted ray are in crystal coordinates.
// frame and spin map crystal axes into view and specimen space respectively.
vec4 fluid(vec3 pos, vec3 view, float seed, vec3 tint, inout vec3 d, out float gain, out float front_depth,
           out float gas_light) {
    gas_light = 0.0;
    front_depth = 0.0;
    gain = 1.0;
    vec3 origin = rotate_by(spin,pos);
    vec3 sight = rotate_by(spin,normalize(mix(-view,d,0.043)));
    vec3 start = transpose(pocket_basis)*(origin-pocket_origin);
    vec3 ray = transpose(pocket_basis)*sight;
    vec3 t = reciprocal(ray);
    // Shade only the nearest hit. Smaller voids use the same local planes,
    // so rescale the entry distance back to crystal units for absorption.
    vec3 front, rear;
    vec3 p = start;
    vec2 hit = wet_interval(p,ray,t,front,rear);
    front_depth = hit.x;
    float grain_seed = seed;
    for (int j=0; j<satellite_count; ++j) {
        vec4 small = satellites[j];
        vec3 small_start = (start-small.xyz)/small.w;
        vec3 a, b;
        vec2 candidate = wet_interval(small_start,ray,t,a,b);
        float distance_in_host = candidate.x*small.w;
        if (candidate.y>0.0 && (hit.y==0.0 || distance_in_host<front_depth)) {
            hit = candidate;
            p = small_start;
            front = a;
            rear = b;
            front_depth = distance_in_host;
            grain_seed = seed+0.37*float(j+1);
        }
    }
    if (hit.y==0.0) return vec4(0.0);
    vec3 lip = p+hit.x*ray;
    vec3 wall = lip/cavity.xyz;
    float depth = hit.y-hit.x;
    vec2 uv = (wall.xy+vec2(-0.15,0.44)*wall.z)*vec2(0.49,0.17);
    vec3 detail = textureLod(veils,uv+grain_seed,1.3).rgb;
    float path = depth/cavity.z;
    // Crystal terraces cross the lower wall at unequal depths. Broken,
    // tapering highlights mark healed portions of the fracture.
    float basal = smoothstep(0.06,0.93,-wall.y);
    float ridges = smoothstep(0.30,0.71,detail.r-0.14*wall.x*wall.y);
    path += basal*(ridges-0.55)*0.66;
    float coverage = smoothstep(0.0,0.19,path+0.17*(detail.r-0.53));
    vec3 wet_grain = textureLod(veils,(wall.xy+wall.z*vec2(0.27,-0.41))*vec2(1.47,0.64)-grain_seed,1.8).rgb;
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
    vec3 ice = water_color;
    vec3 liquid = vec3(0.002,0.013,0.026)*(0.8+light);
    liquid += ice*light*(0.024+0.19*broken)*detail.g;
    liquid += ice*basal*ledge*(0.05+0.17*ridges);
    liquid += mix(ice,tint,0.21)*(0.11+0.89*flare)*
              (caustic*(0.058+0.54*light)+ledge*0.18+0.14*reflectivity);
    liquid += bank_light(studio_normal(pocket_basis*reflect(ray,n)))*
              ((mirror ? 0.054 : 0.011)*(0.28+0.89*broken));
    float opacity = coverage*(0.86+0.12*caustic);
    // Start at the actual entry point, following the refracted water ray.
    // The entire sphere is inside the convex slit, so a forward hit is
    // necessarily before the rear wall. Total reflection hides the gas.
    vec3 stretch = vec3(gas_squash,1.0,1.0);
    vec3 delta = (lip-bubble)*stretch;
    vec3 gas_ray = normalize(wet*stretch);
    float center = -dot(delta,gas_ray);
    vec3 v = (delta+center*gas_ray)/cavity.w;
    float g = dot(v,v);
    if (!mirror && center>0.0 && g<1.20) {
        vec3 entry = v-gas_ray*sqrt(max(0.0,1.0-g));
        vec3 normal = normalize(entry*stretch);
        float mask = 1.0-smoothstep(0.78,1.20,g);
        float tir = smoothstep(0.44,0.68,g);
        // Trace chords in unit-sphere space, refract in pocket space.
        vec3 air = refract(wet,normal,1.333);
        if (dot(air,air)>0.0) {
            vec3 chord = normalize(air*stretch);
            vec3 exit_n = normalize((entry-2.0*dot(entry,chord)*chord)*stretch);
            vec3 through_gas = refract(air,-exit_n,0.75);
            deflect += (through_gas-wet)*(0.31*mask*(1.0-tir));
        }
        // Keep the wall texture and the transmitted crystal visible.
        // Return just the reflected light for filtering by the host.
        vec3 sky = studio_normal(pocket_basis*reflect(wet,normal));
        float glint = smoothstep(0.53,0.97,dot(sky,vec3(-0.57,0.75,0.33)));
        float crescent = smoothstep(0.12,0.94,sky.x*0.52-sky.y*0.85);
        gas_light = mask*(0.024+1.24*glint+0.69*tir*crescent);
        gain *= 1.0-mask*(0.18+0.73*tir);
        liquid *= 1.0-mask*(0.27+0.56*tir);
    }
    vec3 bend = pocket_basis*deflect;
    d = normalize(d+rotate_by(vec4(-spin.xyz,spin.w),bend)*coverage);
    return vec4(liquid,opacity);
}
#endif
