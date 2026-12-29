uniform vec2 opening;
uniform vec2 drift;

// Silica settles on the walls of the last opening. Successive shelves
// accumulate towards the waist of the opal. Both the depth separation
// and the aperture shrink, so the stack fits *inside* the optical chord.
vec3 infill(vec3 p, vec3 d, vec3 v, float path, float pixel, vec3 base, vec3 fire) {
    vec3 original = base+fire;
    float speed = abs(d.z);
    if (speed<0.08) return original;
    float rock = dot(roll_axis,0.41*d-0.88*v);
    float lit_side = sign(-d.z);
    float mouth = lit_side*p.z-0.497*radii.z;
    // A ray entering the chipped side below the first lip cannot
    // illuminate a deeper shelf from beyond its outer extent.
    if (mouth<=0.0 || mouth>=speed*path) return original;
    float scale = 1.0;
    float ratio = 0.663+0.082*salt.w;
    vec2 axis = cleavage[0].xy;
    float squash = 0.36*salt.z*salt.z;
    float weight = 1.0;
    vec3 stack = vec3(0.0);
    float wall = 0.0;
    for (int i=0;i<11;i++) {
        float layer = float(i);
        float t = (lit_side*p.z-0.497*radii.z*scale)/speed;
        if (t>path) break;
        vec3 hit = p+t*d;
        vec2 q = hit.xy/radii.xy-opening-(1.0-scale)*drift;
        float radius = 0.578*scale;
        vec2 local = q/radius;
        float blur = clamp(pixel/radius,0.001,0.39);
        float lod = max(0.0,log2(blur*223.0));
        vec2 place = local*0.176+salt.xz+layer*vec2(0.016,0.009);
        vec4 cut = textureLod(silt,place,lod);
        vec2 face = local+0.16*(cut.rg-0.5);
        face += axis*(squash*dot(axis,face)+0.068*sin(layer*0.9));
        // Shrink the actual fractures of this nodule inwards. A
        // different shoulder intrudes for each seed and each shelf.
        float rim = max(length(face),abs(dot(face,axis)+0.076)/cleavage[0].w);
        rim = max(rim,abs(dot(face,cleavage[2].xy)-0.07)/cleavage[2].w);
        rim = max(rim,abs(dot(face,cleavage[5].xy)-0.064)/cleavage[5].w);
        rim += (cut.g-0.5)*0.215+0.071*sin(4.4*dot(face,cleavage[4].xy)+salt.z*6.28);
        float bevel = rim-1.0+0.16*(cut.r-0.5)+0.047*(cut.b-0.5);
        float cover = smoothstep(-blur,blur,bevel);
        if (i==0 && bevel>0.27) return original;
        if (cover>0.001) {
            vec2 radial = face/max(0.001,length(face));
            vec3 slope_n = normalize(vec3(-radial+0.43*(cut.gb-0.5),lit_side*0.41));
            float sky = smoothstep(-0.74,0.93,dot(frame*slope_n,vec3(-0.52,0.78,0.35)));
            float lip = exp2(-max(0.0,bevel)*14.0);
            float band = abs(sin(29.0*bevel+2.6*cut.g+0.56*layer));
            float strata_line = (1.0-smoothstep(0.02,0.37+blur*14.0,band))/(1.0+blur*25.0);
            vec4 tile = textureLod(mosaic,place.yx*0.87-salt.yz,lod);
            float pitch = 0.202+0.342*salt.y+0.214*rock+0.134*(tile.r-0.5);
            pitch+=0.197*sin(0.77*layer+salt.x*6.28+0.71*radial.y+0.93*rock);
            float angle = dot(radial,vec2(0.47,0.63))+rock+0.38*(tile.g-0.5)+0.081*layer;
            float gleam = exp2(-6.0*angle*angle);
            float strength = (0.23+0.74*sky+1.31*gleam)*(0.31+0.79*cut.g+0.36*tile.a);
            float ridge = (0.056+0.82*lip+0.41*strata_line)*(0.14+0.86*exp2(-8.1*wall));
            vec3 bed = vec3(0.002,0.008,0.027)+base*0.046;
            float flash = smoothstep(0.41,0.85,tile.a+0.20*(cut.b-0.5));
            float aligned = tile.g-0.5+0.61*angle+0.41*rock;
            vec3 flake = spectrum(0.38+0.32*rock+0.69*(tile.r-0.5))*exp2(-17.0*aligned*aligned);
            vec3 stone = bed+spectrum(pitch)*strength*ridge*(1.09-0.47*flash);
            stone += (0.034+lip*0.86+strata_line*0.24)*flash*flake*(0.26+tile.b+sky);
            // Chips on the leading edge catch a narrow return from
            // the softbox, distinct from the play below the shelf.
            float reflectance = smoothstep(0.39,0.91,cut.b+0.34*tile.b);
            float bevel_light = smoothstep(0.21,0.97,sky+0.18*gleam);
            float sparkle = exp2(-abs(0.025-bevel)*58.0)*reflectance;
            stone += vec3(0.77,0.81,0.92)*(lip*lip*(0.22+cut.b)+sparkle*1.35)*bevel_light;
            stone *= exp2(-0.408*layer);
            if (i==0) stone=mix(stone,original,smoothstep(0.047,0.257,bevel));
            stack += weight*cover*stone;
            weight *= 1.0-cover;
            if (weight<0.005) break;
        }
        wall = max(0.0,bevel+0.23);
        scale *= ratio;
    }
    vec3 depth = stack+weight*vec3(0.001,0.002,0.005);
    float open = smoothstep(0.11,0.49,speed)*smoothstep(0.0,0.048,mouth)*smoothstep(0.0,0.21,speed*path-mouth);
    return mix(original,depth,open);
}
